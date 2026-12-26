.PHONY: build release test test-e2e lint fmt check package verify clean install release-patch release-minor release-major msrv \
	fmt-check clippy ci-deps-aarch64 check-aarch64 package-check package-list coverage \
	nix-fmt-check nix-eval nix-shell-smoke nix-check

# Minimum supported Rust version, read from Cargo.toml.
MSRV := $(shell sed -n 's/^rust-version = "\(.*\)"/\1/p' Cargo.toml)

build:
	cargo build

release:
	cargo build --release

test:
	cargo nextest run

test-e2e: release
	QNAP_BIN=./target/release/qnap bash tests/e2e.sh

lint:
	cargo fmt -- --check
	cargo clippy -- -D warnings

fmt:
	cargo fmt

check:
	cargo check --locked

package:
	cargo publish --dry-run --locked --allow-dirty

verify: lint check test package

clean:
	cargo clean

install: release
	cp target/release/qnap ~/.local/bin/qnap

release-patch:
	vership bump patch

release-minor:
	vership bump minor

release-major:
	vership bump major

# Check that the crate builds with the declared minimum supported Rust version.
msrv:
	cargo +$(MSRV) check --locked --all-targets

# CI targets: each runs exactly what its CI step runs.
fmt-check:
	cargo fmt --check

clippy:
	cargo clippy --all-targets --all-features -- -D warnings

# Install the aarch64 cross linker on an Ubuntu runner.
ci-deps-aarch64:
	sudo apt-get update && sudo apt-get install -y gcc-aarch64-linux-gnu

check-aarch64:
	CC_aarch64_unknown_linux_gnu=aarch64-linux-gnu-gcc cargo check --locked --target aarch64-unknown-linux-gnu

package-check:
	cargo publish --dry-run --locked

package-list:
	cargo package --list

coverage:
	cargo tarpaulin --out xml

nix-fmt-check:
	nix fmt -- --check flake.nix nix/*.nix

# Evaluate every supported platform without building during evaluation.
nix-eval:
	nix flake check --all-systems --no-build --no-update-lock-file --option allow-import-from-derivation false

# Smoke-test the development shell.
nix-shell-smoke:
	nix develop --command bash -euc 'cargo --version; rustc --version; cargo nextest --version; test -d "$$RUST_SRC_PATH"'

nix-check:
	nix flake check --print-build-logs --no-update-lock-file
