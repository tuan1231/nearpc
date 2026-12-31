#![cfg(windows)]
#![allow(dead_code, non_snake_case)]
mod gpu;

#[cfg(test)]
mod tests {
    use super::gpu::{scale::Scaler, ComPtr};
    use std::{ptr, slice};
    use winapi::{
        shared::{dxgiformat::DXGI_FORMAT_B8G8R8A8_UNORM, dxgitype::DXGI_SAMPLE_DESC, winerror::S_OK},
        um::{d3d11::*, d3dcommon::D3D_DRIVER_TYPE_WARP},
    };

    struct Card(ComPtr<ID3D11Device>, ComPtr<ID3D11DeviceContext>);

    impl Card {
        fn new() -> Self {
            let (mut device, mut context) = (ptr::null_mut(), ptr::null_mut());
            let hr = unsafe {
                D3D11CreateDevice(
                    ptr::null_mut(),
                    D3D_DRIVER_TYPE_WARP,
                    ptr::null_mut(),
                    0,
                    ptr::null_mut(),
                    0,
                    D3D11_SDK_VERSION,
                    &mut device,
                    ptr::null_mut(),
                    &mut context,
                )
            };
            assert_eq!(hr, S_OK);
            Self(ComPtr(device), ComPtr(context))
        }

        fn texture(&self, w: u32, h: u32, data: Option<&[u8]>) -> ComPtr<ID3D11Texture2D> {
            let desc = D3D11_TEXTURE2D_DESC {
                Width: w,
                Height: h,
                MipLevels: 1,
                ArraySize: 1,
                Format: DXGI_FORMAT_B8G8R8A8_UNORM,
                SampleDesc: DXGI_SAMPLE_DESC { Count: 1, Quality: 0 },
                Usage: if data.is_some() { D3D11_USAGE_DEFAULT } else { D3D11_USAGE_STAGING },
                BindFlags: if data.is_some() { D3D11_BIND_SHADER_RESOURCE | D3D11_BIND_RENDER_TARGET } else { 0 },
                CPUAccessFlags: if data.is_some() { 0 } else { D3D11_CPU_ACCESS_READ },
                MiscFlags: 0,
            };
            let init = data.map(|d| D3D11_SUBRESOURCE_DATA {
                pSysMem: d.as_ptr() as _,
                SysMemPitch: w * 4,
                SysMemSlicePitch: 0,
            });
            let mut texture = ptr::null_mut();
            let hr = unsafe {
                (*self.0 .0).CreateTexture2D(
                    &desc,
                    init.as_ref().map_or(ptr::null(), |i| i),
                    &mut texture,
                )
            };
            assert_eq!(hr, S_OK);
            ComPtr(texture)
        }

        fn read(&self, texture: *mut ID3D11Texture2D) -> (u32, u32, Vec<u8>) {
            unsafe {
                let mut desc = std::mem::zeroed();
                (*texture).GetDesc(&mut desc);
                let copy = self.texture(desc.Width, desc.Height, None);
                (*self.1 .0).CopyResource(copy.0 as _, texture as _);
                let mut map = std::mem::zeroed();
                let hr = (*self.1 .0).Map(copy.0 as _, 0, D3D11_MAP_READ, 0, &mut map);
                assert_eq!(hr, S_OK);
                let mut out = Vec::new();
                for y in 0..desc.Height {
                    let row = (map.pData as *const u8).add((y * map.RowPitch) as usize);
                    out.extend_from_slice(slice::from_raw_parts(row, desc.Width as usize * 4));
                }
                (*self.1 .0).Unmap(copy.0 as _, 0);
                (desc.Width, desc.Height, out)
            }
        }
    }

    const W: u32 = 1920;
    const H: u32 = 1080;

    fn picture(pixel: impl Fn(u32, u32) -> [u8; 4]) -> Vec<u8> {
        (0..H)
            .flat_map(|y| (0..W).map(move |x| (x, y)))
            .flat_map(|(x, y)| pixel(x, y))
            .collect()
    }

    #[test]
    fn the_whole_desktop_ends_up_in_the_smaller_picture() {
        let card = Card::new();
        let ramp = |v: u32, max: u32| (v * 255 / (max - 1)) as u8;
        let data = picture(|x, y| [ramp(x, W), ramp(y, H), if x < W / 2 { 200 } else { 20 }, 255]);
        let source = card.texture(W, H, Some(&data));
        for (w, h) in [(1440, 810), (960, 540)] {
            let mut scaler = Scaler::new(card.0 .0, card.1 .0, w, h).unwrap();
            for _ in 0..2 {
                let (rw, rh, out) = card.read(scaler.convert(source.0).unwrap());
                assert_eq!((rw, rh), (w, h));
                for (x, y) in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1), (w / 3, h / 3), (w - 9, 7)] {
                    let got = &out[((y * w + x) * 4) as usize..][..4];
                    let want = [ramp(x, w), ramp(y, h), if x < w / 2 { 200 } else { 20 }, 255];
                    for (g, e) in got.iter().zip(want) {
                        assert!((*g as i32 - e as i32).abs() <= 2, "{x},{y} of {w}x{h}: {got:?} {want:?}");
                    }
                }
            }
        }
    }

    #[test]
    fn half_size_averages_four_pixels_and_a_new_source_is_noticed() {
        let card = Card::new();
        let board = picture(|x, y| if (x + y) % 2 == 0 { [255; 4] } else { [0, 0, 0, 255] });
        let black = picture(|_, _| [0, 0, 0, 255]);
        let (board, black) = (card.texture(W, H, Some(&board)), card.texture(W, H, Some(&black)));
        let mut scaler = Scaler::new(card.0 .0, card.1 .0, W / 2, H / 2).unwrap();
        let (_, _, out) = card.read(scaler.convert(board.0).unwrap());
        assert!(out.chunks(4).all(|p| (126..=129).contains(&p[0]) && p[3] == 255));
        let (_, _, out) = card.read(scaler.convert(black.0).unwrap());
        assert!(out.chunks(4).all(|p| p[0] == 0));
    }
}
