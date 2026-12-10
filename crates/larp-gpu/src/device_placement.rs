//! Dedicated worker placement for the local 8P + 8E device build.

use std::sync::OnceLock;
use std::sync::atomic::{AtomicBool, Ordering};
use windows_sys::Win32::System::Threading::{GetCurrentThread, SetThreadAffinityMask};

static EFFICIENCY_MASK: OnceLock<usize> = OnceLock::new();
static PROCESS_MASK: OnceLock<usize> = OnceLock::new();
static BULK_ALL_CORES_LOGGED: AtomicBool = AtomicBool::new(false);
static BULK_ECORES_LOGGED: AtomicBool = AtomicBool::new(false);

/// The HLE placement code validates the topology and the process affinity mask.
pub fn configure(efficiency_mask: usize, process_mask: usize) {
    let _ = EFFICIENCY_MASK.set(efficiency_mask);
    let _ = PROCESS_MASK.set(process_mask);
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

/// Switches a pipeline compile worker between all process cores during bulk
/// menu/load-screen builds and E-core-only isolation during gameplay.
pub(crate) fn set_bulk_compile(bulk: bool) {
    let (Some(&eff), Some(&all)) = (EFFICIENCY_MASK.get(), PROCESS_MASK.get()) else {
        return;
    };
    let mask = if bulk { all } else { eff };
    // SAFETY: both masks are validated subsets of the process affinity mask.
    if unsafe { SetThreadAffinityMask(GetCurrentThread(), mask) } == 0 {
        tracing::warn!(
            bulk,
            mask = format_args!("{mask:#06x}"),
            error = %std::io::Error::last_os_error(),
            "device placement: pipeline compile affinity switch rejected"
        );
        return;
    }
    if bulk {
        if !BULK_ALL_CORES_LOGGED.swap(true, Ordering::Relaxed) {
            tracing::info!(
                mask = format_args!("{mask:#06x}"),
                "device placement: bulk pipeline compile using all cores while title is held"
            );
        }
    } else if BULK_ALL_CORES_LOGGED.load(Ordering::Relaxed)
        && !BULK_ECORES_LOGGED.swap(true, Ordering::Relaxed)
    {
        tracing::info!(
            mask = format_args!("{mask:#06x}"),
            "device placement: pipeline compile workers returned to E cores for gameplay"
        );
    }
}
