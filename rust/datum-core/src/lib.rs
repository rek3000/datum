//! DATUM core: the settings schema, palette validation, derived look values,
//! generators for the committed artifacts, and the drift checks.
//! Native users: `datumctl`. Browser users: `datum-wasm` (site palette check).
pub mod drift;
pub mod generate;
pub mod look;
pub mod palette;
pub mod schema;
pub mod sounds;
