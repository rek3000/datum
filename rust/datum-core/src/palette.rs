//! Palette files: validation and derived values. A palette is the one place
//! where a mode's colors live; `Theme`, the generators and the website all
//! read from here.
use serde_json::{Value, json};
use std::path::Path;

pub const FILES: [&str; 2] = ["light", "dark"];

/// Hex color tokens every palette must have.
pub const COLORS: [&str; 15] = [
    "paper",
    "surface",
    "paperRaised",
    "well",
    "track",
    "ink",
    "signal",
    "signalText",
    "signalInk",
    "compute",
    "store",
    "link",
    "borderActive",
    "borderInactive",
    "seam",
];

/// Numbers 0..1 every palette must have.
pub const ALPHAS: [&str; 2] = ["inkMutedAlpha", "inkFaintAlpha"];

fn is_hex(s: &str) -> bool {
    let b = s.as_bytes();
    (b.len() == 7 || b.len() == 9) && b[0] == b'#' && b[1..].iter().all(u8::is_ascii_hexdigit)
}

/// Check one palette object. Returns the list of problems; empty is good.
pub fn check(p: &Value, expect_name: Option<&str>) -> Vec<String> {
    let mut errs = Vec::new();
    let o = match p.as_object() {
        Some(o) => o,
        None => return vec!["palette is not an object".into()],
    };
    match o.get("name").and_then(Value::as_str) {
        Some(n) => {
            if let Some(want) = expect_name
                && n != want
            {
                errs.push(format!("name is {n:?}, expected {want:?}"));
            }
        }
        None => errs.push("missing name".into()),
    }
    for key in COLORS {
        match o.get(key) {
            Some(Value::String(s)) if is_hex(s) => {}
            Some(Value::String(s)) => errs.push(format!("{key}: {s:?} is not #RRGGBB or #RRGGBBAA")),
            Some(_) => errs.push(format!("{key} must be text")),
            None => errs.push(format!("missing {key}")),
        }
    }
    for key in ALPHAS {
        match o.get(key).and_then(Value::as_f64) {
            Some(a) if (0.0..=1.0).contains(&a) => {}
            Some(a) => errs.push(format!("{key}: {a} is outside 0..1")),
            None => errs.push(format!("missing {key}")),
        }
    }
    for key in o.keys() {
        let known = key == "name" || COLORS.contains(&key.as_str()) || ALPHAS.contains(&key.as_str());
        if !known {
            errs.push(format!("unknown key {key}"));
        }
    }
    errs
}

pub fn load(path: &Path) -> Result<Value, String> {
    let text = std::fs::read_to_string(path).map_err(|e| format!("{}: {e}", path.display()))?;
    serde_json::from_str(&text).map_err(|e| format!("{}: {e}", path.display()))
}

/// "#RRGGBB" or "#RRGGBBAA" to Hyprland's rgb(RRGGBB) / rgba(RRGGBBAA).
pub fn hypr_color(hex: &str) -> String {
    match hex.len() {
        7 => format!("rgb({})", &hex[1..]),
        9 => format!("rgba({})", &hex[1..]),
        _ => hex.to_string(),
    }
}

/// Relative luminance of a hex color (WCAG), 0..1.
pub fn luminance(hex: &str) -> f64 {
    let rgb: Vec<f64> = (1..7)
        .step_by(2)
        .map(|i| u8::from_str_radix(&hex[i..i + 2], 16).unwrap_or(0) as f64 / 255.0)
        .map(|c| if c <= 0.03928 { c / 12.92 } else { ((c + 0.055) / 1.055).powf(2.4) })
        .collect();
    0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2]
}

/// Contrast ratio of two opaque hex colors.
pub fn contrast(a: &str, b: &str) -> f64 {
    mix_ratio(luminance(a), luminance(b))
}

/// Contrast ratio of a color at `alpha` over `bg` against `bg` itself.
pub fn contrast_alpha(fg: &str, alpha: f64, bg: &str) -> f64 {
    let over = mix_hex(fg, bg, alpha);
    contrast(&over, bg)
}

fn mix_ratio(l1: f64, l2: f64) -> f64 {
    let (hi, lo) = if l1 > l2 { (l1, l2) } else { (l2, l1) };
    (hi + 0.05) / (lo + 0.05)
}

/// `top` at `alpha` over `under`.
pub fn mix_hex(top: &str, under: &str, alpha: f64) -> String {
    let t = rgb(top);
    let u = rgb(under);
    let m: Vec<u8> = t
        .iter()
        .zip(u.iter())
        .map(|(a, b)| (*a as f64 * alpha + *b as f64 * (1.0 - alpha)).round() as u8)
        .collect();
    format!("#{:02X}{:02X}{:02X}", m[0], m[1], m[2])
}

pub fn rgb(hex: &str) -> [u8; 3] {
    [
        u8::from_str_radix(&hex[1..3], 16).unwrap_or(0),
        u8::from_str_radix(&hex[3..5], 16).unwrap_or(0),
        u8::from_str_radix(&hex[5..7], 16).unwrap_or(0),
    ]
}

/// The rgba() form the mockups use: rgba(r,g,b,a).
pub fn css_alpha(hex: &str, alpha: f64) -> String {
    let c = rgb(hex);
    format!("rgba({},{},{},{})", c[0], c[1], c[2], trim_alpha(alpha))
}

fn trim_alpha(a: f64) -> String {
    let s = format!("{a:.2}");
    s.trim_end_matches('0').trim_end_matches('.').to_string()
}

/// A small report a maintainer can read: contrast facts from the docs.
pub fn contrast_report(mode: &str, p: &Value) -> Result<Vec<(String, f64)>, String> {
    let get = |k: &str| p.get(k).and_then(Value::as_str).ok_or_else(|| format!("{mode}: no {k}"));
    let mut rows = Vec::new();
    for (label, fg, alpha, bg) in [
        ("ink on paper", get("ink")?, 1.0, get("paper")?),
        ("ink on surface", get("ink")?, 1.0, get("surface")?),
        ("muted on paper", get("ink")?, p["inkMutedAlpha"].as_f64().unwrap_or(0.0), get("paper")?),
        ("muted on surface", get("ink")?, p["inkMutedAlpha"].as_f64().unwrap_or(0.0), get("surface")?),
        ("signalText on paper", get("signalText")?, 1.0, get("paper")?),
        ("signalText on surface", get("signalText")?, 1.0, get("surface")?),
    ] {
        rows.push((format!("{mode}: {label}"), contrast_alpha(fg, alpha, bg)));
    }
    Ok(rows)
}

pub fn describe() -> Value {
    json!({"colors": COLORS, "alphas": ALPHAS})
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn hex_and_hypr_form() {
        assert!(is_hex("#AABBCC"));
        assert!(is_hex("#AABBCCDD"));
        assert!(!is_hex("AABBCC"));
        assert_eq!(hypr_color("#7D8A92"), "rgb(7D8A92)");
        assert_eq!(hypr_color("#F1F6F81A"), "rgba(F1F6F81A)");
    }

    #[test]
    fn contrast_is_symmetric() {
        assert!((contrast("#FFFFFF", "#000000") - 21.0).abs() < 0.01);
        assert!((contrast("#000000", "#FFFFFF") - 21.0).abs() < 0.01);
    }
}
