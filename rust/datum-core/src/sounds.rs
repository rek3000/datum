//! Interface sounds: one small wooden bar, struck with a soft mallet.
//! Rebuild them with `datumctl sounds`. The output is committed in shell/sounds.
use std::f64::consts::PI;

const RATE: u32 = 48_000;

fn bar(pitch: f64, start: f64, level: f64, ring: f64) -> impl Fn(f64) -> f64 {
    move |t: f64| {
        let t = t - start;
        if t < 0.0 {
            return 0.0;
        }
        let rise = 1.0 - (-t / 0.0025).exp();
        let tone = (2.0 * PI * pitch * t).sin() * (-t / ring).exp();
        let over = 0.16 * (2.0 * PI * pitch * 3.93 * t).sin() * (-t / (ring * 0.22)).exp();
        level * rise * (tone + over)
    }
}

fn save(name: &str, length: f64, strikes: &[Box<dyn Fn(f64) -> f64>]) -> Vec<u8> {
    let n = (RATE as f64 * length) as usize;
    let fade = (RATE as f64 * 0.02) as usize;
    let dry: Vec<f64> = (0..n).map(|i| strikes.iter().map(|s| s(i as f64 / RATE as f64)).sum()).collect();
    let mut pcm = Vec::with_capacity(n * 2);
    for i in 0..n {
        let mut v = dry[i];
        for (d, g) in [(1103usize, 0.16f64), (1759, 0.1), (2683, 0.06)] {
            if i >= d {
                v += g * dry[i - d];
            }
        }
        let tail = f64::min(1.0, (n - i) as f64 / fade as f64);
        let v = (v * tail).clamp(-1.0, 1.0);
        let s = (32767.0 * v) as i16;
        pcm.extend_from_slice(&s.to_le_bytes());
    }
    wav(pcm)
}

fn wav(data: Vec<u8>) -> Vec<u8> {
    let mut out = Vec::with_capacity(44 + data.len());
    let data_len = data.len() as u32;
    out.extend_from_slice(b"RIFF");
    out.extend_from_slice(&(36 + data_len).to_le_bytes());
    out.extend_from_slice(b"WAVEfmt ");
    out.extend_from_slice(&16u32.to_le_bytes());
    out.extend_from_slice(&1u16.to_le_bytes()); // PCM
    out.extend_from_slice(&1u16.to_le_bytes()); // mono
    out.extend_from_slice(&RATE.to_le_bytes());
    out.extend_from_slice(&(RATE * 2).to_le_bytes());
    out.extend_from_slice(&2u16.to_le_bytes());
    out.extend_from_slice(&16u16.to_le_bytes());
    out.extend_from_slice(b"data");
    out.extend_from_slice(&data_len.to_le_bytes());
    out.extend(data);
    out
}

/// The three files, by name.
pub fn files() -> Vec<(&'static str, Vec<u8>)> {
    let tick = save("tick", 0.16, &[Box::new(bar(392.0, 0.0, 0.13, 0.022))]);
    let confirm = save(
        "confirm",
        0.55,
        &[Box::new(bar(392.0, 0.0, 0.17, 0.07)), Box::new(bar(587.3, 0.1, 0.17, 0.11))],
    );
    let error = save(
        "error",
        0.6,
        &[
            Box::new(bar(293.7, 0.0, 0.24, 0.08)),
            Box::new(bar(233.1, 0.14, 0.24, 0.12)),
        ],
    );
    vec![("tick", tick), ("confirm", confirm), ("error", error)]
}
