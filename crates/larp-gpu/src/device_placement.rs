//! Dedicated worker placement for the local 8P + 8E device build.

use std::sync::OnceLock;
use windows_sys::Win32::System::Threading::{GetCurrentThread, SetThreadAffinityMask};

static EFFICIENCY_MASK: OnceLock<usize> = OnceLock::new();

/// The HLE placement code validates the topology and the process affinity mask.
pub fn configure(mask: usize) {
    let _ = EFFICIENCY_MASK.set(mask);
}

pub(crate) fn worker_limit() -> Option<usize> {
    EFFICIENCY_MASK.get().map(|mask| mask.count_ones() as usize)
}

/// Call on the worker itself. A failed affinity call leaves OS scheduling in place.
pub fn bind_background(role: &'static str) {
    let Some(&mask) = EFFICIENCY_MASK.get() else { return };
    // SAFETY: the pseudo handle addresses this thread, and mask was intersected
    // with the process's allowed group-0 processors.
    if unsafe { SetThreadAffinityMask(GetCurrentThread(), mask) } == 0 {
        tracing::warn!(role, error = %std::io::Error::last_os_error(), "device placement: worker affinity rejected");
    } else {
        tracing::info!(role, mask = format_args!("{mask:#06x}"), "device placement: background worker on E cores");
    }
}
