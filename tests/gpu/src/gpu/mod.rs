//! The files under test, taken from the RustDesk checkout this repository is applied to.
use winapi::um::unknwnbase::IUnknown;

pub struct ComPtr<T>(pub *mut T);

impl<T> ComPtr<T> {
    fn is_null(&self) -> bool {
        self.0.is_null()
    }
}

impl<T> Drop for ComPtr<T> {
    fn drop(&mut self) {
        if !self.is_null() {
            unsafe { (*(self.0 as *mut IUnknown)).Release() };
        }
    }
}

#[path = "../../../../../libs/scrap/src/dxgi/hdr.rs"]
pub mod hdr;
#[path = "../../../../../libs/scrap/src/dxgi/scale.rs"]
pub mod scale;
