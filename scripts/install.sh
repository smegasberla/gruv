#!/bin/sh
# Gruv installer for macOS, Linux, and BSD.
#
# Downloads a prebuilt release binary for this platform when available.
# If no release asset exists (or --from-source is given), downloads the
# source archive and builds Gruv with Blood.
set -eu

REPO="${GRUV_REPO:-smegasberla/gruv}"
VERSION="${GRUV_VERSION:-latest}"
BASE_URL="${GRUV_BASE_URL:-https://github.com}"
PREFIX="${GRUV_PREFIX:-$HOME/.local}"
BIN_DIR="${GRUV_BIN_DIR:-}"
SYSTEM=0
PREFIX_SET=0
if [ -n "${GRUV_PREFIX:-}" ]; then PREFIX_SET=1; fi
FROM_SOURCE="${GRUV_FROM_SOURCE:-0}"
VERIFY="${GRUV_VERIFY:-0}"
BLOOD_BIN_PATH="${BLOOD_BIN:-}"

say() { printf '%s\n' "$*"; }
err() { printf 'gruv-install: %s\n' "$*" >&2; }
die() { err "$*"; exit 1; }

usage() {
  cat <<'EOF'
usage: install.sh [options]

Installs the Gruv editor. By default the latest prebuilt binary is downloaded
from GitHub Releases; if none is available for this platform, Gruv is built
from source with Blood.

options:
  --version VER      Release tag to install (default: latest; env GRUV_VERSION)
  --repo OWNER/REPO  GitHub repository (default: smegasberla/gruv; env GRUV_REPO)
  --prefix DIR       Install prefix (default: $HOME/.local; env GRUV_PREFIX)
  --bin-dir DIR      Directory for the gruv binary (default: PREFIX/bin; env GRUV_BIN_DIR)
  --system           Install to /usr/local/bin
  --from-source      Build from source instead of downloading a release binary
  --verify           Run blood check, lint, and test before a source build
  -h, --help         Show this help

environment:
  GRUV_REPO, GRUV_VERSION, GRUV_BASE_URL, GRUV_PREFIX, GRUV_BIN_DIR,
  GRUV_FROM_SOURCE=1, GRUV_VERIFY=1, DESTDIR, BLOOD_BIN,
  BLOOD_PKG_OFFICIAL_REPO, BLOOD_CC
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --version)
      [ $# -ge 2 ] || die "--version needs a value"
      VERSION=$2
      shift 2
      ;;
    --version=*) VERSION=${1#*=}; shift ;;
    --repo)
      [ $# -ge 2 ] || die "--repo needs a value"
      REPO=$2
      shift 2
      ;;
    --repo=*) REPO=${1#*=}; shift ;;
    --prefix)
      [ $# -ge 2 ] || die "--prefix needs a value"
      PREFIX=$2
      PREFIX_SET=1
      shift 2
      ;;
    --prefix=*)
      PREFIX=${1#*=}
      PREFIX_SET=1
      shift
      ;;
    --bin-dir)
      [ $# -ge 2 ] || die "--bin-dir needs a value"
      BIN_DIR=$2
      shift 2
      ;;
    --bin-dir=*) BIN_DIR=${1#*=}; shift ;;
    --system) SYSTEM=1; shift ;;
    --from-source) FROM_SOURCE=1; shift ;;
    --verify) VERIFY=1; shift ;;
    -h|--help) usage; exit 0 ;;
    --) shift; break ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done
if [ $# -gt 0 ]; then
  die "unexpected argument: $1 (try --help)"
fi

if [ "$SYSTEM" = "1" ] && [ "$PREFIX_SET" = "0" ]; then
  PREFIX=/usr/local
fi
case "$PREFIX" in
  */) [ "$PREFIX" = "/" ] || PREFIX=${PREFIX%/} ;;
esac
if [ -z "$BIN_DIR" ]; then
  BIN_DIR="$PREFIX/bin"
fi

case "$REPO" in
  ""|*..*|*/*/*|*[!A-Za-z0-9._/-]*) die "invalid --repo '${REPO}' (expected OWNER/REPO)" ;;
  */*)
    repo_owner=${REPO%%/*}
    repo_name=${REPO#*/}
    [ -n "$repo_owner" ] && [ -n "$repo_name" ] || die "invalid --repo '${REPO}' (expected OWNER/REPO)"
    ;;
  *) die "invalid --repo '${REPO}' (expected OWNER/REPO)" ;;
esac

WORK=""
cleanup() {
  if [ -n "$WORK" ] && [ -d "$WORK" ]; then
    rm -rf -- "$WORK"
  fi
}
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP

TMP_ROOT="${TMPDIR:-/tmp}"
WORK=$(mktemp -d "${TMP_ROOT%/}/gruv-install.XXXXXX") || die "failed to create a temporary directory under ${TMP_ROOT}"
WORK=$(cd "$WORK" && pwd -P) || die "failed to resolve temporary directory"

OS=""
ARCH=""
detect_os() {
  uname_s=$(uname -s 2>/dev/null || true)
  case "$uname_s" in
    Linux) OS=linux ;;
    Darwin) OS=macos ;;
    FreeBSD) OS=freebsd ;;
    OpenBSD) OS=openbsd ;;
    NetBSD) OS=netbsd ;;
    DragonFly) OS=dragonfly ;;
    MINGW*|MSYS*|CYGWIN*)
      die "Windows detected; run install.ps1 in PowerShell instead (or use WSL with install.sh)"
      ;;
    *)
      die "unsupported operating system: ${uname_s:-unknown} (macOS, Linux, and BSD are supported)"
      ;;
  esac
}

detect_arch() {
  uname_m=$(uname -m 2>/dev/null || true)
  case "$uname_m" in
    x86_64|amd64) ARCH=x86_64 ;;
    aarch64|arm64) ARCH=aarch64 ;;
    armv7*|armv6*) ARCH=armv7 ;;
    i386|i686) ARCH=i686 ;;
    riscv64) ARCH=riscv64 ;;
    ppc64le) ARCH=ppc64le ;;
    s390x) ARCH=s390x ;;
    *) ARCH=$uname_m ;;
  esac
}

http_get() {
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL --connect-timeout 20 --retry 2 -o "$2" "$1"
  elif command -v wget >/dev/null 2>&1; then
    wget -q -T 20 -t 2 -O "$2" "$1"
  elif command -v fetch >/dev/null 2>&1; then
    fetch -q -T 20 -o "$2" "$1"
  else
    err "no HTTP client found (need curl, wget, or fetch)"
    return 1
  fi
}

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print tolower($1)}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print tolower($1)}'
  elif command -v sha256 >/dev/null 2>&1; then
    sha256 -q "$1" | awk '{print tolower($1)}'
  elif command -v openssl >/dev/null 2>&1; then
    openssl dgst -sha256 "$1" | awk '{print tolower($NF)}'
  else
    return 1
  fi
}

verify_checksum() {
  vc_sumfile=$2
  vc_expected=$(awk 'NR == 1 {print tolower($1)}' "$vc_sumfile" 2>/dev/null | tr -d '\r' || true)
  case "$vc_expected" in
    ""|*[!0-9a-f]*) err "invalid SHA-256 checksum file: $vc_sumfile"; return 1 ;;
  esac
  if [ "${#vc_expected}" -ne 64 ]; then
    err "invalid SHA-256 checksum length in: $vc_sumfile"
    return 1
  fi
  vc_actual=$(sha256_of "$1") || { err "no SHA-256 tool found (need sha256sum, shasum, sha256, or openssl)"; return 1; }
  if [ "$vc_actual" != "$vc_expected" ]; then
    err "SHA-256 checksum mismatch for $1"
    return 1
  fi
  return 0
}

verify_release_checksum() {
  rc_url=$1
  rc_out=$2
  if http_get "${rc_url}.sha256" "${rc_out}.sha256" 2>/dev/null; then
    verify_checksum "$rc_out" "${rc_out}.sha256" || return 1
    say "verified SHA-256 checksum"
  else
    say "note: release checksum not available; skipping SHA-256 verification"
  fi
  return 0
}

download_release() {
  dl_out=$1
  if [ "$VERSION" = "latest" ]; then
    dl_url="${BASE_URL}/${REPO}/releases/latest/download/${ASSET}"
    if http_get "$dl_url" "$dl_out" 2>/dev/null; then
      verify_release_checksum "$dl_url" "$dl_out" || return 2
      return 0
    fi
    err "no prebuilt release asset '${ASSET}' in the latest release"
    return 1
  fi
  case "$VERSION" in
    v*) dl_tags="${VERSION} ${VERSION#v}" ;;
    *) dl_tags="v${VERSION} ${VERSION}" ;;
  esac
  for dl_tag in $dl_tags; do
    dl_url="${BASE_URL}/${REPO}/releases/download/${dl_tag}/${ASSET}"
    if http_get "$dl_url" "$dl_out" 2>/dev/null; then
      verify_release_checksum "$dl_url" "$dl_out" || return 2
      return 0
    fi
  done
  err "no prebuilt release asset '${ASSET}' for version '${VERSION}'"
  return 1
}

BLOOD_BIN_FOUND=""
find_blood_bin() {
  BLOOD_BIN_FOUND=""
  if [ -n "$BLOOD_BIN_PATH" ]; then
    if [ -x "$BLOOD_BIN_PATH" ]; then
      BLOOD_BIN_FOUND=$BLOOD_BIN_PATH
      return 0
    fi
    err "BLOOD_BIN is set but not executable: $BLOOD_BIN_PATH"
    return 1
  fi
  if command -v blood >/dev/null 2>&1; then
    BLOOD_BIN_FOUND=$(command -v blood) || true
    if [ -n "$BLOOD_BIN_FOUND" ]; then return 0; fi
  fi
  for candidate in "$HOME/.blood/bin/blood" "$HOME/.local/bin/blood" "$HOME/bin/blood" /usr/local/bin/blood /opt/homebrew/bin/blood /usr/pkg/bin/blood; do
    if [ -x "$candidate" ]; then
      BLOOD_BIN_FOUND=$candidate
      return 0
    fi
  done
  if [ -n "${BLOOD_HOME:-}" ] && [ -x "$BLOOD_HOME/bin/blood" ]; then
    BLOOD_BIN_FOUND="$BLOOD_HOME/bin/blood"
    return 0
  fi
  return 1
}

BLOOD_REPO_DIR=""
resolve_blood_repo() {
  BLOOD_REPO_DIR=""
  if [ -n "${BLOOD_PKG_OFFICIAL_REPO:-}" ]; then
    if [ ! -d "$BLOOD_PKG_OFFICIAL_REPO" ]; then
      die "BLOOD_PKG_OFFICIAL_REPO is set but is not a directory: $BLOOD_PKG_OFFICIAL_REPO"
    fi
    BLOOD_REPO_DIR=$BLOOD_PKG_OFFICIAL_REPO
    return 0
  fi
  if [ -d "$HOME/blood" ]; then
    BLOOD_REPO_DIR="$HOME/blood"
    return 0
  fi
  if command -v git >/dev/null 2>&1; then
    say "Blood repository not found at \$HOME/blood; cloning Blood v0.0.25 (required to resolve Gruv dependencies)..."
    if git clone --quiet --depth 1 --branch v0.0.25 https://github.com/anomalyco/blood.git "$WORK/blood"; then
      BLOOD_REPO_DIR="$WORK/blood"
      return 0
    fi
    die "failed to clone Blood v0.0.25 from https://github.com/anomalyco/blood.git"
  fi
  die "source build requires the Blood repository with the v0.0.25 tag. Clone it with: git clone --depth 1 --branch v0.0.25 https://github.com/anomalyco/blood.git \"\$HOME/blood\" (or install a prebuilt Gruv release binary)."
}

source_build() {
  sb_out=$1
  command -v tar >/dev/null 2>&1 || die "tar is required for source builds"
  mkdir -p "$WORK/src"
  sb_downloaded=0
  if [ "$VERSION" = "latest" ]; then
    for sb_branch in main master; do
      sb_url="${BASE_URL}/${REPO}/archive/refs/heads/${sb_branch}.tar.gz"
      if http_get "$sb_url" "$WORK/gruv-src.tar.gz" 2>/dev/null; then
        sb_downloaded=1
        break
      fi
    done
  else
    case "$VERSION" in
      v*) sb_tags="${VERSION} ${VERSION#v}" ;;
      *) sb_tags="v${VERSION} ${VERSION}" ;;
    esac
    for sb_tag in $sb_tags; do
      sb_url="${BASE_URL}/${REPO}/archive/refs/tags/${sb_tag}.tar.gz"
      if http_get "$sb_url" "$WORK/gruv-src.tar.gz" 2>/dev/null; then
        sb_downloaded=1
        break
      fi
    done
  fi
  if [ "$sb_downloaded" != "1" ]; then
    die "could not download Gruv source from ${BASE_URL}/${REPO} (check --repo / GRUV_REPO, or use a prebuilt release binary)"
  fi
  tar -xzf "$WORK/gruv-src.tar.gz" -C "$WORK/src" || die "failed to extract Gruv source archive"
  SRC_DIR=""
  for dir in "$WORK/src"/*; do
    if [ -d "$dir" ] && [ -f "$dir/package.blood" ]; then
      SRC_DIR=$dir
      break
    fi
  done
  if [ -z "$SRC_DIR" ]; then
    die "downloaded source archive did not contain package.blood"
  fi

  if ! find_blood_bin; then
    die "source build requires the Blood compiler (0.0.25). Install it with: curl -fsSLO https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh && sh install.sh"
  fi
  if [ "$VERIFY" != "1" ] && [ "$FROM_SOURCE" != "1" ]; then
    say "building Gruv from source with Blood..."
  fi
  resolve_blood_repo
  if [ -z "${BLOOD_CC:-}" ]; then
    if ! command -v clang >/dev/null 2>&1 && ! command -v cc >/dev/null 2>&1 && ! command -v gcc >/dev/null 2>&1; then
      die "no C compiler found (install clang or set BLOOD_CC)"
    fi
  fi
  blood_dir=$(dirname "$BLOOD_BIN_FOUND")
  if [ "$VERIFY" = "1" ]; then
    say "running verification (blood check, lint, test)..."
    ( cd "$SRC_DIR" && PATH="${blood_dir}:$PATH" BLOOD_PKG_ALLOW_LOCAL=1 BLOOD_PKG_OFFICIAL_REPO="$BLOOD_REPO_DIR" "$BLOOD_BIN_FOUND" check --all-errors ) || die "blood check failed"
    ( cd "$SRC_DIR" && PATH="${blood_dir}:$PATH" BLOOD_PKG_ALLOW_LOCAL=1 BLOOD_PKG_OFFICIAL_REPO="$BLOOD_REPO_DIR" "$BLOOD_BIN_FOUND" lint ) || die "blood lint failed"
    ( cd "$SRC_DIR" && PATH="${blood_dir}:$PATH" BLOOD_PKG_ALLOW_LOCAL=1 BLOOD_PKG_OFFICIAL_REPO="$BLOOD_REPO_DIR" "$BLOOD_BIN_FOUND" test ) || die "blood test failed"
  fi
  ( cd "$SRC_DIR" && PATH="${blood_dir}:$PATH" BLOOD_PKG_ALLOW_LOCAL=1 BLOOD_PKG_OFFICIAL_REPO="$BLOOD_REPO_DIR" "$BLOOD_BIN_FOUND" build -o "$sb_out" ) || die "blood build failed"
  [ -f "$sb_out" ] || die "blood build did not produce $sb_out"
  chmod 0755 "$sb_out" 2>/dev/null || true
  return 0
}

smoke_test() {
  sm_bin=$1
  chmod 0755 "$sm_bin" 2>/dev/null || true
  sm_rc=0
  "$sm_bin" </dev/null >/dev/null 2>&1 || sm_rc=$?
  if [ "$sm_rc" -eq 2 ] || [ "$sm_rc" -eq 0 ]; then
    return 0
  fi
  err "binary exited with status $sm_rc when started without a terminal (expected 2)"
  return 1
}

install_binary() {
  ib_src=$1
  ib_target_dir="${DESTDIR:-}${BIN_DIR}"
  if ! mkdir -p "$ib_target_dir" 2>/dev/null; then
    die "cannot create install directory: $ib_target_dir"
  fi
  if [ ! -w "$ib_target_dir" ]; then
    die "install directory is not writable: $ib_target_dir (use --prefix DIR, --bin-dir DIR, or sudo with --system)"
  fi
  ib_tmp="${ib_target_dir}/.gruv.tmp.$$"
  if ! cp "$ib_src" "$ib_tmp" 2>/dev/null; then
    rm -f -- "$ib_tmp" 2>/dev/null || true
    die "failed to copy gruv to $ib_target_dir"
  fi
  if ! chmod 0755 "$ib_tmp" 2>/dev/null; then
    rm -f -- "$ib_tmp" 2>/dev/null || true
    die "failed to make $ib_tmp executable"
  fi
  if ! mv -f -- "$ib_tmp" "${ib_target_dir}/gruv" 2>/dev/null; then
    rm -f -- "$ib_tmp" 2>/dev/null || true
    die "failed to install ${ib_target_dir}/gruv"
  fi
  say "installed gruv ${VERSION} -> ${ib_target_dir}/gruv"
  if [ -z "${DESTDIR:-}" ]; then
    case ":${PATH:-}:" in
      *":${ib_target_dir}:"*) ;;
      *)
        say "note: ${ib_target_dir} is not on your PATH. Add it with:"
        say "  export PATH=\"${ib_target_dir}:\$PATH\""
        ;;
    esac
    say "Tip: Gruv renders icons with a Nerd Font; use a terminal configured with one."
  fi
}

detect_os
detect_arch
ASSET="gruv-${OS}-${ARCH}"
say "platform: ${OS}/${ARCH}"

if [ "$FROM_SOURCE" = "1" ]; then
  say "building Gruv from source..."
  source_build "$WORK/gruv"
else
  say "downloading ${ASSET} (${VERSION})..."
  dl_rc=0
  download_release "$WORK/gruv" || dl_rc=$?
  if [ "$dl_rc" -eq 2 ]; then
    die "prebuilt binary failed SHA-256 verification; aborting (use --from-source to build locally instead)"
  elif [ "$dl_rc" -ne 0 ]; then
    say "no prebuilt release binary available for ${OS}/${ARCH}; falling back to source build with Blood"
    source_build "$WORK/gruv"
  fi
fi

if ! smoke_test "$WORK/gruv"; then
  die "Gruv binary failed its startup check"
fi
install_binary "$WORK/gruv"
