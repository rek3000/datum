//! Generated artifacts from the palettes: Qt/KDE colors, Ghostty themes and the CSS palette blocks.
use crate::palette;
use serde_json::Value;

// Terminal colors 1-6 and 9-14, readable on each paper; the rest come from the palette.
const ANSI_LIGHT: [&str; 12] = [
    "#AE220E", "#0A6239", "#6F4800", "#2347C4", "#6730C0", "#085A69", "#951B0A", "#08522F", "#5C3B00", "#1C3AA3",
    "#54269E", "#064A57",
];
const ANSI_DARK: [&str; 12] = [
    "#FF6A4D", "#4FE39A", "#E6B655", "#7FA0FF", "#BE95FF", "#5CC4D6", "#FF8F78", "#7ADFA8", "#EBC67E", "#A0B4FF",
    "#CBADFF", "#8AD7E4",
];

fn ansi(mode: &str) -> &'static [&'static str; 12] {
    if mode == "dark" { &ANSI_DARK } else { &ANSI_LIGHT }
}
fn negative(mode: &str) -> &'static str {
    ansi(mode)[0]
}

fn rgb(hex: &str) -> [u8; 3] {
    palette::rgb(hex)
}

/// top at alpha over under, rounded like the Python original.
fn mix(top: [u8; 3], under: [u8; 3], alpha: f64) -> [u8; 3] {
    let f = |a: u8, b: u8| (a as f64 * alpha + b as f64 * (1.0 - alpha)).round() as u8;
    [f(top[0], under[0]), f(top[1], under[1]), f(top[2], under[2])]
}

fn csv(c: [u8; 3]) -> String {
    format!("{},{},{}", c[0], c[1], c[2])
}

fn hexa(c: [u8; 3]) -> String {
    format!("#{:02X}{:02X}{:02X}", c[0], c[1], c[2])
}

fn get(p: &Value, key: &str) -> Result<String, String> {
    p.get(key)
        .and_then(Value::as_str)
        .map(str::to_string)
        .ok_or_else(|| format!("palette has no {key}"))
}

/// One Qt/KDE color group.
fn group(
    p: &Value,
    name: &str,
    bg: [u8; 3],
    alt: [u8; 3],
    fg: [u8; 3],
    soft: [u8; 3],
    // Qt takes these two from the window colors in every group.
    focus: [u8; 3],
    hover: [u8; 3],
    mode: &str,
    plain: bool,
) -> Result<String, String> {
    let role = |key: &str| -> Result<[u8; 3], String> {
        if plain { Ok(fg) } else { Ok(rgb(&get(p, key)?)) }
    };
    let rows: Vec<(&str, [u8; 3])> = vec![
        ("BackgroundAlternate", alt),
        ("BackgroundNormal", bg),
        ("DecorationFocus", focus),
        ("DecorationHover", hover),
        ("ForegroundActive", role("compute")?),
        ("ForegroundInactive", soft),
        ("ForegroundLink", role("compute")?),
        ("ForegroundNegative", if plain { fg } else { rgb(negative(mode)) }),
        ("ForegroundNeutral", if plain { fg } else { rgb(ansi(mode)[2]) }),
        ("ForegroundNormal", fg),
        ("ForegroundPositive", role("store")?),
        ("ForegroundVisited", role("link")?),
    ];
    let mut out = format!("[Colors:{name}][$i]\n");
    for (k, v) in rows {
        out.push_str(&format!("{k}={}\n", csv(v)));
    }
    Ok(out)
}

/// `apps/qt-<mode>.colors`.
pub fn qt(mode: &str, p: &Value) -> Result<String, String> {
    // Windows stand on the surface layer, a step over the screen.
    let paper = rgb(&get(p, "surface")?);
    let raised = rgb(&get(p, "paperRaised")?);
    let ink = rgb(&get(p, "ink")?);
    let muted_alpha = p.get("inkMutedAlpha").and_then(Value::as_f64).unwrap_or(0.6);
    let muted = mix(ink, paper, muted_alpha);

    let mut parts: Vec<String> = vec![format!("# DATUM {mode}, for Qt and KDE apps. Written by datumctl generate.\n")];
    for (name, bg, alt) in [
        ("Window", paper, raised),
        ("View", raised, paper),
        ("Button", raised, paper),
        ("Header", paper, raised),
        ("Tooltip", raised, paper),
        ("Complementary", paper, raised),
    ] {
        parts.push(group(p, name, bg, alt, ink, muted, ink, muted, mode, false)?);
    }
    parts.push(group(
        p,
        "Selection",
        ink,
        mix(ink, paper, 0.85),
        paper,
        mix(paper, ink, 0.7),
        ink,
        muted,
        mode,
        true,
    )?);
    parts.push(
        "[ColorEffects:Inactive][$i]\n".to_string()
            + &[
                ("Enable", "true"),
                ("ChangeSelectionColor", "true"),
                ("ColorEffect", "0"),
                ("ContrastEffect", "0"),
                ("IntensityEffect", "0"),
            ]
            .iter()
            .map(|(k, v)| format!("{k}={v}\n"))
            .collect::<String>(),
    );
    let wm = [
        ("activeBackground", paper),
        ("activeBlend", ink),
        ("activeForeground", ink),
        ("inactiveBackground", paper),
        ("inactiveBlend", muted),
        ("inactiveForeground", muted),
    ]
    .iter()
    .map(|(k, v)| format!("{k}={}\n", csv(*v)))
    .collect::<String>();
    parts.push(format!("[WM][$i]\n{wm}"));
    Ok(parts.join("\n"))
}

/// `apps/ghostty/datum-<mode>`.
pub fn ghostty(mode: &str, p: &Value) -> Result<String, String> {
    let paper = rgb(&get(p, "surface")?);
    let ink = rgb(&get(p, "ink")?);
    let muted = mix(ink, paper, p.get("inkMutedAlpha").and_then(Value::as_f64).unwrap_or(0.6));
    let a = ansi(mode);
    let (ansi0, ansi8) = if mode == "light" {
        (ink, muted)
    } else {
        (mix(ink, paper, 0.14), muted)
    };
    let (ansi7, ansi15) = if mode == "light" {
        (mix(ink, paper, 0.61), ink)
    } else {
        (mix(ink, paper, 0.8), ink)
    };
    let mut table: Vec<String> = vec![hexa(ansi0)];
    table.extend(a[..6].iter().map(|s| s.to_string()));
    table.push(hexa(ansi7));
    table.push(hexa(ansi8));
    table.extend(a[6..].iter().map(|s| s.to_string()));
    table.push(hexa(ansi15));

    let mut out = String::new();
    for (i, c) in table.iter().enumerate() {
        out.push_str(&format!("palette = {i}={c}\n"));
    }
    let paper_hex = get(p, "surface")?;
    let ink_hex = get(p, "ink")?;
    out.push_str(&format!("background = {paper_hex}\nforeground = {ink_hex}\n"));
    out.push_str(&format!("cursor-color = {ink_hex}\ncursor-text = {paper_hex}\n"));
    out.push_str(&format!("selection-background = {ink_hex}\nselection-foreground = {paper_hex}\n"));
    Ok(out)
}

fn rgba_hex(hex: &str, alpha: f64) -> String {
    format!("{hex}{:02X}", (alpha * 255.0).round() as u8)
}

/// The palette block of `site/datum.css` (between its markers).
pub fn css_site(light: &Value, dark: &Value) -> Result<String, String> {
    let vars = |p: &Value| -> Result<String, String> {
        let alpha = p.get("inkMutedAlpha").and_then(Value::as_f64).unwrap_or(0.6);
        let faint = p.get("inkFaintAlpha").and_then(Value::as_f64).unwrap_or(0.1);
        let ink = get(p, "ink")?;
        Ok(format!(
            "--paper: {}; --ink: {ink}; --muted: {}; --faint: {}; --signal: {};",
            get(p, "paper")?,
            rgba_hex(&ink, alpha),
            rgba_hex(&ink, faint),
            get(p, "signal")?
        ))
    };
    let l = vars(light)?;
    let d = vars(dark)?;
    Ok(format!(
        ":root {{
  color-scheme: light;
  {l}
  --page: min(1304px, 100vw - 48px);
}}
:root[data-mode=\"dark\"] {{
  color-scheme: dark;
  {d}
}}
@media (prefers-color-scheme: dark) {{
  :root:not([data-mode=\"light\"]) {{
    color-scheme: dark;
    {d}
  }}
}}
"
    ))
}

/// The palette blocks of `mockups/lib/datum.css` (between its markers).
pub fn css_mockups(light: &Value, dark: &Value) -> Result<String, String> {
    let vars = |p: &Value| -> Result<String, String> {
        let alpha = p.get("inkMutedAlpha").and_then(Value::as_f64).unwrap_or(0.6);
        let faint = p.get("inkFaintAlpha").and_then(Value::as_f64).unwrap_or(0.1);
        let ink = get(p, "ink")?;
        Ok(format!(
            "--paper: {}; --raised: {}; --ink: {ink};\n  --muted: {}; --faint: {}; --ghost: {};\n  --signal: {}; --on-signal: {};\n  --compute: {}; --store: {}; --link: {};",
            get(p, "paper")?,
            get(p, "paperRaised")?,
            palette::css_alpha(&ink, alpha),
            palette::css_alpha(&ink, faint),
            palette::css_alpha(&ink, 0.06),
            get(p, "signal")?,
            get(p, "signalInk")?,
            get(p, "compute")?,
            get(p, "store")?,
            get(p, "link")?
        ))
    };
    Ok(format!(
        ".light {{\n  {}\n}}\n.dark {{\n  {}\n}}\n",
        vars(light)?,
        vars(dark)?
    ))
}

/// The contrast table in `docs/design-system.md` (between its markers). Rows
/// match the documented pairs; the numbers come from the palettes.
pub fn contrast_md(light: &Value, dark: &Value) -> Result<String, String> {
    let muted = |p: &Value, bg: &str| -> Result<f64, String> {
        let alpha = p.get("inkMutedAlpha").and_then(Value::as_f64).unwrap_or(0.0);
        Ok(palette::contrast_alpha(&get(p, "ink")?, alpha, &get(p, bg)?))
    };
    let channel = |p: &Value| -> Result<f64, String> {
        let track = get(p, "track")?;
        let mut low = f64::MAX;
        for k in ["compute", "store", "link"] {
            low = low.min(palette::contrast(&get(p, k)?, &track));
        }
        Ok(low)
    };
    let ink = |p: &Value, bg: &str| -> Result<f64, String> { Ok(palette::contrast(&get(p, "ink")?, &get(p, bg)?)) };
    let pair = |p: &Value, k: &str, bg: &str| -> Result<f64, String> { Ok(palette::contrast(&get(p, k)?, &get(p, bg)?)) };

    let rows: [(&str, f64, &str, Result<f64, String>, Result<f64, String>); 7] = [
        ("`ink` on `paper`", 4.5, "4.5", ink(light, "paper"), ink(dark, "paper")),
        ("`inkMuted` on `paper`", 4.5, "4.5 (text)", muted(light, "paper"), muted(dark, "paper")),
        ("`inkMuted` on `well`", 4.5, "4.5 (text)", muted(light, "well"), muted(dark, "well")),
        ("`signalText` on `paper`", 4.5, "4.5 (text)", pair(light, "signalText", "paper"), pair(dark, "signalText", "paper")),
        ("`signal` on `track`", 3.0, "3.0 (UI)", pair(light, "signal", "track"), pair(dark, "signal", "track")),
        ("`signalInk` on `signal`", 4.5, "4.5", pair(light, "signalInk", "signal"), pair(dark, "signalInk", "signal")),
        ("Lowest channel on `track` (a meter)", 3.0, "3.0 (UI)", channel(light), channel(dark)),
    ];
    let mut out = String::from("| Pair | Light | Dark | Needed | Result |\n|---|---|---|---|---|\n");
    for (label, need, needed, l, d) in rows {
        let l = l?;
        let d = d?;
        let passes = (l * 10.0).round() / 10.0 >= need && (d * 10.0).round() / 10.0 >= need;
        out.push_str(&format!("| {label} | {l:.1} | {d:.1} | {needed} | {} |\n", if passes { "Pass" } else { "Fail" }));
    }
    Ok(out)
}

pub const DOC_BEGIN: &str = "<!-- >>> palette contrast (generated by datumctl drift --fix) >>> -->";
pub const DOC_END: &str = "<!-- <<< palette contrast <<< -->";

/// Replace the section between arbitrary markers in a file's text.
pub fn replace_between(file: &str, begin: &str, end: &str, body: &str, what: &str) -> Result<String, String> {
    let a = file.find(begin).ok_or_else(|| format!("{what}: begin marker missing"))?;
    let b = file.find(end).ok_or_else(|| format!("{what}: end marker missing"))?;
    if b < a {
        return Err(format!("{what}: markers out of order"));
    }
    let mut out = String::with_capacity(file.len() + body.len());
    out.push_str(&file[..a + begin.len()]);
    out.push('\n');
    out.push_str(body);
    if !body.ends_with('\n') {
        out.push('\n');
    }
    out.push_str(end);
    out.push_str(&file[b + end.len()..]);
    Ok(out)
}

pub const BEGIN: &str = "/* >>> palette (generated by datumctl palette css) >>> */";
pub const END: &str = "/* <<< palette <<< */";

/// Replace the marked section in a file's text.
pub fn replace_marked(file: &str, body: &str, what: &str) -> Result<String, String> {
    let a = file.find(BEGIN).ok_or_else(|| format!("{what}: begin marker missing"))?;
    let b = file.find(END).ok_or_else(|| format!("{what}: end marker missing"))?;
    if b < a {
        return Err(format!("{what}: markers out of order"));
    }
    let mut out = String::with_capacity(file.len() + body.len());
    out.push_str(&file[..a + BEGIN.len()]);
    out.push('\n');
    out.push_str(body);
    if !body.ends_with('\n') {
        out.push('\n');
    }
    out.push_str(END);
    out.push_str(&file[b + END.len()..]);
    Ok(out)
}
