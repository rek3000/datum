# DATUM developer entry points. Run from a checkout.
#   make          check + test
#   make check    lint, drift, schema check, ledger checks (no display needed)
#   make test     Rust unit tests and the schema tests in node
#   make rig      render the shell surfaces in a nested headless Hyprland
#   make install  build the Rust tools and run install.sh
#   make schema / drift / sounds / wasm   single generators
REPO := $(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))
RUST := $(REPO)/rust
DATUMCTL := $(RUST)/target/release/datumctl
CARGO ?= cargo
NODE ?= node

.PHONY: all check test lint drift schema sounds rust wasm install rig clean

all: check test

rust:
	$(CARGO) build --release --manifest-path $(RUST)/Cargo.toml

# The key table lives in rust/datum-core/src/schema.rs; this is its JS copy.
schema: rust
	$(DATUMCTL) schema js > $(REPO)/shell/theme/settings-schema.js

sounds: rust
	$(DATUMCTL) sounds

drift: rust
	$(DATUMCTL) drift $(if $(FIX),--fix,)

lint:
	bash $(REPO)/scripts/design-lint.sh

test: rust
	$(CARGO) test --quiet --manifest-path $(RUST)/Cargo.toml
	$(NODE) $(REPO)/tests/js/schema.test.mjs
	$(NODE) $(REPO)/tests/js/wasm.test.mjs
	$(NODE) $(REPO)/tests/js/cores.test.mjs
	bash $(REPO)/tests/logic.sh
	bash $(REPO)/tests/install.sh

check: test lint
	$(DATUMCTL) schema js --check
	$(DATUMCTL) palette check
	$(DATUMCTL) drift

# Browser build of the palette/settings validator (site/wasm/datum_core.wasm).
wasm: rust
	$(CARGO) build --release --manifest-path $(RUST)/Cargo.toml -p datum-wasm --target wasm32-unknown-unknown
	mkdir -p $(REPO)/site/wasm
	cp $(RUST)/target/wasm32-unknown-unknown/release/datum_wasm.wasm $(REPO)/site/wasm/datum_core.wasm
	$(DATUMCTL) drift --fix >/dev/null
	ls -l $(REPO)/site/wasm/datum_core.wasm

install: rust
	$(REPO)/install.sh

# Nested headless Hyprland + Quickshell; needs a running Wayland session.
rig: rust
	OUT=$(or $(OUT),$(REPO)/../rig-out) bash $(REPO)/tests/rig/run.sh $(SURFACES)

clean:
	$(CARGO) clean --manifest-path $(RUST)/Cargo.toml
