//! Keeps capture and encoding going while a game takes all of the GPU.
//!
//! Windows shares the GPU between processes by priority, and a game that renders as fast as it
//! can leaves little for the others: the copy of the desktop and the encoder then wait behind
//! whole frames of the game. Both need a small fraction of the GPU, so letting them go first
//! hardly costs the game anything.
use super::ComPtr;
use hbb_common::log;
use std::{mem, ptr, sync::Once};
use winapi::{
    shared::{
        dxgi::IDXGIDevice,
        minwindef::{FALSE, UINT},
        ntdef::{LONG, NTSTATUS},
        winerror::SUCCEEDED,
    },
    um::{
        d3d11::ID3D11Device,
        handleapi::CloseHandle,
        libloaderapi::{GetModuleHandleA, GetProcAddress},
        processthreadsapi::{GetCurrentProcess, OpenProcessToken, SetPriorityClass},
        securitybaseapi::AdjustTokenPrivileges,
        winbase::{LookupPrivilegeValueA, ABOVE_NORMAL_PRIORITY_CLASS},
        winnt::{
            HANDLE, SE_PRIVILEGE_ENABLED, TOKEN_ADJUST_PRIVILEGES, TOKEN_PRIVILEGES, TOKEN_QUERY,
        },
    },
    Interface,
};

/// D3DKMT_SCHEDULINGPRIORITYCLASS_HIGH. The class above it, realtime, can hang the encoder of
/// NVIDIA cards.
const GPU_CLASS_HIGH: UINT = 4;
/// The highest that `SetGPUThreadPriority` takes.
const GPU_THREAD_PRIORITY: i32 = 7;

/// Raises the priority of this process, once, and of `device`. What fails stays as it was: a
/// process without administrator rights may not raise its GPU priority.
pub(super) unsafe fn raise(device: *mut ID3D11Device) {
    static PROCESS: Once = Once::new();
    PROCESS.call_once(|| {
        let cpu = SetPriorityClass(GetCurrentProcess(), ABOVE_NORMAL_PRIORITY_CLASS) != FALSE;
        let gpu = allow_raising() && raise_gpu_class();
        log::info!("raised priority of capture: cpu {cpu}, gpu {gpu}");
    });

    let mut dxgi: *mut IDXGIDevice = ptr::null_mut();
    if !SUCCEEDED((*device).QueryInterface(&IDXGIDevice::uuidof(), &mut dxgi as *mut _ as *mut _)) {
        return;
    }
    let dxgi = ComPtr(dxgi);
    let res = (*dxgi.0).SetGPUThreadPriority(GPU_THREAD_PRIORITY);
    if !SUCCEEDED(res) {
        log::info!("failed to raise the GPU priority of the capture device: {res:#x}");
    }
}

/// Turns on the privilege that raising the GPU priority needs, if this process holds it.
unsafe fn allow_raising() -> bool {
    let mut token: HANDLE = ptr::null_mut();
    if OpenProcessToken(
        GetCurrentProcess(),
        TOKEN_ADJUST_PRIVILEGES | TOKEN_QUERY,
        &mut token,
    ) == FALSE
    {
        return false;
    }
    let mut privileges: TOKEN_PRIVILEGES = mem::zeroed();
    privileges.PrivilegeCount = 1;
    privileges.Privileges[0].Attributes = SE_PRIVILEGE_ENABLED;
    let ok = LookupPrivilegeValueA(
        ptr::null(),
        b"SeIncreaseBasePriorityPrivilege\0".as_ptr() as _,
        &mut privileges.Privileges[0].Luid,
    ) != FALSE
        && AdjustTokenPrivileges(
            token,
            FALSE,
            &mut privileges,
            0,
            ptr::null_mut(),
            ptr::null_mut(),
        ) != FALSE;
    CloseHandle(token);
    ok
}

unsafe fn raise_gpu_class() -> bool {
    type SetClass = unsafe extern "system" fn(HANDLE, UINT) -> NTSTATUS;

    let gdi32 = GetModuleHandleA(b"gdi32.dll\0".as_ptr() as _);
    if gdi32.is_null() {
        return false;
    }
    let set_class = GetProcAddress(
        gdi32,
        b"D3DKMTSetProcessSchedulingPriorityClass\0".as_ptr() as _,
    );
    if set_class.is_null() {
        return false;
    }
    let set_class: SetClass = mem::transmute(set_class);
    set_class(GetCurrentProcess(), GPU_CLASS_HIGH) as LONG >= 0
}
