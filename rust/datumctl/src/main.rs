//! datumctl: the tool that owns the settings file, the generated artifacts and
//! the drift checks. The shell calls it for writes; CI calls it for checks.
//!
//!   datumctl schema js [--check]
//!   datumctl settings get KEY | set KEY JSON | validate [--file F] | normalise [--file F]
//!   datumctl look emit
//!   datumctl palette check | contrast | css
//!   datumctl generate [--check]
//!   datumctl drift [--fix]
//!   datumctl sounds [--out DIR]
use datum_core::{drift, generate, look, palette, schema, sounds};
use serde_json::Value;
use std::io::Write;
use std::path::{Path, PathBuf};

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let code = run(&args);
    std::process::exit(code);
}

fn usage() {
    eprintln!(
        "datumctl COMMAND\n\
         \n\
         \x20 schema js [--check]            print (or check) shell/theme/settings-schema.js\n\
         \x20 settings get KEY               print one value as JSON\n\
         \x20 settings set KEY JSON          validate and write one key, under a lock\n\
         \x20 settings validate [--file F]   check the whole file\n\
         \x20 settings normalise [--file F]  print the file with defaults filled in\n\
         \x20 look emit                      write ~/.local/state/datum/look.json\n\
         \x20 palette check                  validate both palettes\n\
         \x20 palette contrast               print the contrast table\n\
         \x20 generate [--check]             rewrite (or check) Qt, Ghostty and the CSS mirrors\n\
         \x20 drift [--fix]                  check every generated file in the repo\n\
         \x20 sounds [--out DIR]             rebuild shell/sounds/*.wav\n\
         \x20 version"
    );
}

fn run(args: &[String]) -> i32 {
    let a: Vec<&str> = args.iter().map(String::as_str).collect();
    let flag = |name: &str| args.iter().any(|x| x == name);
    let some = |i: usize| a.get(i).copied();
    match (some(0), some(1)) {
        (None, _) | (Some("-h" | "--help" | "help"), _) => {
            usage();
            0
        }
        (Some("version"), _) => {
            println!("datumctl {}", env!("CARGO_PKG_VERSION"));
            0
        }
        (Some("schema"), Some("js")) => {
            if flag("--check") {
                check_text("schema js", &schema::js())
            } else {
                print!("{}", schema::js());
                0
            }
        }
        (Some("palette"), Some("check")) => palette_check(),
        (Some("palette"), Some("contrast")) => palette_contrast(),
        (Some("palette"), Some("css")) => palette_css(),
        (Some("settings"), Some("get")) => match some(2) {
            Some(key) => settings_get(key),
            None => usage_exit(),
        },
        (Some("settings"), Some("set")) => match (some(2), some(3)) {
            (Some(key), Some(json)) => settings_set(key, json, true),
            _ => usage_exit(),
        },
        (Some("settings"), Some("validate")) => {
            let f = file_arg(args).unwrap_or_else(settings_file);
            settings_validate(&f)
        }
        (Some("settings"), Some("normalise")) => {
            let f = file_arg(args).unwrap_or_else(settings_file);
            settings_normalise(&f)
        }
        (Some("look"), Some("emit")) => look_emit(),
        (Some("generate"), _) => generate_cmd(flag("--check")),
        (Some("drift"), _) => drift_cmd(flag("--fix")),
        (Some("sounds"), _) => sounds_cmd(&args),
        _ => {
            eprintln!("datumctl: unknown command {:?}", args.join(" "));
            usage();
            2
        }
    }
}

fn usage_exit() -> i32 {
    usage();
    2
}

fn file_arg(args: &[String]) -> Option<PathBuf> {
    args.iter().position(|x| x == "--file").and_then(|i| args.get(i + 1)).map(PathBuf::from)
}

fn root() -> PathBuf {
    if let Ok(r) = std::env::var("DATUM_REPO") {
        return PathBuf::from(r);
    }
    // The binary lives in <repo>/rust/target/release during development, or is
    // linked into ~/.local/bin from there.
    let exe = std::env::current_exe().ok();
    if let Some(e) = &exe {
        let real = std::fs::canonicalize(e).unwrap_or_else(|_| e.clone());
        for anc in real.ancestors() {
            if anc.join("shell/theme/palettes").is_dir() && anc.join("rust/Cargo.toml").is_file() {
                return anc.to_path_buf();
            }
        }
    }
    if let Ok(h) = std::env::var("HOME") {
        let cfg = std::path::PathBuf::from(&h).join(".config/quickshell/datum");
        if let Ok(real) = std::fs::canonicalize(&cfg)
            && let Some(anc) = real.parent().and_then(|p| p.parent())
        {
            return anc.to_path_buf();
        }
    }
    PathBuf::from(".")
}

fn check_text(what: &str, expected: &str) -> i32 {
    // Compare with the generated file in the checkout when there is one.
    let p = root().join("shell/theme/settings-schema.js");
    match std::fs::read_to_string(&p) {
        Ok(have) if have == expected => {
            println!("ok {what}");
            0
        }
        Ok(_) => {
            eprintln!("{what}: {} is stale; run `make schema`", p.display());
            1
        }
        Err(e) => {
            eprintln!("{what}: {}: {e}", p.display());
            1
        }
    }
}

fn palette_check() -> i32 {
    let r = root();
    let mut bad = false;
    for mode in palette::FILES {
        let p = r.join("shell/theme/palettes").join(format!("{mode}.json"));
        match palette::load(&p) {
            Ok(v) => {
                let errs = palette::check(&v, Some(mode));
                if errs.is_empty() {
                    println!("ok palette {mode}");
                } else {
                    bad = true;
                    for e in errs {
                        eprintln!("FAIL palette {mode}: {e}");
                    }
                }
            }
            Err(e) => {
                bad = true;
                eprintln!("FAIL {e}");
            }
        }
    }
    if bad { 1 } else { 0 }
}

fn palette_contrast() -> i32 {
    let r = root();
    let mut rows = Vec::new();
    for mode in palette::FILES {
        let p = r.join("shell/theme/palettes").join(format!("{mode}.json"));
        match palette::load(&p) {
            Ok(v) => match palette::contrast_report(mode, &v) {
                Ok(rs) => rows.extend(rs),
                Err(e) => {
                    eprintln!("FAIL {e}");
                    return 1;
                }
            },
            Err(e) => {
                eprintln!("FAIL {e}");
                return 1;
            }
        }
    }
    for (label, ratio) in rows {
        println!("{label}: {:.2}", ratio);
    }
    0
}

fn palette_css() -> i32 {
    let r = root();
    let p = match drift::load_palettes(&r) {
        Ok(p) => p,
        Err(e) => {
            eprintln!("FAIL {e}");
            return 1;
        }
    };
    match (generate::css_site(&p["light"], &p["dark"]), generate::css_mockups(&p["light"], &p["dark"])) {
        (Ok(site), Ok(mock)) => {
            println!("--- site/datum.css\n{site}\n--- mockups/lib/datum.css\n{mock}");
            0
        }
        (Err(e), _) | (_, Err(e)) => {
            eprintln!("FAIL {e}");
            1
        }
    }
}

fn settings_file() -> PathBuf {
    look::settings_path()
}

fn read_settings(p: &Path) -> Result<Value, String> {
    match std::fs::read_to_string(p) {
        Ok(text) => serde_json::from_str(&text).map_err(|e| format!("{}: {e}", p.display())),
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => Ok(Value::Object(Default::default())),
        Err(e) => Err(format!("{}: {e}", p.display())),
    }
}

fn settings_get(key: &str) -> i32 {
    match read_settings(&settings_file()) {
        Ok(doc) => {
            let n = schema::normalise(&doc);
            match schema::get_at(&n, key) {
                Some(v) => {
                    println!("{}", serde_json::to_string(&v).unwrap_or_default());
                    0
                }
                None => {
                    eprintln!("datumctl: unknown setting {key:?}");
                    1
                }
            }
        }
        Err(e) => {
            eprintln!("FAIL {e}");
            1
        }
    }
}

/// A lock file guard. Held until dropped.
struct Lock(std::fs::File);
impl Lock {
    fn take(p: &Path) -> Result<Lock, String> {
        let f = std::fs::OpenOptions::new()
            .create(true)
            .write(true)
            .truncate(false)
            .open(p)
            .map_err(|e| format!("{}: {e}", p.display()))?;
        use std::os::unix::io::AsRawFd;
        let r = unsafe { libc::flock(f.as_raw_fd(), libc::LOCK_EX) };
        if r != 0 {
            return Err(format!("lock {}: {}", p.display(), std::io::Error::last_os_error()));
        }
        Ok(Lock(f))
    }
}
impl Drop for Lock {
    fn drop(&mut self) {
        use std::os::unix::io::AsRawFd;
        unsafe {
            libc::flock(self.0.as_raw_fd(), libc::LOCK_UN);
        }
    }
}

/// One key: read the file under a lock, validate, merge, write by rename.
/// Another process writing at the same time cannot lose this write.
fn settings_set(key: &str, json: &str, emit_look: bool) -> i32 {
    let v: Value = match serde_json::from_str(json) {
        Ok(v) => v,
        Err(e) => {
            eprintln!("datumctl: {json:?} is not JSON: {e}");
            return 2;
        }
    };
    let good = match schema::validate(key, &v) {
        Ok(v) => v,
        Err(e) => {
            eprintln!("datum: rejected: {e}");
            return 1;
        }
    };
    let file = settings_file();
    if let Err(e) = write_setting(&file, key, &good) {
        eprintln!("FAIL {e}");
        return 1;
    }
    if emit_look {
        let _ = look_emit_quiet();
    }
    println!("{{\"ok\":true,\"key\":{},\"value\":{}}}", serde_json::to_string(key).unwrap(), good);
    0
}

fn write_setting(file: &Path, key: &str, value: &Value) -> Result<(), String> {
    let dir = file.parent().ok_or("settings file has no folder")?;
    std::fs::create_dir_all(dir).map_err(|e| format!("{}: {e}", dir.display()))?;
    let lock = Lock::take(&file.with_extension("json.lock"))?;
    let mut doc = read_settings(file)?;
    if let Some(o) = doc.as_object_mut() {
        o.insert("version".into(), serde_json::json!(schema::VERSION));
    }
    doc = schema::migrate(doc);
    schema::set_at(doc.as_object_mut().ok_or("settings file is not an object")?, key, value.clone());
    // Rules for the whole file: check against the effective values.
    let effective = schema::normalise(&doc);
    schema::invariants(&effective).map_err(|e| format!("rejected: {e}"))?;
    let text = serde_json::to_string_pretty(&doc).map_err(|e| e.to_string())? + "\n";
    atomic_write(file, &text)?;
    drop(lock);
    Ok(())
}

fn atomic_write(file: &Path, text: &str) -> Result<(), String> {
    let tmp = file.with_extension("json.datum-tmp");
    {
        let mut f = std::fs::File::create(&tmp).map_err(|e| format!("{}: {e}", tmp.display()))?;
        f.write_all(text.as_bytes()).map_err(|e| format!("{}: {e}", tmp.display()))?;
        f.sync_all().map_err(|e| format!("{}: {e}", tmp.display()))?;
    }
    std::fs::rename(&tmp, file).map_err(|e| format!("{}: {e}", file.display()))?;
    Ok(())
}

fn settings_validate(file: &Path) -> i32 {
    let doc = match read_settings(file) {
        Ok(d) => d,
        Err(e) => {
            eprintln!("FAIL {e}");
            return 1;
        }
    };
    let mut bad = false;
    for k in schema::keys() {
        if let Some(v) = schema::get_at(&doc, k.path) {
            if let Err(e) = schema::validate(k.path, &v) {
                bad = true;
                eprintln!("FAIL {e}");
            }
        }
    }
    if let Err(e) = schema::invariants(&schema::normalise(&doc)) {
        bad = true;
        eprintln!("FAIL {e}");
    }
    if bad {
        1
    } else {
        println!("ok {}", file.display());
        0
    }
}

fn settings_normalise(file: &Path) -> i32 {
    match read_settings(file) {
        Ok(doc) => {
            println!("{}", serde_json::to_string_pretty(&schema::normalise(&doc)).unwrap());
            0
        }
        Err(e) => {
            eprintln!("FAIL {e}");
            1
        }
    }
}

fn look_emit_quiet() -> Result<(), String> {
    let r = root();
    let palettes = drift::load_palettes(&r)?;
    let settings = read_settings(&look::settings_path())?;
    let doc = look::derive(&settings, &look::mode(), &palettes);
    look::write(&doc)?;
    Ok(())
}

fn look_emit() -> i32 {
    match look_emit_quiet() {
        Ok(()) => {
            println!("ok {}", look::path().display());
            0
        }
        Err(e) => {
            eprintln!("FAIL {e}");
            1
        }
    }
}

fn generate_cmd(check: bool) -> i32 {
    let r = root();
    let palettes = match drift::load_palettes(&r) {
        Ok(p) => p,
        Err(e) => {
            eprintln!("FAIL {e}");
            return 1;
        }
    };
    let mut want: Vec<(PathBuf, Vec<u8>)> = Vec::new();
    for mode in palette::FILES {
        let p = &palettes[mode];
        match (generate::qt(mode, p), generate::ghostty(mode, p)) {
            (Ok(q), Ok(g)) => {
                want.push((r.join("apps").join(format!("qt-{mode}.colors")), q.into_bytes()));
                want.push((r.join("apps/ghostty").join(format!("datum-{mode}")), g.into_bytes()));
            }
            (Err(e), _) | (_, Err(e)) => {
                eprintln!("FAIL {e}");
                return 1;
            }
        }
    }
    if let Ok(site) = generate::css_site(&palettes["light"], &palettes["dark"]) {
        let f = r.join("site/datum.css");
        if let Ok(t) = std::fs::read_to_string(&f)
            && let Ok(next) = generate::replace_marked(&t, &site, "site/datum.css")
        {
            want.push((f, next.into_bytes()));
        }
    }
    if let Ok(mock) = generate::css_mockups(&palettes["light"], &palettes["dark"]) {
        let f = r.join("mockups/lib/datum.css");
        if let Ok(t) = std::fs::read_to_string(&f)
            && let Ok(next) = generate::replace_marked(&t, &mock, "mockups/lib/datum.css")
        {
            want.push((f, next.into_bytes()));
        }
    }
    let mut stale = 0;
    for (p, bytes) in want {
        let have = std::fs::read(&p).ok();
        if have.as_deref() == Some(bytes.as_slice()) {
            continue;
        }
        if check {
            stale += 1;
            eprintln!("stale {}", p.strip_prefix(&r).unwrap_or(&p).display());
        } else {
            std::fs::write(&p, &bytes).ok();
            println!("wrote {}", p.strip_prefix(&r).unwrap_or(&p).display());
        }
    }
    if check && stale > 0 { 1 } else { 0 }
}

fn drift_cmd(fix: bool) -> i32 {
    let r = root();
    if fix {
        let wrote = drift::fix(&r);
        if wrote.is_empty() {
            println!("nothing to fix");
        }
        for w in wrote {
            println!("wrote {w}");
        }
    }
    let problems = drift::check(&r);
    if problems.is_empty() {
        println!("ok drift");
        0
    } else {
        for p in problems {
            // After a fix, still complain if something could not be written.
            eprintln!("FAIL {p}");
        }
        1
    }
}

fn sounds_cmd(args: &[String]) -> i32 {
    let out = args.iter().position(|x| x == "--out").and_then(|i| args.get(i + 1)).map(PathBuf::from);
    let dir = out.unwrap_or_else(|| root().join("shell/sounds"));
    if let Err(e) = std::fs::create_dir_all(&dir) {
        eprintln!("FAIL {}: {e}", dir.display());
        return 1;
    }
    for (name, bytes) in sounds::files() {
        let p = dir.join(format!("{name}.wav"));
        if let Ok(have) = std::fs::read(&p)
            && have == bytes
        {
            println!("ok {}", p.display());
            continue;
        }
        match std::fs::write(&p, &bytes) {
            Ok(()) => println!("wrote {}", p.display()),
            Err(e) => {
                eprintln!("FAIL {}: {e}", p.display());
                return 1;
            }
        }
    }
    0
}
