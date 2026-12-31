//! Makes the desktop's texture smaller on the graphics card, before it is encoded.
//!
//! Between half and full size every pixel of the result covers at most two by two pixels of the
//! desktop, which is what a single bilinear sample reads.

use super::{
    hdr::{check, compile_shader, is_permanent, load_d3d_compile, VS_SRC},
    ComPtr,
};
use std::{
    io, mem, ptr,
    sync::atomic::{AtomicBool, Ordering},
};
use winapi::{
    shared::{dxgiformat::DXGI_FORMAT_B8G8R8A8_UNORM, dxgitype::DXGI_SAMPLE_DESC},
    um::{d3d11::*, d3dcommon::D3D_PRIMITIVE_TOPOLOGY_TRIANGLELIST},
};

/// Set once this failed. The picture then keeps the size of the display until the program is
/// started again.
pub static UNAVAILABLE: AtomicBool = AtomicBool::new(false);

const PS_SRC: &str = "\
Texture2D<float4> src : register(t0);
SamplerState linear_clamp : register(s0);
cbuffer Params : register(b0) { float2 inv_size; float2 pad; };
float4 main(float4 pos : SV_Position) : SV_Target {
    return float4(src.SampleLevel(linear_clamp, pos.xy * inv_size, 0).rgb, 1.0);
}";

pub struct Scaler {
    device: ComPtr<ID3D11Device>,
    context: ComPtr<ID3D11DeviceContext>,
    vs: ComPtr<ID3D11VertexShader>,
    ps: ComPtr<ID3D11PixelShader>,
    sampler: ComPtr<ID3D11SamplerState>,
    params: ComPtr<ID3D11Buffer>,
    target: ComPtr<ID3D11Texture2D>,
    rtv: ComPtr<ID3D11RenderTargetView>,
    srv: ComPtr<ID3D11ShaderResourceView>,
    // Texture `srv` was created for, which the view keeps alive.
    srv_source: *mut ID3D11Texture2D,
    pub width: u32,
    pub height: u32,
}

impl Scaler {
    pub fn new(
        device: *mut ID3D11Device,
        context: *mut ID3D11DeviceContext,
        width: u32,
        height: u32,
    ) -> io::Result<Self> {
        let made = unsafe { Self::create(device, context, width, height) };
        if let Err(err) = &made {
            Self::give_up(err);
        }
        made
    }

    fn give_up(err: &io::Error) {
        hbb_common::log::error!(
            "resizing on the graphics card failed, permanent {}: {err}",
            is_permanent(err)
        );
        UNAVAILABLE.store(true, Ordering::Relaxed);
    }

    unsafe fn create(
        device: *mut ID3D11Device,
        context: *mut ID3D11DeviceContext,
        width: u32,
        height: u32,
    ) -> io::Result<Self> {
        if device.is_null() || context.is_null() || width == 0 || height == 0 {
            return Err(io::Error::new(io::ErrorKind::Other, "no d3d11 device"));
        }
        (*device).AddRef();
        let device = ComPtr(device);
        (*context).AddRef();
        let context = ComPtr(context);

        let compile = load_d3d_compile()?;
        let vs_code = compile_shader(compile, VS_SRC, b"vs_4_0\0")?;
        let ps_code = compile_shader(compile, PS_SRC, b"ps_4_0\0")?;
        let mut vs = ptr::null_mut();
        check(
            (*device.0).CreateVertexShader(
                (*vs_code.0).GetBufferPointer(),
                (*vs_code.0).GetBufferSize(),
                ptr::null_mut(),
                &mut vs,
            ),
            "CreateVertexShader",
        )?;
        let vs = ComPtr(vs);
        let mut ps = ptr::null_mut();
        check(
            (*device.0).CreatePixelShader(
                (*ps_code.0).GetBufferPointer(),
                (*ps_code.0).GetBufferSize(),
                ptr::null_mut(),
                &mut ps,
            ),
            "CreatePixelShader",
        )?;
        let ps = ComPtr(ps);

        let mut desc: D3D11_SAMPLER_DESC = mem::zeroed();
        desc.Filter = D3D11_FILTER_MIN_MAG_MIP_LINEAR;
        desc.AddressU = D3D11_TEXTURE_ADDRESS_CLAMP;
        desc.AddressV = D3D11_TEXTURE_ADDRESS_CLAMP;
        desc.AddressW = D3D11_TEXTURE_ADDRESS_CLAMP;
        desc.ComparisonFunc = D3D11_COMPARISON_NEVER;
        desc.MaxLOD = D3D11_FLOAT32_MAX;
        let mut sampler = ptr::null_mut();
        check(
            (*device.0).CreateSamplerState(&desc, &mut sampler),
            "CreateSamplerState",
        )?;
        let sampler = ComPtr(sampler);

        let init = [1.0 / width as f32, 1.0 / height as f32, 0.0, 0.0];
        let desc = D3D11_BUFFER_DESC {
            ByteWidth: mem::size_of_val(&init) as _,
            Usage: D3D11_USAGE_DEFAULT,
            BindFlags: D3D11_BIND_CONSTANT_BUFFER,
            CPUAccessFlags: 0,
            MiscFlags: 0,
            StructureByteStride: 0,
        };
        let data = D3D11_SUBRESOURCE_DATA {
            pSysMem: init.as_ptr() as _,
            SysMemPitch: 0,
            SysMemSlicePitch: 0,
        };
        let mut params = ptr::null_mut();
        check(
            (*device.0).CreateBuffer(&desc, &data, &mut params),
            "CreateBuffer",
        )?;
        let params = ComPtr(params);

        let desc = D3D11_TEXTURE2D_DESC {
            Width: width,
            Height: height,
            MipLevels: 1,
            ArraySize: 1,
            Format: DXGI_FORMAT_B8G8R8A8_UNORM,
            SampleDesc: DXGI_SAMPLE_DESC {
                Count: 1,
                Quality: 0,
            },
            Usage: D3D11_USAGE_DEFAULT,
            BindFlags: D3D11_BIND_RENDER_TARGET | D3D11_BIND_SHADER_RESOURCE,
            CPUAccessFlags: 0,
            MiscFlags: D3D11_RESOURCE_MISC_SHARED,
        };
        let mut target = ptr::null_mut();
        check(
            (*device.0).CreateTexture2D(&desc, ptr::null(), &mut target),
            "CreateTexture2D",
        )?;
        let target = ComPtr(target);
        let mut rtv = ptr::null_mut();
        check(
            (*device.0).CreateRenderTargetView(target.0 as *mut _, ptr::null(), &mut rtv),
            "CreateRenderTargetView",
        )?;
        let rtv = ComPtr(rtv);

        Ok(Self {
            device,
            context,
            vs,
            ps,
            sampler,
            params,
            target,
            rtv,
            srv: ComPtr(ptr::null_mut()),
            srv_source: ptr::null_mut(),
            width,
            height,
        })
    }

    /// Renders `source` into an owned texture and returns that. It stays valid until the next
    /// call.
    pub fn convert(&mut self, source: *mut ID3D11Texture2D) -> io::Result<*mut ID3D11Texture2D> {
        unsafe {
            if self.srv.is_null() || self.srv_source != source {
                let mut srv = ptr::null_mut();
                let made = check(
                    (*self.device.0).CreateShaderResourceView(
                        source as *mut _,
                        ptr::null(),
                        &mut srv,
                    ),
                    "CreateShaderResourceView",
                );
                if let Err(err) = made {
                    Self::give_up(&err);
                    return Err(err);
                }
                self.srv = ComPtr(srv);
                self.srv_source = source;
            }
            let ctx = self.context.0;
            let viewport = D3D11_VIEWPORT {
                TopLeftX: 0.0,
                TopLeftY: 0.0,
                Width: self.width as f32,
                Height: self.height as f32,
                MinDepth: 0.0,
                MaxDepth: 1.0,
            };
            (*ctx).OMSetRenderTargets(1, &self.rtv.0, ptr::null_mut());
            (*ctx).OMSetBlendState(ptr::null_mut(), &[0.0; 4], 0xffff_ffff);
            (*ctx).OMSetDepthStencilState(ptr::null_mut(), 0);
            (*ctx).RSSetState(ptr::null_mut());
            (*ctx).RSSetViewports(1, &viewport);
            (*ctx).IASetInputLayout(ptr::null_mut());
            (*ctx).IASetPrimitiveTopology(D3D_PRIMITIVE_TOPOLOGY_TRIANGLELIST);
            (*ctx).VSSetShader(self.vs.0, ptr::null(), 0);
            (*ctx).PSSetShader(self.ps.0, ptr::null(), 0);
            (*ctx).PSSetConstantBuffers(0, 1, &self.params.0);
            (*ctx).PSSetSamplers(0, 1, &self.sampler.0);
            (*ctx).PSSetShaderResources(0, 1, &self.srv.0);
            (*ctx).Draw(3, 0);
            // The next copy and the encoder must not find either texture bound.
            let no_srv: *mut ID3D11ShaderResourceView = ptr::null_mut();
            (*ctx).PSSetShaderResources(0, 1, &no_srv);
            (*ctx).OMSetRenderTargets(0, ptr::null(), ptr::null_mut());
            Ok(self.target.0)
        }
    }
}
