//! The settings schema: one table that owns every key's default, type and
//! range. `Settings.qml` imports the generated copy of this table; the
//! Settings app, `datumctl` and the website validator all run the same rules.
use serde_json::{Map, Value, json};

#[derive(Clone, Debug)]
pub enum K {
    Bool,
    Int(i64, i64),
    Num(f64, f64),
    Str,
    Enum(&'static [&'static str]),
    StrList,
    Obj(&'static [(&'static str, K)]),
    List(Box<K>),
    Map(Box<K>),
}

pub struct Key {
    pub path: &'static str,
    pub default: Value,
    pub kind: K,
}

pub const VERSION: u64 = 1;

const TIME_RE: bool = true; // times "HH:MM" are checked by `is_time`

/// Every key. Paths are dotted. `version` is the file format, not a setting.
pub fn keys() -> Vec<Key> {
    let mut k = Vec::new();
    let mut add = |path: &'static str, default: Value, kind: K| k.push(Key { path, default, kind });

    add("desktop.clock", json!(true), K::Bool);
    add("desktop.system", json!(true), K::Bool);
    add("desktop.sun", json!(true), K::Bool);
    add("desktop.media", json!(true), K::Bool);
    add("desktop.wallpaper", json!(""), K::Str);
    add("desktop.scrim", json!(true), K::Bool);

    add("look.face", json!("geist"), K::Str);
    add("look.mono", json!(""), K::Str);
    add("look.appColors", json!(true), K::Bool);
    add("look.reduceMotion", json!(false), K::Bool);

    add("bar.side", json!("top"), K::Enum(&["top", "left"]));
    add("bar.shape", json!("bar"), K::Enum(&["bar", "floating"]));

    add("displays.primary", json!(""), K::Str);

    add("notifications.auto.fullscreen", json!(true), K::Bool);
    add("notifications.auto.sharing", json!(true), K::Bool);
    add("notifications.auto.mirror", json!(true), K::Bool);
    add("notifications.schedule.on", json!(false), K::Bool);
    add("notifications.schedule.from", json!("22:00"), K::Str);
    add("notifications.schedule.to", json!("07:00"), K::Str);
    add("notifications.history", json!(50), K::Int(0, 500));
    add("notifications.muted", json!([]), K::StrList);

    add("sound.ui", json!(false), K::Bool);

    add("time.clock", json!("24"), K::Enum(&["24", "12"]));
    add("time.date", json!("dd.MM.yy"), K::Str);
    add("time.weekStart", json!("monday"), K::Enum(&["monday", "sunday"]));
    add("time.weekNumbers", json!(true), K::Bool);

    add("place.mode", json!("zone"), K::Enum(&["zone", "manual"]));
    add("place.lat", json!(0.0), K::Num(-90.0, 90.0));
    add("place.lon", json!(0.0), K::Num(-180.0, 180.0));
    add("place.name", json!(""), K::Str);

    add("updates.check", json!(true), K::Bool);
    add("updates.seen", json!(""), K::Str);

    add("power.dim", json!(270), K::Int(0, 86_400));
    add("power.lock", json!(300), K::Int(0, 86_400));
    add("power.off", json!(330), K::Int(0, 86_400));
    add("power.suspend", json!(0), K::Int(0, 86_400));
    add("power.low", json!(15), K::Int(2, 100));
    add("power.critical", json!(5), K::Int(1, 100));

    add("input.repeatDelay", json!(600), K::Int(100, 2000));
    add("input.repeatRate", json!(25), K::Int(5, 100));
    add(
        "input.touchpad",
        json!({"tap": true, "natural": false, "dwt": true}),
        K::Obj(&[("tap", K::Bool), ("natural", K::Bool), ("dwt", K::Bool)]),
    );
    // One entry per physical pointer: {"speed": 0, "profile": "adaptive"}.
    add(
        "input.devices",
        json!({}),
        K::Map(Box::new(K::Obj(&[
            ("speed", K::Num(-1.0, 1.0)),
            ("profile", K::Enum(&["adaptive", "flat"])),
        ]))),
    );

    // [{"cmd": "firefox", "on": true}]
    add(
        "startup.apps",
        json!([]),
        K::List(Box::new(K::Obj(&[("cmd", K::Str), ("on", K::Bool)]))),
    );

    add("tour.done", json!(false), K::Bool);
    k
}

fn is_time(s: &str) -> bool {
    let b = s.as_bytes();
    b.len() == 5
        && b[2] == b':'
        && b[0].is_ascii_digit()
        && b[1].is_ascii_digit()
        && b[3].is_ascii_digit()
        && b[4].is_ascii_digit()
        && (b[0] - b'0') * 10 + (b[1] - b'0') < 24
        && (b[3] - b'0') * 10 + (b[4] - b'0') < 60
}

/// Check one value against its kind. Returns the accepted value (numbers may
/// be normalised to integers) or the reason it was refused.
pub fn check(kind: &K, v: &Value) -> Result<Value, String> {
    match kind {
        K::Bool => match v {
            Value::Bool(_) => Ok(v.clone()),
            _ => Err("must be true or false".into()),
        },
        K::Int(lo, hi) => match v {
            Value::Number(n) => match n.as_i64() {
                Some(i) if i >= *lo && i <= *hi => Ok(json!(i)),
                Some(i) => Err(format!("must be between {lo} and {hi}, not {i}")),
                None => Err("must be a whole number".into()),
            },
            _ => Err("must be a whole number".into()),
        },
        K::Num(lo, hi) => match v {
            Value::Number(n) => match n.as_f64() {
                Some(f) if f >= *lo && f <= *hi => Ok(json!(f)),
                Some(f) => Err(format!("must be between {lo} and {hi}, not {f}")),
                None => Err("must be a number".into()),
            },
            _ => Err("must be a number".into()),
        },
        K::Str => match v {
            Value::String(s) => Ok(v.clone()),
            _ => Err("must be text".into()),
        },
        K::Enum(values) => match v {
            Value::String(s) if values.contains(&s.as_str()) => Ok(v.clone()),
            Value::String(s) => Err(format!("must be one of {}, not {s:?}", values.join(", "))),
            _ => Err(format!("must be one of {}", values.join(", "))),
        },
        K::StrList => match v {
            Value::Array(a) if a.iter().all(|x| x.is_string()) => Ok(v.clone()),
            _ => Err("must be a list of words".into()),
        },
        K::Obj(fields) => match v {
            Value::Object(o) => {
                let mut out = Map::new();
                for (k, val) in o {
                    match fields.iter().find(|(n, _)| n == k) {
                        Some((_, kind)) => {
                            out.insert(k.clone(), check(kind, val).map_err(|e| format!("{k} {e}"))?);
                        }
                        None => return Err(format!("unknown field {k}")),
                    }
                }
                Ok(Value::Object(out))
            }
            _ => Err("must be an object".into()),
        },
        K::List(of) => match v {
            Value::Array(a) => {
                let mut out = Vec::with_capacity(a.len());
                for (i, x) in a.iter().enumerate() {
                    out.push(check(of, x).map_err(|e| format!("item {i} {e}"))?);
                }
                Ok(Value::Array(out))
            }
            _ => Err("must be a list".into()),
        },
        K::Map(of) => match v {
            Value::Object(o) => {
                let mut out = Map::new();
                for (k, x) in o {
                    out.insert(k.clone(), check(of, x).map_err(|e| format!("{k} {e}"))?);
                }
                Ok(Value::Object(out))
            }
            _ => Err("must be an object".into()),
        },
    }
}

/// Extra checks that only make sense for a whole file.
pub fn invariants(doc: &Value) -> Result<(), String> {
    let low = doc.pointer("/power/low").and_then(Value::as_i64).unwrap_or(15);
    let crit = doc.pointer("/power/critical").and_then(Value::as_i64).unwrap_or(5);
    if crit >= low {
        return Err(format!("power.critical ({crit}) must be lower than power.low ({low})"));
    }
    for path in ["/notifications/schedule/from", "/notifications/schedule/to"] {
        if let Some(s) = doc.pointer(path).and_then(Value::as_str)
            && !is_time(s)
        {
            return Err(format!("{path} must be HH:MM, not {s:?}"));
        }
    }
    Ok(())
}

/// A key's description, or an error naming the path.
pub fn lookup(path: &str) -> Result<Key, String> {
    let mut found = None;
    for k in keys() {
        if k.path == path {
            found = Some(k);
            break;
        }
    }
    found.ok_or_else(|| format!("unknown setting {path:?}"))
}

/// Check and normalise a value for one key.
pub fn validate(path: &str, v: &Value) -> Result<Value, String> {
    let k = lookup(path)?;
    check(&k.kind, v).map_err(|e| format!("{path} {e}"))
}

/// Defaults as one nested object, with the format version at the top.
pub fn defaults() -> Value {
    let mut root = Map::new();
    root.insert("version".into(), json!(VERSION));
    for k in keys() {
        set_at(&mut root, k.path, k.default);
    }
    Value::Object(root)
}

/// Where a dotted path lives in a nested object.
pub fn get_at(root: &Value, path: &str) -> Option<Value> {
    let mut cur = root;
    for part in path.split('.') {
        cur = cur.get(part)?;
    }
    Some(cur.clone())
}

pub fn set_at(root: &mut Map<String, Value>, path: &str, v: Value) {
    let parts: Vec<&str> = path.split('.').collect();
    let mut cur = root;
    for part in &parts[..parts.len() - 1] {
        let next = cur
            .entry(part.to_string())
            .or_insert_with(|| Value::Object(Map::new()));
        if !next.is_object() {
            *next = Value::Object(Map::new());
        }
        cur = next.as_object_mut().expect("object");
    }
    cur.insert(parts[parts.len() - 1].to_string(), v);
}

/// Fill every missing key from the defaults and drop nothing. Stored values
/// that are invalid are replaced by the default (the file is the user's).
pub fn normalise(doc: &Value) -> Value {
    let mut out = defaults();
    let mut drop = Vec::new();
    for k in keys() {
        if let Some(v) = get_at(doc, k.path) {
            match validate(k.path, &v) {
                Ok(good) => set_at(out.as_object_mut().expect("object"), k.path, good),
                Err(_) => drop.push(k.path),
            }
        }
    }
    out
}

/// Migrate an older file to the current version. No-op at version 1; the
/// hook exists so a future format change has one place to land.
pub fn migrate(doc: Value) -> Value {
    let mut doc = doc;
    if let Some(o) = doc.as_object_mut() {
        let v = o.get("version").and_then(Value::as_u64).unwrap_or(VERSION);
        if v < VERSION {
            o.insert("version".into(), json!(VERSION));
        }
    }
    doc
}

/// The key table as the JavaScript the shell imports (shell/theme/settings-schema.js).
pub fn js() -> String {
    let mut rows = Vec::new();
    for k in keys() {
        rows.push(format!(
            "{}: {{\"kind\":{}, \"default\":{}}}",
            json!(k.path),
            js_kind(&k.kind),
            k.default
        ));
    }
    format!(
        r#".pragma library
// Generated by `datumctl schema js` from rust/datum-core/src/schema.rs.
// Do not edit: change the Rust table and run `make schema`.

var VERSION = {version};
var KEYS = {{
{rows}
}};

// The whole default document.
function defaults() {{
  var out = {{version: VERSION}};
  for (var path in KEYS) setPath(out, path, JSON.parse(JSON.stringify(KEYS[path]["default"])));
  return out;
}}

function setPath(root, path, value) {{
  var parts = path.split("."), o = root;
  for (var i = 0; i < parts.length - 1; i++) {{
    if (typeof o[parts[i]] !== "object" || o[parts[i]] === null) o[parts[i]] = {{}};
    o = o[parts[i]];
  }}
  o[parts[parts.length - 1]] = value;
}}

function getPath(root, path) {{
  var parts = path.split("."), o = root;
  for (var i = 0; i < parts.length; i++) {{
    if (o === null || typeof o !== "object") return undefined;
    o = o[parts[i]];
  }}
  return o;
}}

// Check one value against its kind: {{ok: bool, value: accepted, error: text}}.
function validate(path, v) {{
  var spec = KEYS[path];
  if (!spec) return {{ok: false, value: v, error: "unknown setting " + path}};
  var r = check(spec["kind"], v);
  if (!r.ok) r.error = path + " " + r.error;
  return r;
}}

function check(kind, v) {{
  var bad = function (m) {{ return {{ok: false, value: v, error: m}}; }};
  switch (kind["k"]) {{
    case "bool":
      return typeof v === "boolean" ? {{ok: true, value: v}} : bad("must be true or false");
    case "int":
      if (typeof v !== "number" || !Number.isInteger(v)) return bad("must be a whole number");
      if (v < kind["min"] || v > kind["max"]) return bad("must be between " + kind["min"] + " and " + kind["max"] + ", not " + v);
      return {{ok: true, value: v}};
    case "num":
      if (typeof v !== "number" || !isFinite(v)) return bad("must be a number");
      if (v < kind["min"] || v > kind["max"]) return bad("must be between " + kind["min"] + " and " + kind["max"] + ", not " + v);
      return {{ok: true, value: v}};
    case "str":
      return typeof v === "string" ? {{ok: true, value: v}} : bad("must be text");
    case "enum":
      return typeof v === "string" && kind["v"].indexOf(v) >= 0 ? {{ok: true, value: v}} : bad("must be one of " + kind["v"].join(", "));
    case "strlist":
      return Array.isArray(v) && v.every(function (x) {{ return typeof x === "string"; }}) ? {{ok: true, value: v}} : bad("must be a list of words");
    case "obj": {{
      if (v === null || typeof v !== "object" || Array.isArray(v)) return bad("must be an object");
      var out = {{}};
      for (var k in v) {{
        if (!(k in kind["fields"])) return bad("unknown field " + k);
        var r = check(kind["fields"][k], v[k]);
        if (!r.ok) return {{ok: false, value: v, error: k + " " + r.error}};
        out[k] = r.value;
      }}
      return {{ok: true, value: out}};
    }}
    case "list": {{
      if (!Array.isArray(v)) return bad("must be a list");
      var arr = [];
      for (var i = 0; i < v.length; i++) {{
        var r = check(kind["of"], v[i]);
        if (!r.ok) return {{ok: false, value: v, error: "item " + i + " " + r.error}};
        arr.push(r.value);
      }}
      return {{ok: true, value: arr}};
    }}
    case "map": {{
      if (v === null || typeof v !== "object" || Array.isArray(v)) return bad("must be an object");
      var m = {{}};
      for (var key in v) {{
        var r = check(kind["of"], v[key]);
        if (!r.ok) return {{ok: false, value: v, error: key + " " + r.error}};
        m[key] = r.value;
      }}
      return {{ok: true, value: m}};
    }}
  }}
  return bad("unknown kind");
}}

// Rules for a whole file (power order, clock format).
function invariants(doc) {{
  var low = getPath(doc, "power.low"), crit = getPath(doc, "power.critical");
  if (typeof low === "number" && typeof crit === "number" && crit >= low)
    return "power.critical (" + crit + ") must be lower than power.low (" + low + ")";
  var times = ["notifications.schedule.from", "notifications.schedule.to"];
  for (var i = 0; i < times.length; i++) {{
    var s = getPath(doc, times[i]);
    if (typeof s === "string" && !/^([01][0-9]|2[0-3]):[0-5][0-9]$/.test(s)) return times[i] + " must be HH:MM, not " + s;
  }}
  return "";
}}

// Fill every missing key from the defaults; invalid stored values fall back.
function normalise(doc) {{
  var out = defaults();
  for (var path in KEYS) {{
    var have = getPath(doc, path);
    if (have === undefined) continue;
    var r = check(KEYS[path]["kind"], have);
    if (r.ok) setPath(out, path, r.value);
  }}
  return out;
}}

// Older files to the current version. No-op at version 1.
function migrate(doc) {{
  if (doc === null || typeof doc !== "object") doc = {{}};
  if (typeof doc.version !== "number") doc.version = VERSION;
  if (doc.version < VERSION) doc.version = VERSION;
  return doc;
}}
"#,
        version = VERSION,
        rows = rows.join(",\n")
    )
}

fn js_kind(k: &K) -> String {
    match k {
        K::Bool => json!({"k": "bool"}).to_string(),
        K::Int(lo, hi) => json!({"k": "int", "min": lo, "max": hi}).to_string(),
        K::Num(lo, hi) => json!({"k": "num", "min": lo, "max": hi}).to_string(),
        K::Str => json!({"k": "str"}).to_string(),
        K::Enum(v) => json!({"k": "enum", "v": v}).to_string(),
        K::StrList => json!({"k": "strlist"}).to_string(),
        K::Obj(fields) => {
            let mut m = Map::new();
            for (n, kind) in fields.iter() {
                m.insert((*n).to_string(), serde_json::from_str(&js_kind(kind)).expect("kind"));
            }
            json!({"k": "obj", "fields": Value::Object(m)}).to_string()
        }
        K::List(of) => {
            let inner: Value = serde_json::from_str(&js_kind(of)).expect("kind");
            json!({"k": "list", "of": inner}).to_string()
        }
        K::Map(of) => {
            let inner: Value = serde_json::from_str(&js_kind(of)).expect("kind");
            json!({"k": "map", "of": inner}).to_string()
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    #[test]
    fn every_key_has_a_unique_path() {
        let mut seen = std::collections::HashSet::new();
        for k in keys() {
            assert!(seen.insert(k.path), "duplicate key {}", k.path);
        }
    }

    #[test]
    fn defaults_pass_their_own_checks() {
        for k in keys() {
            assert!(validate(k.path, &k.default).is_ok(), "{} default is invalid", k.path);
        }
        assert!(invariants(&defaults()).is_ok());
        assert_eq!(defaults()["version"], json!(VERSION));
    }

    #[test]
    fn validation_rejects_the_old_failures() {
        assert!(validate("bar.shape", &json!("ruler")).is_err());
        assert!(validate("power.low", &json!(200)).is_err());
        assert!(validate("power.low", &json!("15")).is_err());
        assert!(validate("notifications.muted", &json!(["a", 2])).is_err());
        assert!(validate("input.devices", &json!({"mouse": {"speed": 2.0, "profile": "adaptive"}})).is_err());
        assert!(validate("nope.key", &json!(1)).is_err());
        assert!(validate("startup.apps", &json!([{"cmd": "firefox", "on": true}])).is_ok());
    }

    #[test]
    fn power_order_is_an_invariant() {
        let mut d = defaults();
        set_at(d.as_object_mut().unwrap(), "power.low", json!(3));
        set_at(d.as_object_mut().unwrap(), "power.critical", json!(5));
        assert!(invariants(&d).is_err());
    }

    #[test]
    fn normalise_falls_back_on_bad_values() {
        let doc = json!({"bar": {"shape": "ruler"}, "power": {"low": 20}});
        let n = normalise(&doc);
        assert_eq!(get_at(&n, "bar.shape"), Some(json!("bar")));
        assert_eq!(get_at(&n, "power.low"), Some(json!(20)));
        assert_eq!(get_at(&n, "tour.done"), Some(json!(false)));
    }

    #[test]
    fn js_has_every_key() {
        let js = js();
        for k in keys() {
            assert!(js.contains(&format!("\"{}\"", k.path)), "missing {}", k.path);
        }
    }
}
