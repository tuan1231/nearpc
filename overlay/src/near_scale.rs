//! A smaller picture instead of a lower frame rate, for the game mode.
//!
//! Decoding, encoding and sending all take less for a smaller picture. Whichever side cannot
//! keep up steps the size down; the display itself keeps its resolution.

/// The sizes to choose from, in percent of the width and height of the display.
pub const STEPS: [u32; 3] = [100, 75, 50];

/// A side of the picture at `percent`. Encoders only take even sizes.
pub fn scaled(len: usize, percent: u32) -> usize {
    if percent == 0 || percent >= 100 {
        return len;
    }
    ((len * percent as usize / 100) & !1).max(2)
}

/// The step at or below `percent`. 0 means the peer did not ask for one.
pub fn nearest(percent: u32) -> u32 {
    if percent == 0 {
        return STEPS[0];
    }
    *STEPS
        .iter()
        .find(|step| **step <= percent)
        .unwrap_or(&STEPS[STEPS.len() - 1])
}

/// Whether a picture of `size` is one of a display of `display`, at any of the steps.
pub fn is_picture_of(size: (usize, usize), display: (usize, usize)) -> bool {
    STEPS
        .iter()
        .any(|p| size == (scaled(display.0, *p), scaled(display.1, *p)))
}

/// Steps down as soon as one side is overloaded, and back up when it has been fine for a while.
/// Each step up that turns out to be too much doubles that while.
#[derive(Debug)]
pub struct Ladder {
    step: usize,
    settling: u32, // seconds in which the last change still takes effect
    good: u32,     // seconds without an overload
    wait: u32,     // seconds of those before a step up
    climbed: u32,  // seconds left in which an overload is blamed on the last step up
}

impl Default for Ladder {
    fn default() -> Self {
        Self {
            step: 0,
            settling: 0,
            good: 0,
            wait: Self::MIN_WAIT,
            climbed: 0,
        }
    }
}

impl Ladder {
    const SETTLE: u32 = 3;
    const MIN_WAIT: u32 = 60;
    const MAX_WAIT: u32 = 960;
    const BLAME: u32 = 30;

    pub fn percent(&self) -> u32 {
        STEPS[self.step]
    }

    pub fn can_step_down(&self) -> bool {
        self.step + 1 < STEPS.len()
    }

    /// Called once a second. Returns the size to use from now on.
    pub fn tick(&mut self, overloaded: bool) -> u32 {
        self.climbed = self.climbed.saturating_sub(1);
        if self.settling > 0 {
            self.settling -= 1;
            return self.percent();
        }
        if overloaded {
            self.good = 0;
            if self.climbed > 0 {
                self.climbed = 0;
                self.wait = (self.wait * 2).min(Self::MAX_WAIT);
            }
            if self.can_step_down() {
                self.step += 1;
                self.settling = Self::SETTLE;
            }
            return self.percent();
        }
        self.good += 1;
        if self.step > 0 && self.good >= self.wait {
            self.step -= 1;
            self.good = 0;
            self.settling = Self::SETTLE;
            self.climbed = Self::BLAME;
        }
        self.percent()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn sizes_are_even_and_recognized() {
        assert_eq!((scaled(1920, 75), scaled(1080, 75)), (1440, 810));
        assert_eq!((scaled(1366, 75), scaled(768, 50)), (1024, 384));
        assert_eq!(scaled(1081, 100), 1081);
        assert!(is_picture_of((1440, 810), (1920, 1080)));
        assert!(is_picture_of((1920, 1080), (1920, 1080)));
        assert!(!is_picture_of((1280, 1024), (1920, 1080)));
        assert_eq!([0, 100, 99, 60, 10].map(nearest), [100, 100, 75, 50, 50]);
    }

    #[test]
    fn an_overload_steps_down_at_once_and_only_as_far_as_needed() {
        let mut l = Ladder::default();
        assert_eq!(l.tick(true), 75);
        // What is left of the overload while the smaller picture is on its way does not count.
        assert_eq!((0..3).map(|_| l.tick(true)).max(), Some(75));
        assert_eq!((0..50).map(|_| l.tick(false)).min(), Some(75));
        assert_eq!(l.tick(true), 50);
        assert_eq!((0..9).map(|_| l.tick(true)).min(), Some(50));
    }

    #[test]
    fn a_size_that_is_too_much_is_tried_less_and_less() {
        let mut l = Ladder::default();
        // The full size never works, 75 always does.
        let mut changes = vec![];
        let mut last = l.percent();
        for sec in 0..3600 {
            let now = l.tick(last == 100);
            if now != last {
                changes.push((sec, now));
                last = now;
            }
        }
        // An hour with a handful of tries, not one a minute.
        assert!(changes.len() <= 14, "{changes:?}");
        assert!(changes.iter().all(|c| c.1 >= 75));
    }

    #[test]
    fn the_full_size_comes_back_once_the_load_is_gone() {
        let mut l = Ladder::default();
        l.tick(true);
        for _ in 0..70 {
            l.tick(false);
        }
        assert_eq!(l.percent(), 100);
    }
}
