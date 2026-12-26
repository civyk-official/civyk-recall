#!/bin/sh
# Install Civyk Recall CLI (civyk-recall, civyk-recall-daemon, and optional `brain` symlink)
# on macOS and Linux. Strictly POSIX sh.
#
# Usage:
#   sh install.sh [--version <tag> | --tag <tag>] [--install-dir <dir>] [--base-url <url>]
#                 [--repo <owner/name>] [--verify-cosign] [--no-onboard] [--no-alias] [--no-path]
set -eu

VERSION=
INSTALL_DIR="${HOME:-}/.local/bin"
BASE_URL=
REPO="civyk-official/civyk-recall"
VERIFY_COSIGN=0
NO_ONBOARD=0
NO_ALIAS=0
NO_PATH=0

usage() {
  cat <<'EOF'
Usage: sh install.sh [options]
  --version <tag>, --tag <tag>  release tag to install (default: latest GitHub release)
  --install-dir <dir>           target bin directory (default: $HOME/.local/bin)
  --base-url <url>              override release download base URL (https:// or loopback http://)
  --repo <owner/name>           GitHub repository (default: civyk-official/civyk-recall)
  --verify-cosign               verify SHA256SUMS against SHA256SUMS.sigstore.json with cosign
  --no-onboard                  do not run 'civyk-recall onboard' after install
  --no-alias                    do not create the 'brain' symlink alias
  --no-path                     do not update shell profile PATH notes
  -h, --help                    show this help
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
  --version | --tag)
    [ $# -ge 2 ] || { echo "install: $1 requires a value" >&2; exit 2; }
    VERSION=$2
    shift
    ;;
  --version=*) VERSION=${1#--version=} ;;
  --tag=*) VERSION=${1#--tag=} ;;
  --install-dir)
    [ $# -ge 2 ] || { echo "install: --install-dir requires a directory" >&2; exit 2; }
    INSTALL_DIR=$2
    shift
    ;;
  --install-dir=*) INSTALL_DIR=${1#--install-dir=} ;;
  --base-url)
    [ $# -ge 2 ] || { echo "install: --base-url requires a URL" >&2; exit 2; }
    BASE_URL=$2
    shift
    ;;
  --base-url=*) BASE_URL=${1#--base-url=} ;;
  --repo)
    [ $# -ge 2 ] || { echo "install: --repo requires owner/name" >&2; exit 2; }
    REPO=$2
    shift
    ;;
  --repo=*) REPO=${1#--repo=} ;;
  --verify-cosign) VERIFY_COSIGN=1 ;;
  --no-onboard) NO_ONBOARD=1 ;;
  --no-alias) NO_ALIAS=1 ;;
  --no-path) NO_PATH=1 ;;
  -h | --help)
    usage
    exit 0
    ;;
  *)
    echo "install: unknown option $1" >&2
    exit 2
    ;;
  esac
  shift
done

[ -n "$INSTALL_DIR" ] || {
  echo "install: HOME is not set; pass --install-dir explicitly" >&2
  exit 2
}

case "$REPO" in
*/*/* | '' | /* | */ | *[!A-Za-z0-9._/-]*)
  echo "install: invalid repository name '$REPO'" >&2
  exit 2
  ;;
esac

validate_url() {
  _vu=$1
  case "$_vu" in
  https://*) return 0 ;;
  http://localhost | http://localhost/* | http://localhost:* | \
  http://127.0.0.1 | http://127.0.0.1/* | http://127.0.0.1:* | \
  "http://[::1]" | "http://[::1]/"* | "http://[::1]:"*)
    return 0
    ;;
  *)
    echo "install: refusing download URL '$_vu': must use https:// (plain http:// is allowed only for loopback)" >&2
    return 1
    ;;
  esac
}

normalize_tag() {
  _nt=$(printf '%s' "$1" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
  [ -n "$_nt" ] || { echo "install: release version/tag must not be empty" >&2; return 1; }
  case "$_nt" in
  V*) _nt="v${_nt#V}" ;;
  v*) ;;
  *) _nt="v$_nt" ;;
  esac
  case "$_nt" in
  *..* | v | *[!A-Za-z0-9._-]*)
    echo "install: invalid release tag '$1'" >&2
    return 1
    ;;
  esac
  printf '%s\n' "$_nt"
}

is_loopback_http() {
  case "$1" in
  http://localhost/* | http://localhost:* | http://127.0.0.1/* | http://127.0.0.1:* | http://\[::1\]/* | http://\[::1\]:*)
    return 0
    ;;
  *)
    return 1
    ;;
  esac
}

download_file() {
  _df_url=$1
  _df_dest=$2
  validate_url "$_df_url" || return 1
  if command -v curl >/dev/null 2>&1; then
    if is_loopback_http "$_df_url"; then
      curl -fsSL --retry 3 --max-redirs 10 --proto '=http,https' --proto-redir '=http,https' -o "$_df_dest" "$_df_url"
    else
      curl -fsSL --retry 3 --max-redirs 10 --proto '=https' --proto-redir '=https' -o "$_df_dest" "$_df_url"
    fi
  elif command -v wget >/dev/null 2>&1; then
    wget -q -O "$_df_dest" "$_df_url"
  else
    echo "install: neither curl nor wget is available" >&2
    return 1
  fi
}

sha256_file() {
  _sf=$1
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$_sf" | awk '{ print tolower($1) }'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$_sf" | awk '{ print tolower($1) }'
  else
    echo "install: neither sha256sum nor shasum is available" >&2
    return 1
  fi
}

lookup_sha256() {
  _ls_sums=$1
  _ls_asset=$2
  awk -v target="$_ls_asset" '
    length($1) == 64 && $1 ~ /^[0-9a-fA-F]+$/ {
      hash = tolower($1)
      line = $0
      sub(/^[0-9a-fA-F]+[[:space:]]+\*?/, "", line)
      sub(/\r$/, "", line)
      if (line == target) {
        print hash
        exit
      }
    }
  ' "$_ls_sums"
}

asset_url() {
  _au_tag=$1
  _au_name=$2
  if [ -n "$BASE_URL" ]; then
    _au_base=${BASE_URL%/}
    printf '%s/%s/%s\n' "$_au_base" "$_au_tag" "$_au_name"
  else
    printf 'https://github.com/%s/releases/download/%s/%s\n' "$REPO" "$_au_tag" "$_au_name"
  fi
}

resolve_latest_tag() {
  _rl_dest="$STAGING/latest.json"
  _rl_redirect_err=
  _rl_last_err=
  if [ -n "$BASE_URL" ]; then
    _rl_base=${BASE_URL%/}
    _rl_urls="$_rl_base/latest.json $_rl_base/releases/latest"
  else
    # Prefer GitHub's HTML redirect to avoid unauthenticated API rate limits.
    if command -v curl >/dev/null 2>&1; then
      _rl_redirect_url="https://github.com/$REPO/releases/latest"
      if _rl_hdrs=$(curl -fsSI --retry 3 --proto '=https' --proto-redir '=https' "$_rl_redirect_url" 2>&1); then
        _rl_loc=$(printf '%s\n' "$_rl_hdrs" | tr -d '\r' | awk 'tolower($1) == "location:" { sub(/^[^:]*:[[:space:]]*/, ""); print; exit }')
        _rl_tag=$(printf '%s\n' "$_rl_loc" | sed -n 's|.*/releases/tag/\([^/?#][^/?#]*\)$|\1|p')
        if [ -n "$_rl_tag" ]; then
          normalize_tag "$_rl_tag"
          return 0
        fi
        _rl_redirect_err="redirect from $_rl_redirect_url did not contain a /releases/tag/<tag> Location header"
      else
        _rl_redirect_err=$(printf '%s' "$_rl_hdrs" | tr '\r\n' '  ')
      fi
    else
      _rl_redirect_err="curl not available for redirect lookup"
    fi
    _rl_last_err="redirect lookup: $_rl_redirect_err"
    _rl_urls="https://api.github.com/repos/$REPO/releases/latest"
  fi
  for _rl_u in $_rl_urls; do
    if _rl_dl_err=$(download_file "$_rl_u" "$_rl_dest" 2>&1); then
      _rl_tag=$(tr '\n' ' ' <"$_rl_dest" | sed -nE 's/.*"tag_name"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p')
      if [ -n "$_rl_tag" ]; then
        normalize_tag "$_rl_tag"
        return 0
      fi
      _rl_err_msg="metadata from $_rl_u is missing tag_name"
    else
      _rl_err_msg="$_rl_u: $(printf '%s' "$_rl_dl_err" | tr '\r\n' '  ')"
    fi
    if [ -n "$_rl_last_err" ]; then
      _rl_last_err="$_rl_last_err; $_rl_err_msg"
    else
      _rl_last_err="$_rl_err_msg"
    fi
  done
  echo "install: could not resolve latest Civyk Recall release tag (${_rl_last_err:-no metadata endpoint succeeded})" >&2
  return 1
}

check_linux_glibc() {
  [ "$OS_KIND" = linux ] || return 0
  _gc_ver=
  if command -v getconf >/dev/null 2>&1; then
    _gc_raw=$(getconf GNU_LIBC_VERSION 2>/dev/null || true)
    _gc_ver=$(printf '%s\n' "$_gc_raw" | awk '$2 ~ /^[0-9]+\.[0-9]+/ { print $2; exit }')
  fi
  if [ -z "$_gc_ver" ] && command -v ldd >/dev/null 2>&1; then
    _gc_ldd=$(ldd --version 2>&1 | sed -n '1p' || true)
    case "$_gc_ldd" in
    *musl* | *MUSL*)
      echo "install: detected musl libc ('$_gc_ldd'), which is unsupported; prebuilt Linux binaries require glibc 2.35+ (Ubuntu 22.04+, Debian 12+, Fedora 36+, RHEL 10+)" >&2
      return 1
      ;;
    esac
    _gc_ver=$(printf '%s\n' "$_gc_ldd" | awk '{ for (i = NF; i >= 1; i--) if ($i ~ /^[0-9]+\.[0-9]+/) { print $i; exit } }')
  fi
  [ -n "$_gc_ver" ] || return 0
  _gc_major=$(printf '%s' "$_gc_ver" | awk -F. '{ print $1 + 0 }')
  _gc_minor=$(printf '%s' "$_gc_ver" | awk -F. '{ print $2 + 0 }')
  if [ "$_gc_major" -lt 2 ] || { [ "$_gc_major" -eq 2 ] && [ "$_gc_minor" -lt 35 ]; }; then
    echo "install: detected glibc $_gc_ver, which is too old; prebuilt Linux binaries require glibc 2.35+ (Ubuntu 22.04+, Debian 12+, Fedora 36+, RHEL 10+)" >&2
    return 1
  fi
}

detect_target() {
  _dt_os=$(uname -s)
  _dt_arch=$(uname -m)
  case "$_dt_os" in
  Darwin) OS_KIND=darwin ;;
  Linux) OS_KIND=linux ;;
  *)
    echo "install: unsupported OS '$_dt_os' (expected Darwin or Linux)" >&2
    return 1
    ;;
  esac
  case "$_dt_arch" in
  x86_64 | amd64) ARCH_KIND=x86_64 ;;
  arm64 | aarch64) ARCH_KIND=aarch64 ;;
  *)
    echo "install: unsupported architecture '$_dt_arch' (expected x86_64 or arm64/aarch64)" >&2
    return 1
    ;;
  esac
  case "$OS_KIND:$ARCH_KIND" in
  darwin:aarch64) TARGET_TRIPLE=aarch64-apple-darwin ;;
  darwin:x86_64) TARGET_TRIPLE=x86_64-apple-darwin ;;
  linux:x86_64) TARGET_TRIPLE=x86_64-unknown-linux-gnu ;;
  linux:aarch64) TARGET_TRIPLE=aarch64-unknown-linux-gnu ;;
  *)
    echo "install: unsupported platform $OS_KIND/$ARCH_KIND" >&2
    return 1
    ;;
  esac
}

verify_tar_safe() {
  _vt_archive=$1
  # Reject symlinks, hardlinks, special files, absolute paths, traversal, and unexpected names.
  _vt_list=$(tar -tvzf "$_vt_archive") || {
    echo "install: failed to inspect archive $_vt_archive" >&2
    return 1
  }
  _vt_seen_cli=0
  _vt_seen_daemon=0
  _vt_bad=$(printf '%s\n' "$_vt_list" | awk '
    NF == 0 { next }
    {
      mode = $1
      path = $NF
      sub(/^\.\//, "", path)
      if (substr(mode, 1, 1) != "-") {
        print "non-regular entry: " $0
        exit 1
      }
      if (path ~ /^\// || path ~ /\.\./ || path ~ /\//) {
        print "unsafe entry path: " path
        exit 1
      }
      if (path != "civyk-recall" && path != "civyk-recall-daemon") {
        print "unexpected entry: " path
        exit 1
      }
    }
  ') || {
    echo "install: $_vt_bad" >&2
    return 1
  }
  _vt_names=$(tar -tzf "$_vt_archive")
  printf '%s\n' "$_vt_names" | sed 's|^\./||' | grep -qx 'civyk-recall' && _vt_seen_cli=1
  printf '%s\n' "$_vt_names" | sed 's|^\./||' | grep -qx 'civyk-recall-daemon' && _vt_seen_daemon=1
  [ "$_vt_seen_cli" -eq 1 ] && [ "$_vt_seen_daemon" -eq 1 ] || {
    echo "install: archive is missing civyk-recall or civyk-recall-daemon" >&2
    return 1
  }
}

brain_is_ours() {
  _bo_brain=$1
  if [ ! -e "$_bo_brain" ] && [ ! -L "$_bo_brain" ]; then
    return 0
  fi
  if [ -L "$_bo_brain" ]; then
    _bo_target=$(readlink "$_bo_brain" 2>/dev/null || true)
    case "$_bo_target" in
    civyk-recall | "$INSTALL_DIR/civyk-recall" | */civyk-recall) return 0 ;;
    esac
    return 1
  fi
  if [ -x "$_bo_brain" ]; then
    _bo_ver=$("$_bo_brain" --version 2>/dev/null | awk 'NR == 1 { print; exit }' || true)
    case "$_bo_ver" in
    "civyk-recall "*) return 0 ;;
    esac
  fi
  return 1
}

STAGING=$(mktemp -d)
cleanup() {
  rm -rf "$STAGING"
}
trap cleanup EXIT INT TERM

detect_target
check_linux_glibc
if [ -n "$VERSION" ]; then
  TAG=$(normalize_tag "$VERSION")
else
  TAG=$(resolve_latest_tag)
fi
VER=${TAG#v}
ARCHIVE="civyk-recall-v${VER}-${TARGET_TRIPLE}.tar.gz"

echo "Installing Civyk Recall $TAG ($TARGET_TRIPLE) into $INSTALL_DIR"

SUMS_PATH="$STAGING/SHA256SUMS"
download_file "$(asset_url "$TAG" SHA256SUMS)" "$SUMS_PATH"

if [ "$VERIFY_COSIGN" -eq 1 ]; then
  command -v cosign >/dev/null 2>&1 || {
    echo "install: cosign not found on PATH; cannot satisfy --verify-cosign" >&2
    exit 1
  }
  BUNDLE_PATH="$STAGING/SHA256SUMS.sigstore.json"
  download_file "$(asset_url "$TAG" SHA256SUMS.sigstore.json)" "$BUNDLE_PATH"
  ESCAPED_REPO=$(printf '%s' "$REPO" | sed 's/[.[\*^$()+?{|]/\\&/g')
  cosign verify-blob \
    --bundle "$BUNDLE_PATH" \
    --certificate-identity-regexp "^https://github\\.com/${ESCAPED_REPO}/" \
    --certificate-oidc-issuer "https://token.actions.githubusercontent.com" \
    "$SUMS_PATH"
  echo "Verified Cosign signature on SHA256SUMS."
fi

EXPECTED_HASH=$(lookup_sha256 "$SUMS_PATH" "$ARCHIVE")
[ -n "$EXPECTED_HASH" ] || {
  echo "install: SHA256SUMS is missing an entry for '$ARCHIVE'" >&2
  exit 1
}

ARCHIVE_PATH="$STAGING/$ARCHIVE"
download_file "$(asset_url "$TAG" "$ARCHIVE")" "$ARCHIVE_PATH"

ACTUAL_HASH=$(sha256_file "$ARCHIVE_PATH")
[ "$ACTUAL_HASH" = "$EXPECTED_HASH" ] || {
  echo "install: SHA-256 mismatch for $ARCHIVE (expected $EXPECTED_HASH, got $ACTUAL_HASH)" >&2
  exit 1
}
echo "Verified SHA-256 for $ARCHIVE."

verify_tar_safe "$ARCHIVE_PATH"
EXTRACT_DIR="$STAGING/extract"
mkdir -p "$EXTRACT_DIR"
tar -C "$EXTRACT_DIR" -xzf "$ARCHIVE_PATH" civyk-recall civyk-recall-daemon

mkdir -p "$INSTALL_DIR"
INSTALL_DIR=$(cd "$INSTALL_DIR" && pwd)

BRAIN_DST="$INSTALL_DIR/brain"
BRAIN_OURS=0
if [ "$NO_ALIAS" -eq 0 ] && brain_is_ours "$BRAIN_DST"; then
  BRAIN_OURS=1
fi

for _bin in civyk-recall civyk-recall-daemon; do
  [ -s "$EXTRACT_DIR/$_bin" ] || {
    echo "install: extracted $_bin is missing or empty" >&2
    exit 1
  }
  _tmp="$INSTALL_DIR/$_bin.new"
  cp "$EXTRACT_DIR/$_bin" "$_tmp"
  chmod 0755 "$_tmp"
  if [ "$OS_KIND" = darwin ] && command -v xattr >/dev/null 2>&1; then
    xattr -d com.apple.quarantine "$_tmp" >/dev/null 2>&1 || true
  fi
  mv -f "$_tmp" "$INSTALL_DIR/$_bin"
done

if [ "$NO_ALIAS" -eq 0 ]; then
  if [ "$BRAIN_OURS" -eq 1 ]; then
    ln -sf civyk-recall "$BRAIN_DST"
  else
    echo "install: warning: leaving existing unrelated $BRAIN_DST untouched" >&2
  fi
fi

if [ "$NO_PATH" -eq 0 ]; then
  case ":${PATH:-}:" in
  *":$INSTALL_DIR:"*) ;;
  *)
    _export_line="export PATH=\"$INSTALL_DIR:\$PATH\""
    case "${SHELL:-}" in
    */fish)
      if [ -n "${HOME:-}" ]; then
        _fish_dir="${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d"
        _fish_rc="$_fish_dir/civyk-recall.fish"
        mkdir -p "$_fish_dir"
        _fish_line="fish_add_path --prepend \"$INSTALL_DIR\""
        if [ ! -f "$_fish_rc" ] || ! grep -Fq "$INSTALL_DIR" "$_fish_rc" 2>/dev/null; then
          printf '# Civyk Recall CLI\n%s\n' "$_fish_line" >"$_fish_rc"
          echo "Added $INSTALL_DIR to PATH in $_fish_rc."
        fi
      fi
      echo "Note: add $INSTALL_DIR to your current fish shell PATH with:"
      echo "  fish_add_path --prepend \"$INSTALL_DIR\""
      ;;
    *)
      _rc=
      case "${SHELL:-}" in
      */zsh)
        [ -n "${HOME:-}" ] && _rc="${HOME}/.zshrc"
        ;;
      */bash)
        if [ -n "${HOME:-}" ]; then
          if [ "$OS_KIND" = darwin ] || [ -f "${HOME}/.bash_profile" ]; then
            _rc="${HOME}/.bash_profile"
          else
            _rc="${HOME}/.bashrc"
          fi
        fi
        ;;
      *)
        [ -n "${HOME:-}" ] && _rc="${HOME}/.profile"
        ;;
      esac
      if [ -n "$_rc" ]; then
        if [ ! -f "$_rc" ] || ! grep -Fq "$INSTALL_DIR" "$_rc" 2>/dev/null; then
          printf '\n# Civyk Recall CLI\n%s\n' "$_export_line" >>"$_rc"
          echo "Added $INSTALL_DIR to PATH in $_rc."
        fi
      fi
      echo "Note: add $INSTALL_DIR to your current shell PATH with:"
      echo "  $_export_line"
      ;;
    esac
    ;;
  esac
fi

echo "Installed civyk-recall $TAG to $INSTALL_DIR"

if [ "$NO_ONBOARD" -eq 0 ]; then
  if [ -t 1 ] && (: </dev/tty) 2>/dev/null; then
    "$INSTALL_DIR/civyk-recall" onboard </dev/tty
  else
    echo "Next step: run '$INSTALL_DIR/civyk-recall onboard' (or open a new shell and run 'civyk-recall onboard')."
  fi
fi
