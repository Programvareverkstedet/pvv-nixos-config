#!/usr/bin/env nix-shell
#!nix-shell -i bash -p coreutils git gnused jq nix php.packages.composer
# shellcheck shell=bash

set -euo pipefail

OIDC_MODULE="simplesamlphp/simplesamlphp-module-oidc"
EXTRA_UPDATES=(
  # SSP 2.5.5 locks psr7 3.x, but the oidc module needs guzzle 7 which needs psr7 2.x
  guzzlehttp/psr7
)

PKG_DIR="$(dirname "$(realpath "$0")")"
GIT_ROOT="$(git -C "$PKG_DIR" rev-parse --show-toplevel)"
NIX_FILE="$PKG_DIR/default.nix"
PATCH_FILE="$PKG_DIR/composer-add-oidc-module.patch"

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

set_hash() {
  sed -i -E "s|^(\s*$1 = \")[^\"]*\"|\1$2\"|" "$NIX_FILE"
}

VERSION="$(sed -n -E 's|^\s*version = "(.*)";|\1|p' "$NIX_FILE")"
PREFETCH="$(nix flake prefetch --json "github:simplesamlphp/simplesamlphp/v$VERSION")"
SOURCE_PATH="$(jq -r .storePath <<< "$PREFETCH")"
SOURCE_HASH="$(jq -r .hash <<< "$PREFETCH")"
set_hash hash "$SOURCE_HASH"

cp -r "$SOURCE_PATH" "$WORKDIR/src"
pushd "$WORKDIR/src"
git init -q && git add -A

export COMPOSER_HOME="$WORKDIR/composer"
export COMPOSER_CACHE_DIR="$WORKDIR/composer/cache"
composer require --no-update --no-scripts --no-plugins -n "$OIDC_MODULE:^6.5"
composer update --no-install --no-scripts --no-plugins -n "$OIDC_MODULE" "${EXTRA_UPDATES[@]}"

git diff-files -p > "$PATCH_FILE"
git -C "$PKG_DIR" add --intent-to-add "$PATCH_FILE"

VENDOR_HASH_EXPR="$(cat <<'EOF'
{ gitRoot }: let
  flake = builtins.getFlake "git+file://${gitRoot}";
  pkg = flake.packages.${builtins.currentSystem}.simplesamlphp;
in
  pkg.composerRepository.overrideAttrs {
    outputHash = flake.inputs.nixpkgs.lib.fakeHash;
  }
EOF
)"

VENDOR_HASH="$(
  nix build \
    --no-link \
    --impure \
    --expr "$VENDOR_HASH_EXPR" \
    --argstr gitRoot "$GIT_ROOT" \
    2>&1 \
  | tee /dev/stderr \
  | sed -n -E 's|^\s*got:\s*(sha256-\S+)|\1|p' \
)" || true

set_hash vendorHash "${VENDOR_HASH}"
popd
