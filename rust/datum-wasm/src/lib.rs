//! The same schema and palette rules as `datumctl`, compiled for the browser
//! (site/palette-check.html). Small, no wasm-bindgen: a caller allocates a
//! buffer, passes it in, reads the JSON result back and frees both.
use datum_core::{palette, schema};
use serde_json::{Value, json};
use std::sync::atomic::{AtomicUsize, Ordering};

static LAST_LEN: AtomicUsize = AtomicUsize::new(0);

/// Reserve `len` bytes for the caller.
#[unsafe(no_mangle)]
pub extern "C" fn alloc(len: usize) -> *mut u8 {
    let mut v = Vec::<u8>::with_capacity(len);
    let p = v.as_mut_ptr();
    std::mem::forget(v);
    p
}

/// Free a buffer from `alloc` or from any `*_result` function.
#[unsafe(no_mangle)]
pub extern "C" fn dealloc(ptr: *mut u8, len: usize) {
    unsafe {
        drop(Vec::from_raw_parts(ptr, len, len));
    }
}

/// Length of the last result buffer.
#[unsafe(no_mangle)]
pub extern "C" fn last_len() -> usize {
    LAST_LEN.load(Ordering::Relaxed)
}

fn reply(v: Value) -> *mut u8 {
    let mut s = serde_json::to_vec(&v).unwrap_or_else(|_| b"{}".to_vec());
    s.shrink_to_fit();
    LAST_LEN.store(s.len(), Ordering::Relaxed);
    let p = s.as_mut_ptr();
    std::mem::forget(s);
    p
}

fn input(ptr: *const u8, len: usize) -> Vec<u8> {
    unsafe { std::slice::from_raw_parts(ptr, len).to_vec() }
}

fn tail(ptr: *const u8, len: usize) -> (Value, usize) {
    let text = String::from_utf8_lossy(&input(ptr, len)).to_string();
    let (body, name) = match text.split_once('\n') {
        Some((n, b)) => (b.to_string(), Some(n.to_string())),
        None => (text.clone(), None),
    };
    let v: Value = serde_json::from_str(&body).unwrap_or(Value::Null);
    let name_pos = name.as_ref().map(|n| n.len() + 1).unwrap_or(0);
    let _ = name_pos;
    (v, 0)
}

/// `{name}\n{palette json}` -> {"ok": bool, "errors": [..]}. The name is
/// optional; without it any name is accepted.
#[unsafe(no_mangle)]
pub extern "C" fn palette_check(ptr: *const u8, len: usize) -> *mut u8 {
    let text = String::from_utf8_lossy(&input(ptr, len)).to_string();
    let (name, body) = match text.split_once('\n') {
        Some((n, b)) if !n.trim_start().starts_with('{') => (Some(n.trim().to_string()), b.to_string()),
        _ => (None, text),
    };
    let v: Value = serde_json::from_str(&body).unwrap_or(Value::Null);
    let errs = if v.is_null() {
        vec!["not valid JSON".to_string()]
    } else {
        palette::check(&v, name.as_deref())
    };
    reply(json!({"ok": errs.is_empty(), "errors": errs}))
}

/// `{settings json}` -> {"ok": bool, "errors": [..]}. Unknown keys and bad
/// values are listed; missing keys are fine (defaults fill them).
#[unsafe(no_mangle)]
pub extern "C" fn settings_validate(ptr: *const u8, len: usize) -> *mut u8 {
    let text = String::from_utf8_lossy(&input(ptr, len)).to_string();
    let doc: Value = serde_json::from_str(&text).unwrap_or(Value::Null);
    let mut errs = Vec::new();
    if !doc.is_object() {
        errs.push("not a JSON object".to_string());
    } else {
        for k in schema::keys() {
            if let Some(v) = schema::get_at(&doc, k.path)
                && let Err(e) = schema::validate(k.path, &v)
            {
                errs.push(e);
            }
        }
        let n = schema::normalise(&doc);
        if let Err(e) = schema::invariants(&n) {
            errs.push(e);
        }
    }
    reply(json!({"ok": errs.is_empty(), "errors": errs, "version": schema::VERSION}))
}

/// The default settings document, as JSON.
#[unsafe(no_mangle)]
pub extern "C" fn defaults_json() -> *mut u8 {
    reply(schema::defaults())
}

/// Contrast facts for a palette JSON: [{"label":..,"ratio":..}].
#[unsafe(no_mangle)]
pub extern "C" fn palette_contrast(ptr: *const u8, len: usize) -> *mut u8 {
    let text = String::from_utf8_lossy(&input(ptr, len)).to_string();
    let v: Value = serde_json::from_str(&text).unwrap_or(Value::Null);
    let mode = v.get("name").and_then(Value::as_str).unwrap_or("?.?").to_string();
    match palette::contrast_report(&mode, &v) {
        Ok(rows) => reply(json!({"ok": true, "rows": rows.iter().map(|(l, r)| json!({"label": l, "ratio": r})).collect::<Vec<_>>()})),
        Err(e) => reply(json!({"ok": false, "error": e})),
    }
}
