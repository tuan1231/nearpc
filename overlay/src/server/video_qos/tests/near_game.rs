//! The game mode of NearPC: bitrate and picture size give way before the frame rate does.
use super::{
    sim::{run_with, Content, EncoderModel, Link, Scenario},
    *,
};

const FPS_LIMIT: u32 = 144;
const DISPLAY: &str = "game";

fn link(capacity_kbps: Vec<(u32, f64)>) -> Link {
    Link {
        capacity_kbps,
        wobble: 0.05,
        base_rtt_ms: 5.0,
        jitter_median_ms: 2.0,
        jitter_sigma: 0.5,
        loss_per_s: 0.0,
        stall_mean_interval_s: 0.0,
        stall_ms: (0.0, 0.0),
    }
}

fn scenario(link: Link, seed: u64) -> Scenario {
    Scenario {
        name: "game",
        seconds: 150,
        limit: FPS_LIMIT,
        quality: Quality::Custom(1.0),
        abr: true,
        content: Content::Video,
        encoder: EncoderModel::FixedRate,
        link,
        seed,
    }
}

fn session() -> VideoQoS {
    let mut qos = super::smoke::session(FPS_LIMIT, Quality::Custom(2.0));
    qos.abr_config = true;
    qos.new_display(DISPLAY.to_owned());
    qos.set_support_changing_quality(DISPLAY, true);
    qos.user_game(1, true);
    qos.ratio = 2.0;
    for _ in 0..90 {
        second(&mut qos, 5);
    }
    assert_eq!((qos.fps(), qos.picture_scale()), (FPS_LIMIT, 100));
    qos
}

fn second(qos: &mut VideoQoS, delay: u32) {
    qos.advance_ms(1000);
    qos.store_bitrate((6000.0 * qos.ratio) as u32);
    qos.user_network_delay(1, delay);
    let sent = qos.fps() as usize;
    qos.update_display_data(DISPLAY, sent);
}

#[test]
fn a_link_that_gets_slower_costs_sharpness_and_not_frames() {
    // Full quality takes about 29 Mb/s here.
    for (left_kbps, least_fps) in [(20_000.0, 140.0), (10_000.0, 130.0)] {
        let mut fps = [0.0; 2];
        let mut age = [0.0; 2];
        for seed in super::sim::SEEDS {
            let link = link(vec![(0, 100_000.0), (70_000, left_kbps)]);
            for game in [false, true] {
                let r = run_with(&scenario(link.clone(), seed), game);
                let after: Vec<_> = r.trace.iter().filter(|t| t.0 >= 70_000).collect();
                let mean = |f: &dyn Fn(&(u32, u32, u32, f32)) -> u32| {
                    after.iter().map(|t| f(t) as f64).sum::<f64>() / after.len() as f64
                };
                fps[game as usize] += mean(&|t| t.1) / 20.0;
                age[game as usize] += mean(&|t| t.2) / 20.0;
            }
        }
        println!("{left_kbps} kb/s left, without and with: fps {fps:.0?}, queue {age:.0?} ms");
        assert!(fps[1] >= least_fps && fps[1] >= fps[0]);
        assert!(age[1] < age[0]);
    }
}

#[test]
fn the_picture_shrinks_with_the_bitrate_and_grows_back() {
    let mut qos = session();
    for _ in 0..12 {
        second(&mut qos, 300);
        assert_eq!(qos.fps(), FPS_LIMIT);
    }
    assert!(qos.picture_scale() < 100);
    for _ in 0..90 {
        second(&mut qos, 5);
    }
    assert_eq!((qos.fps(), qos.picture_scale()), (FPS_LIMIT, 100));
}

#[test]
fn a_link_that_is_all_but_dead_still_lowers_the_frame_rate() {
    let mut qos = session();
    for _ in 0..10 {
        second(&mut qos, 3000);
    }
    assert!(qos.fps() <= FPS_LIMIT / 4, "{}", qos.fps());
}

#[test]
fn the_slowest_side_picks_the_size() {
    let mut qos = session();
    qos.user_scale_limit(1, 75);
    assert_eq!(qos.picture_scale(), 75);
    for _ in 0..2 {
        qos.on_encode_time(true);
    }
    assert_eq!(qos.picture_scale(), 75, "two slow seconds are no trend");
    for _ in 0..10 {
        qos.on_encode_time(true);
    }
    assert_eq!(qos.picture_scale(), 50);
    qos.set_scaling_failed();
    assert_eq!(qos.picture_scale(), 100);
}

#[test]
fn only_a_game_gets_a_smaller_picture() {
    let mut qos = session();
    qos.user_scale_limit(1, 50);
    qos.user_game(1, false);
    assert_eq!(qos.picture_scale(), 100);
    // A second viewer who does not play keeps the full size for both.
    qos.user_game(1, true);
    qos.users.insert(2, Default::default());
    assert_eq!(qos.picture_scale(), 100);
}
