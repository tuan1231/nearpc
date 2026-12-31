//! The picture of the game mode: encoded smaller than the display when that is what it takes to
//! keep the frame rate. Also where the time of the last second of frames went.
use super::*;
use crate::near_scale::scaled;
use base::message_proto::VideoFrame;
use hbb_common::log;
use scrap::{codec::EncoderApi, EncodeYuvFormat};

/// An encoder of a picture smaller than the display. It spends more bits on each pixel, tells the
/// viewer about the size, and otherwise is the encoder it wraps.
struct ScaledEncoder {
    inner: Encoder,
    percent: u32,
}

impl EncoderApi for ScaledEncoder {
    fn new(_: EncoderCfg, _: bool) -> ResultType<Self> {
        bail!("made by resize")
    }

    fn encode_to_message(&mut self, frame: EncodeInput, ms: i64) -> ResultType<VideoFrame> {
        let mut vf = self.inner.encode_to_message(frame, ms)?;
        vf.near_scale = self.percent;
        Ok(vf)
    }

    fn yuvfmt(&self) -> EncodeYuvFormat {
        self.inner.yuvfmt()
    }

    #[cfg(feature = "vram")]
    fn input_texture(&self) -> bool {
        self.inner.input_texture()
    }

    fn set_quality(&mut self, ratio: f32) -> ResultType<()> {
        self.inner
            .set_quality(VideoQoS::ratio_at(ratio, self.percent))
    }

    fn bitrate(&self) -> u32 {
        self.inner.bitrate()
    }

    fn support_changing_quality(&self) -> bool {
        self.inner.support_changing_quality()
    }

    fn latency_free(&self) -> bool {
        self.inner.latency_free()
    }

    fn is_hardware(&self) -> bool {
        self.inner.is_hardware()
    }

    fn disable(&self) {
        self.inner.disable()
    }
}

pub(super) struct Picture {
    pub percent: u32,
    pub width: usize,
    pub height: usize,
}

impl Picture {
    pub fn new(c: &CapturerInfo, percent: u32) -> Self {
        Self {
            percent,
            width: scaled(c.width, percent),
            height: scaled(c.height, percent),
        }
    }
}

/// The size the picture should have now, if that is not the size it has.
pub(super) fn wanted(source: VideoSource, current: &Picture) -> Option<u32> {
    // Only the Windows capturer is made for it, and only its viewers are told that they may ask.
    if !cfg!(windows) || !source.is_monitor() {
        return None;
    }
    let percent = VIDEO_QOS.lock().unwrap().picture_scale();
    (percent != current.percent).then_some(percent)
}

/// An encoder like the current one, for a picture of another size, with the capturer set up for
/// it. Capture itself goes on, so the viewer only sees the picture get softer or sharper.
pub(super) fn resize(
    c: &mut CapturerInfo,
    name: String,
    quality: f32,
    record: bool,
    portable_service: bool,
    source: VideoSource,
    use_i444: bool,
    picture: &Picture,
) -> ResultType<(Encoder, EncoderCfg)> {
    let codec_format = Encoder::negotiated_codec();
    let cfg = get_encoder_config(
        c,
        name,
        VideoQoS::ratio_at(quality, picture.percent),
        record,
        portable_service,
        source,
        (picture.width, picture.height),
    );
    if codec_format != Encoder::negotiated_codec() || use_i444 != Encoder::use_i444(&cfg) {
        bail!("the codec changed on the way");
    }
    let mut encoder = Encoder::new(cfg.clone(), use_i444)?;
    #[cfg(all(windows, feature = "vram"))]
    {
        let size = (picture.percent != 100).then_some((picture.width, picture.height));
        if encoder.input_texture() && !c.set_picture_size(size) {
            bail!("the graphics card cannot resize the picture");
        }
        c.set_output_texture(encoder.input_texture());
    }
    if picture.percent != 100 {
        encoder = Encoder {
            codec: Box::new(ScaledEncoder {
                inner: encoder,
                percent: picture.percent,
            }),
        };
    }
    log::info!(
        "picture resized to {}% ({}x{})",
        picture.percent,
        picture.width,
        picture.height
    );
    Ok((encoder, cfg))
}

/// The averages of a second of frames, times in tenths of a millisecond.
#[derive(Clone, Copy, Default, Debug, PartialEq)]
pub struct SecondTimes {
    pub sent_fps: u32,
    pub asked_fps: u32,
    pub encode: u32,
    pub deliver: u32,
}

static LAST_SECOND: Mutex<Option<(Instant, SecondTimes)>> = Mutex::new(None);

/// Zeros when nothing moved in the last seconds.
pub fn last_second() -> SecondTimes {
    match *LAST_SECOND.lock().unwrap() {
        Some((at, times)) if at.elapsed() < Duration::from_secs(3) => times,
        _ => Default::default(),
    }
}

pub(super) struct SecondMeter {
    since: Instant,
    frames: u32,
    encode: Duration,
    deliver: Duration,
}

impl SecondMeter {
    pub fn new(since: Instant) -> Self {
        Self {
            since,
            frames: 0,
            encode: Duration::ZERO,
            deliver: Duration::ZERO,
        }
    }

    /// Counts a frame. Once a second it returns the averages.
    pub fn add(
        &mut self,
        encode: Duration,
        deliver: Duration,
        now: Instant,
        spf: Duration,
    ) -> Option<SecondTimes> {
        self.frames += 1;
        self.encode += encode;
        self.deliver += deliver;
        let elapsed = now.saturating_duration_since(self.since);
        if elapsed < Duration::from_secs(1) {
            return None;
        }
        let tenths = |d: Duration| (d.as_micros() / 100) as u32 / self.frames;
        let times = SecondTimes {
            sent_fps: (self.frames as f32 / elapsed.as_secs_f32()).round() as _,
            asked_fps: (1. / spf.as_secs_f32().max(0.001)).round() as _,
            encode: tenths(self.encode),
            deliver: tenths(self.deliver),
        };
        *self = Self::new(now);
        Some(times)
    }
}

/// Encoding holds the frame rate back when it alone takes longer than a frame lasts.
pub(super) fn report(times: SecondTimes) {
    *LAST_SECOND.lock().unwrap() = Some((Instant::now(), times));
    let too_slow = times.asked_fps > 30 && times.encode * times.asked_fps > 10_000;
    VIDEO_QOS.lock().unwrap().on_encode_time(too_slow);
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_second_of_frames_is_averaged() {
        let start = Instant::now();
        let mut meter = SecondMeter::new(start);
        let frame = Duration::from_micros(10_000);
        let ms = Duration::from_millis;
        let mut times = None;
        for i in 1..=100 {
            assert_eq!(times, None);
            times = meter.add(ms(9), ms(1), start + frame * i, ms(1000) / 144);
        }
        let times = times.unwrap();
        assert_eq!((times.sent_fps, times.asked_fps), (100, 144));
        assert_eq!((times.encode, times.deliver), (90, 10));
    }
}
