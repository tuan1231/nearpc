//! Where the time of a frame goes on the machine that shows it, a second at a time.

use std::{
    sync::Mutex,
    time::{Duration, Instant},
};

#[derive(Default)]
struct Second {
    frames: u32,
    decode: Duration,
    show: Duration,
    worst: Duration,
    on_gpu: bool,
    last_arrival: Option<Instant>,
    gap: Duration,
}

static SECOND: Mutex<Option<Second>> = Mutex::new(None);

fn with(f: impl FnOnce(&mut Second)) {
    f(SECOND.lock().unwrap().get_or_insert_with(Default::default));
}

/// A frame came in from the network.
pub fn arrived(now: Instant) {
    with(|s| {
        if let Some(last) = s.last_arrival {
            s.gap = s.gap.max(now.saturating_duration_since(last));
        }
        s.last_arrival = Some(now);
    });
}

/// A frame was decoded, and then handed to the window.
pub fn shown(decode: Duration, show: Duration, on_gpu: bool) {
    with(|s| {
        s.frames += 1;
        s.decode += decode;
        s.show += show;
        s.worst = s.worst.max(decode + show);
        s.on_gpu = on_gpu;
    });
}

/// The values since the last call, times in tenths of a millisecond. Nothing if no frame came.
pub fn take() -> Vec<(&'static str, u32)> {
    let mut lock = SECOND.lock().unwrap();
    let Some(s) = lock.take() else {
        return vec![];
    };
    // The gap goes on into the next second.
    *lock = Some(Second {
        last_arrival: s.last_arrival,
        ..Default::default()
    });
    if s.frames == 0 {
        return vec![];
    }
    let tenths = |d: Duration| (d.as_micros() / 100) as u32;
    vec![
        ("decode", tenths(s.decode) / s.frames),
        ("show", tenths(s.show) / s.frames),
        ("worst", tenths(s.worst)),
        ("gap", tenths(s.gap)),
        ("on_gpu", s.on_gpu as u32),
    ]
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_second_is_averaged_and_the_next_one_starts_empty() {
        let (ms, start) = (Duration::from_millis, Instant::now());
        take();
        arrived(start);
        arrived(start + ms(7));
        arrived(start + ms(30));
        shown(ms(4), ms(1), true);
        shown(ms(8), ms(1), true);
        assert_eq!(
            take(),
            [
                ("decode", 60),
                ("show", 10),
                ("worst", 90),
                ("gap", 230),
                ("on_gpu", 1)
            ]
        );
        assert!(take().is_empty());
        arrived(start + ms(80));
        shown(ms(5), ms(1), false);
        assert!(take().contains(&("gap", 500)));
    }
}
