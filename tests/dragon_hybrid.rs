// Host-only object called by the C lab. No allocator, asynchronous work or retained pointers.
#![no_std]

#[repr(C)]
pub struct Event {
    segment: u64,
    end_ns: u64,
    duration_ns: u64,
}

#[repr(C)]
#[derive(Default)]
pub struct Summary {
    severe: u64,
    bursts: u64,
    longest: u64,
    peak_ns: u64,
}

/// # Safety
/// Caller owns aligned, initialized events for count entries, and a separate
/// writable Summary. Events may be null only when count is zero.
#[no_mangle]
pub unsafe extern "C" fn dragon_rust_bursts(events: *const Event, count: usize,
                                            output: *mut Summary) -> i32 {
    if output.is_null() || (events.is_null() && count != 0)
        || count > (isize::MAX as usize) / core::mem::size_of::<Event>() {
        return 0;
    }
    let mut summary = Summary::default();
    let mut previous = None::<&Event>;
    let mut length = 0u64;
    for i in 0..count {
        let e = &*events.add(i);
        if e.duration_ns < 50_000_000 || e.duration_ns > e.end_ns { return 0; }
        let start = e.end_ns - e.duration_ns;
        let adjacent = if let Some(p) = previous {
            if e.segment < p.segment || (p.segment == e.segment && start < p.end_ns) {
                return 0;
            }
            p.segment == e.segment && start - p.end_ns <= 250_000_000
        } else { false };
        length = if adjacent { length + 1 } else { 1 };
        if length == 2 { summary.bursts += 1; }
        summary.longest = summary.longest.max(length);
        summary.peak_ns = summary.peak_ns.max(e.duration_ns);
        if e.duration_ns >= 100_000_000 { summary.severe += 1; }
        previous = Some(e);
    }
    *output = summary;
    1
}
