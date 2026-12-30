#!/bin/sh
# Gruv uninstaller for macOS, Linux, and BSD.
set -eu

PREFIX="${GRUV_PREFIX:-$HOME/.local}"
BIN_DIR="${GRUV_BIN_DIR:-}"
SYSTEM=0
PREFIX_SET=0
if [ -n "${GRUV_PREFIX:-}" ]; then PREFIX_SET=1; fi

say() { printf '%s\n' "$*"; }
err() { printf 'gruv-uninstall: %s\n' "$*" >&2; }
die() { err "$*"; exit 1; }

usage() {
  cat <<'EOF'
usage: uninstall.sh [options]

Removes the installed Gruv editor binary.

options:
  --prefix DIR       Install prefix (default: $HOME/.local; env GRUV_PREFIX)
  --bin-dir DIR      Directory containing the gruv binary (default: PREFIX/bin; env GRUV_BIN_DIR)
  --system           Look in /usr/local/bin
  -h, --help         Show this help

environment:
  GRUV_PREFIX, GRUV_BIN_DIR, DESTDIR
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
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

target_dir="${DESTDIR:-}${BIN_DIR}"
target="${target_dir}/gruv"

if [ ! -e "$target" ] && [ ! -L "$target" ]; then
  say "gruv is not installed at ${target}"
  exit 0
fi
if [ -d "$target" ] && [ ! -L "$target" ]; then
  die "${target} is a directory; refusing to remove it"
fi
if [ ! -w "$target_dir" ]; then
  die "cannot remove ${target}: permission denied (use --prefix DIR, run with sudo, or target --system as root)"
fi
if ! rm -f -- "$target" 2>/dev/null; then
  die "failed to remove ${target}"
fi
say "removed ${target}"
