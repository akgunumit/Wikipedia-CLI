#!/bin/sh
# wikirandom installer: https://github.com/akgunumit/Wikipedia-CLI
#
#   curl -fsSL https://raw.githubusercontent.com/akgunumit/Wikipedia-CLI/main/install.sh | sh
#   curl -fsSL https://raw.githubusercontent.com/akgunumit/Wikipedia-CLI/main/install.sh | sh -s -- --yes
#   wget -qO- https://raw.githubusercontent.com/akgunumit/Wikipedia-CLI/main/install.sh | sh   (no curl yet)
#   ./install.sh                         (from a clone: installs that copy)
#   ~/.wikirandom/install.sh --uninstall
#
# Puts the command "wikirandom" in ~/.wikirandom/bin, adds that folder to PATH in the startup file
# of your shell (zsh, bash, fish or sh) unless it is already there, and installs what the reader
# needs with the package manager of the system (Homebrew, apt, dnf, yum, pacman, zypper, apk or
# xbps), asking first. Run it again to update; nothing is installed twice.
#
# Options:
#   -y, --yes            do not ask: take the default answer to every question (needed to install
#                        packages when there is no terminal, e.g. in a Dockerfile)
#   --no-deps            install no packages (only report what is missing)
#   --minimal            the required packages only: no picture or voice extras
#   --with-voice         also install a basic voice for reading aloud on Linux (espeak-ng)
#   --voice=piper|kokoro also set up a natural voice now (needs Python 3.10-3.12; Kokoro ~1 GB)
#   --no-modify-path     do not edit any shell startup file
#   --dir=DIR            install into DIR/bin (default ~/.wikirandom; or WIKIRANDOM_HOME)
#   --ref=REF            branch, tag or commit to install from GitHub (default main; or WIKIRANDOM_REF)
#   --update             update an existing installation (asks nothing about extras; keeps the
#                        repository, ref and PATH choice it was installed with)
#   --uninstall          remove wikirandom; settings, history and bookmarks stay
#   --purge              with --uninstall: also delete settings, history, bookmarks, voices, cache
#   -h, --help           this help
#
# The whole script is read before anything runs (everything is in functions, main is called on
# the last line), so a download cut short does nothing.

# shellcheck disable=SC2016,SC2088   # '$HOME', '~' and '$PATH' are written out on purpose

REPO_SET=${WIKIRANDOM_REPO:+1}; REF_SET=${WIKIRANDOM_REF:+1}
REPO=${WIKIRANDOM_REPO:-akgunumit/Wikipedia-CLI}
REF=${WIKIRANDOM_REF:-main}
DIR=${WIKIRANDOM_HOME:-$HOME/.wikirandom}
NAME=wikirandom
JQ_VERSION=1.7.1      # the static jq downloaded when no package manager can provide one

# ------------------------------------------------------------------------------------------------
# output

setup_output() {
  if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != dumb ]; then
    B=$(printf '\033[1m'); D=$(printf '\033[2m'); R=$(printf '\033[0m')
    G=$(printf '\033[32m'); Y=$(printf '\033[33m'); E=$(printf '\033[31m')
  else
    B=; D=; R=; G=; Y=; E=
  fi
}
step() { printf '\n%s==>%s %s%s%s\n' "$B" "$R" "$B" "$*" "$R"; }
ok()   { printf '  %s✓%s %s\n' "$G" "$R" "$*"; }
note() { printf '  %s\n' "$*"; }
warn() { printf '  %s!%s %s\n' "$Y" "$R" "$*" >&2; }
die()  { printf '%serror:%s %s\n' "$E" "$R" "$*" >&2; exit 1; }

usage() {
  sed -n '2,/^$/{s/^# \{0,1\}//;p;}' "$1" 2>/dev/null && return 0
  printf 'usage: install.sh [--yes] [--no-deps] [--minimal] [--with-voice] [--voice=piper|kokoro]\n'
  printf '                  [--no-modify-path] [--dir=DIR] [--ref=REF] [--update] [--uninstall [--purge]]\n'
  printf 'see https://github.com/%s#installation\n' "$REPO"
}

# ------------------------------------------------------------------------------------------------
# small helpers

have() { command -v "$1" >/dev/null 2>&1; }

# ask <question> <default y|n>: 0 for yes. Reads the answer from the terminal, which still works
# when this script itself arrives on stdin (curl | sh). With --yes the default answer is taken.
# Without a terminal and without --yes nothing is installed: the answer is no.
ask() {
  if [ "$ASSUME_YES" = 1 ]; then [ "$2" = y ]; return; fi
  if [ -z "$TTY" ]; then return 1; fi
  if [ "$2" = y ]; then hint='[Y/n]'; else hint='[y/N]'; fi
  printf '  %s?%s %s %s ' "$B" "$R" "$1" "$hint" > "$TTY"
  read -r reply < "$TTY" || reply=
  case "$reply" in
    [Yy]*) return 0 ;;
    [Nn]*) return 1 ;;
    *)     [ "$2" = y ] ;;
  esac
}

# fetch <url> <file>
fetch() {
  if have curl; then curl -fsSL --retry 2 --connect-timeout 20 -o "$2" "$1"
  elif have wget; then wget -q -O "$2" "$1"
  else return 1
  fi
}

# a path for messages and startup files: $HOME/... rather than /home/me/...
tilde() { case "$1" in "$HOME"/*) printf '~/%s' "${1#"$HOME"/}" ;; *) printf '%s' "$1" ;; esac; }
home_rel() { case "$1" in "$HOME"/*) printf '$HOME/%s' "${1#"$HOME"/}" ;; *) printf '%s' "$1" ;; esac; }

# the first bash >= 4 found, or nothing
find_bash4() {
  for b in "$(command -v bash 2>/dev/null)" /opt/homebrew/bin/bash /usr/local/bin/bash /home/linuxbrew/.linuxbrew/bin/bash /bin/bash /usr/bin/bash; do
    [ -n "$b" ] && [ -x "$b" ] || continue
    if "$b" -c '[ "${BASH_VERSINFO[0]}" -ge 4 ]' 2>/dev/null; then printf '%s\n' "$b"; return 0; fi
  done
  return 1
}

# jq_works <jq>: can it run what the reader asks of it? (regular expressions need a jq built with
# oniguruma; version strings vary too much to be compared: jq-1.6, jq-1.7.1-apple...)
JQ_PROBE='(-1.2345 | if . < 0 then -. else . end | . * 1000 + 0.5 | floor / 1000) == 1.235 and ("a\tb" | test("\\t")) and ("x_y" | gsub("_"; " ")) == "x y" and ([1, "a"] | @tsv) == "1\ta"'
jq_works() { "$1" -n -e "$JQ_PROBE" >/dev/null 2>&1; }
# jq_ok: the jq the reader will find works (the one in DIR/bin comes first in PATH once installed)
jq_ok() {
  if [ -x "$DIR/bin/jq" ] && jq_works "$DIR/bin/jq"; then JQ=$DIR/bin/jq; return 0; fi
  if have jq && jq_works jq; then JQ=jq; return 0; fi
  return 1
}

# perl with its Unicode tables (letters, lower case), as the reader's text programs use them
perl_ok() { have perl && perl -Mutf8 -CSD -e 'exit((("\x{3b1}" =~ /^\p{L}$/) && lc("\x{394}") eq "\x{3b4}") ? 0 : 1)' 2>/dev/null; }

# ------------------------------------------------------------------------------------------------
# platform and package manager

detect_platform() {
  OS=$(uname -s 2>/dev/null || echo unknown)
  ARCH=$(uname -m 2>/dev/null || echo unknown)
  WSL=0
  case "$OS" in
    Linux) grep -qi microsoft /proc/version 2>/dev/null && WSL=1 ;;
  esac
  DISTRO=
  if [ -r /etc/os-release ]; then
    DISTRO=$(sed -n 's/^PRETTY_NAME="\{0,1\}\([^"]*\)"\{0,1\}$/\1/p' /etc/os-release | head -n 1)
  fi
  [ "$OS" = Darwin ] && DISTRO="macOS $(sw_vers -productVersion 2>/dev/null)"
  [ -n "$DISTRO" ] || DISTRO=$OS
  [ "$WSL" = 1 ] && DISTRO="$DISTRO on WSL"
}

find_brew() {
  BREW=
  for b in "$(command -v brew 2>/dev/null)" /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew "$HOME/.linuxbrew/bin/brew"; do
    if [ -n "$b" ] && [ -x "$b" ]; then BREW=$b; return 0; fi
  done
  return 1
}

detect_pm() {
  PM=
  if [ "$OS" = Darwin ]; then
    find_brew && PM=brew
    return 0
  fi
  # the system's own manager when it can be run as root; Linuxbrew (which refuses root) for users
  # without sudo rights on shared machines
  for c in apt-get dnf yum zypper pacman apk xbps-install; do
    if have "$c"; then PM=$c; break; fi
  done
  if [ -n "$PM" ] && [ "$(id -u)" != 0 ] && ! have sudo && ! have doas && find_brew; then PM=brew; fi
  [ -z "$PM" ] && find_brew && PM=brew
  return 0
}

# the package that provides <thing> with the current package manager (empty: none known)
pkg_for() {
  case "$PM:$1" in
    *:bash|*:curl|*:jq|*:chafa|*:espeak-ng) printf '%s' "$1" ;;
    brew:perl)                     printf perl ;;
    apt-get:perl)                  printf perl ;;
    dnf:perl|yum:perl)             printf perl-interpreter ;;
    zypper:perl|pacman:perl|apk:perl|xbps-install:perl) printf perl ;;
    apt-get:pgrep|zypper:pgrep)    printf procps ;;
    dnf:pgrep|yum:pgrep|pacman:pgrep|xbps-install:pgrep) printf procps-ng ;;
    apk:pgrep)                     printf procps ;;
    apt-get:tput)                  printf ncurses-bin ;;
    zypper:tput)                   printf ncurses-utils ;;
    dnf:tput|yum:tput|pacman:tput|apk:tput|xbps-install:tput) printf ncurses ;;
    # a WAV player for the natural voices: paplay where a PulseAudio / PipeWire server answers
    # (desktops, WSLg), aplay on plain ALSA systems
    pacman:pulse)                  printf libpulse ;;
    *:pulse)                       printf pulseaudio-utils ;;
    *:alsa)                        printf alsa-utils ;;
  esac
}

# run a command as root: directly, or with sudo / doas
as_root() {
  if [ "$(id -u)" = 0 ]; then "$@"
  elif have sudo; then sudo "$@"
  elif have doas; then doas "$@"
  else return 127
  fi
}
can_root() {
  [ "$(id -u)" = 0 ] && return 0
  if have sudo; then
    [ -n "$TTY" ] && return 0          # sudo asks for the password on the terminal
    sudo -n true 2>/dev/null; return
  fi
  have doas && [ -n "$TTY" ]
}
root_prefix() {
  if [ "$(id -u)" = 0 ]; then printf ''
  elif have sudo; then printf 'sudo '
  elif have doas; then printf 'doas '
  else printf 'sudo '
  fi
}

# the command that installs packages, as text (for messages)
pm_command() {
  case "$PM" in
    brew)         printf 'brew install %s' "$*" ;;
    apt-get)      printf '%sapt-get install -y %s' "$(root_prefix)" "$*" ;;
    dnf|yum)      printf '%s%s install -y %s' "$(root_prefix)" "$PM" "$*" ;;
    zypper)       printf '%szypper install %s' "$(root_prefix)" "$*" ;;
    pacman)       printf '%spacman -S --needed %s' "$(root_prefix)" "$*" ;;
    apk)          printf '%sapk add %s' "$(root_prefix)" "$*" ;;
    xbps-install) printf '%sxbps-install -S %s' "$(root_prefix)" "$*" ;;
  esac
}

APT_UPDATED=0
# pm_install <packages...>: 0 when the package manager succeeded. Its stdin is /dev/null so that
# nothing it starts can eat the rest of this script when it arrives through a pipe.
pm_install() {
  case "$PM" in
    brew)
      HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ENV_HINTS=1 HOMEBREW_NO_INSTALL_CLEANUP=1 \
        "$BREW" install "$@" </dev/null ;;
    apt-get)
      if [ "$APT_UPDATED" = 0 ]; then
        as_root apt-get update -qq </dev/null || warn "apt-get update failed; trying the install anyway"
        APT_UPDATED=1
      fi
      as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@" </dev/null ;;
    dnf)          as_root dnf install -y "$@" </dev/null ;;
    yum)          as_root yum install -y "$@" </dev/null ;;
    zypper)       as_root zypper --non-interactive install "$@" </dev/null ;;
    pacman)       as_root pacman -S --needed --noconfirm "$@" </dev/null ;;
    apk)          as_root apk add --no-cache "$@" </dev/null ;;
    xbps-install) as_root xbps-install -Sy "$@" </dev/null ;;
    *) return 1 ;;
  esac
}

# install <label> <packages...>: install, or explain how to; 0 on success
install_pkgs() {
  label=$1; shift
  [ $# -gt 0 ] || return 1
  if [ -z "$PM" ]; then
    warn "no package manager found to install $label ($*)"
    return 1
  fi
  if [ "$PM" != brew ] && ! can_root; then
    warn "$label needs administrator rights to install; run:  $(pm_command "$@")"
    return 1
  fi
  note "installing $label: $(pm_command "$@")"
  if pm_install "$@"; then return 0; fi
  warn "the installation of $label failed; you can run it yourself:  $(pm_command "$@")"
  [ "$PM" = pacman ] && note "(on Arch, an out-of-date package database is the usual cause: sudo pacman -Syu)"
  [ "$PM" = dnf ] && [ "$1" = chafa ] && note "(on RHEL, Rocky and Alma, chafa comes from EPEL: sudo dnf install epel-release)"
  return 1
}

# jq from its GitHub release, into DIR/bin, when no package manager can provide it
install_static_jq() {
  case "$OS:$ARCH" in
    Darwin:arm64)               asset=jq-macos-arm64 ;;
    Darwin:x86_64)              asset=jq-macos-amd64 ;;
    Linux:x86_64|Linux:amd64)   asset=jq-linux-amd64 ;;
    Linux:aarch64|Linux:arm64)  asset=jq-linux-arm64 ;;
    Linux:armv7l|Linux:armv6l)  asset=jq-linux-armhf ;;
    Linux:i?86)                 asset=jq-linux-i386 ;;
    *) warn "no ready-made jq for $OS $ARCH"; return 1 ;;
  esac
  base="https://github.com/jqlang/jq/releases/download/jq-$JQ_VERSION"
  note "downloading jq $JQ_VERSION ($asset) from github.com/jqlang/jq"
  mkdir -p "$DIR/bin" || return 1
  if ! fetch "$base/$asset" "$TMP/jq" || ! fetch "$base/sha256sum.txt" "$TMP/jq.sums"; then
    warn "could not download jq"; return 1
  fi
  want=$(awk -v a="$asset" '$2 == a || $2 == "*" a { print $1; exit }' "$TMP/jq.sums")
  if have sha256sum; then got=$(sha256sum "$TMP/jq" | awk '{ print $1 }')
  elif have shasum; then got=$(shasum -a 256 "$TMP/jq" | awk '{ print $1 }')
  else got=; fi
  if [ -z "$want" ] || [ -z "$got" ] || [ "$want" != "$got" ]; then
    warn "the downloaded jq did not match its published checksum; not installed"; return 1
  fi
  chmod 755 "$TMP/jq" || return 1
  if ! jq_works "$TMP/jq"; then warn "the downloaded jq does not run on this system; not installed"; return 1; fi
  mv -f "$TMP/jq" "$DIR/bin/jq" || return 1
  STATIC_JQ=1
  ok "jq $JQ_VERSION in $(tilde "$DIR/bin/jq")"
}

# ------------------------------------------------------------------------------------------------
# dependencies

deps() {
  step "Checking what wikirandom needs ($DISTRO, $ARCH${PM:+, packages: $PM})"
  missing=; missing_labels=
  add_missing() { missing="$missing $2"; missing_labels="$missing_labels${missing_labels:+, }$1"; }

  # bash >= 4: macOS ships 3.2 from 2007; the reader runs on it, more slowly (Esc takes a second)
  if BASH4=$(find_bash4); then ok "bash $("$BASH4" -c 'echo $BASH_VERSION' | cut -d. -f1-2) ($BASH4)"
  elif have bash && [ "$OS" = Darwin ]; then
    if [ "$PM" = brew ]; then add_missing "a current bash" "$(pkg_for bash)"
    else warn "only the bash 3.2 of macOS: wikirandom works, but keys answer more slowly (install Homebrew, then: brew install bash)"; fi
  else add_missing bash "$(pkg_for bash)"
  fi

  if have curl; then ok "curl"; else add_missing curl "$(pkg_for curl)"; fi
  if jq_ok; then ok "$("$JQ" --version)"
  else add_missing jq "$(pkg_for jq)"; fi
  if perl_ok; then ok "perl $(perl -e 'printf "%vd", $^V')"; else add_missing perl "$(pkg_for perl)"; fi
  if have awk; then ok "awk"; else note "awk is missing: install gawk or mawk"; fi
  if have pgrep; then ok "pgrep"; else add_missing pgrep "$(pkg_for pgrep)"; fi
  if have tput; then ok "tput"; else add_missing tput "$(pkg_for tput)"; fi

  if [ -n "$missing" ]; then
    # shellcheck disable=SC2086
    set -- $missing
    if [ "$NO_DEPS" != 1 ] && [ -z "$TTY" ] && [ "$ASSUME_YES" != 1 ]; then
      NO_DEPS=1
      note "(no terminal to ask on: nothing will be installed; run with --yes to install what is missing)"
    fi
    if [ "$NO_DEPS" = 1 ]; then
      warn "missing: $missing_labels${PM:+  (install: $(pm_command "$@"))}"
    elif [ -z "$PM" ]; then
      warn "missing: $missing_labels, and no package manager was found to install it"
      [ "$OS" = Darwin ] && note "(Homebrew, https://brew.sh, installs everything: then run this installer again)"
    elif [ $# -gt 0 ] && ask "Install $missing_labels?" y; then
      install_pkgs "$missing_labels" "$@" || :
    else
      warn "not installed: $missing_labels"
    fi
  fi
  # jq is the one required tool that can come without a package manager
  if ! jq_ok && [ "$NO_DEPS" != 1 ]; then
    if ask "Download a ready-made jq $JQ_VERSION into $(tilde "$DIR/bin")?" y; then install_static_jq || :; fi
  fi
  # what is still missing, after all that
  BASH4=$(find_bash4) || BASH4=
  FAILED=
  have curl || FAILED="$FAILED curl"
  jq_ok || FAILED="$FAILED jq"
  perl_ok || FAILED="$FAILED perl"
  have bash || FAILED="$FAILED bash"

  [ "$MINIMAL" = 1 ] && return 0

  # pictures: iTerm2 and WezTerm draw them themselves; kitty and Ghostty get real pictures through
  # chafa, every other terminal pictures drawn with characters by chafa
  if have chafa; then ok "chafa (pictures)"
  else
    case "${TERM_PROGRAM:-}:${LC_TERMINAL:-}" in
      iTerm.app:*|*:iTerm2|WezTerm:*) def=n ;;
      *) def=y ;;
    esac
    if [ "$NO_DEPS" = 1 ] || [ -z "$PM" ]; then note "optional: chafa, for pictures in terminals other than iTerm2 and WezTerm (kitty and Ghostty get real ones through it)"
    elif [ "$UPDATE" = 1 ]; then :
    elif ask "Install chafa, to see pictures in this terminal?" "$def"; then
      install_pkgs chafa "$(pkg_for chafa)" || true
    fi
  fi

  # reading aloud: macOS speaks with its own voices; Linux needs espeak-ng (and a WAV player for
  # the natural voices, which are installed by wikirandom itself)
  if [ "$OS" != Darwin ]; then
    if have espeak-ng; then ok "espeak-ng (reading aloud)"
    elif [ "$NO_DEPS" = 1 ] || [ -z "$PM" ]; then note "optional: espeak-ng, a basic voice for reading aloud (r)"
    elif [ "$UPDATE" != 1 ] && { [ "$WITH_VOICE" = 1 ] || ask "Install espeak-ng, a basic voice for reading aloud?" n; }; then
      pk=$(pkg_for espeak-ng)
      if ! have paplay && ! have pw-play && ! have aplay && ! have ffplay; then
        if [ -n "${PULSE_SERVER:-}" ] || [ -S "${XDG_RUNTIME_DIR:-/nonexistent}/pulse/native" ]; then pk="$pk $(pkg_for pulse)"
        else pk="$pk $(pkg_for alsa)"; fi
      fi
      # shellcheck disable=SC2086
      install_pkgs "a voice" $pk || true
    fi
  fi
}

# ------------------------------------------------------------------------------------------------
# the program

# where the program comes from: this clone (local) or GitHub (remote)
find_source() {
  SRC=
  [ "$FORCE_REMOTE" = 1 ] && return 0
  case "$0" in
    */*) here=$(cd "$(dirname "$0")" 2>/dev/null && pwd -P) || here= ;;
    *)   [ -f "$0" ] && here=$(pwd -P) || here= ;;
  esac
  [ -n "$here" ] && [ -f "$here/bin/$NAME" ] && [ -f "$here/install.sh" ] || return 0
  # an installed copy of this script sits next to the installed program: update from GitHub then
  if [ -d "$DIR" ]; then
    inst=$(cd "$DIR" 2>/dev/null && pwd -P) || inst=
    [ "$here" = "$inst" ] && return 0
  fi
  SRC=$here
}

valid_program() {   # <file>: does it look like the reader, complete?
  [ -s "$1" ] || return 1
  head -n 1 "$1" | grep -q '^#!/usr/bin/env bash' || return 1
  grep -q '^version="' "$1" || return 1
  tail -n 1 "$1" | grep -q '^main "\$@"' || return 1
  if [ -n "$BASH4" ]; then "$BASH4" -n "$1" 2>/dev/null || return 1; fi
  return 0
}

install_program() {
  step "Installing wikirandom"
  mkdir -p "$DIR/bin" || die "cannot create $DIR/bin"
  if [ -n "$SRC" ]; then
    cp "$SRC/bin/$NAME" "$TMP/$NAME" || die "cannot read $SRC/bin/$NAME"
    cp "$SRC/install.sh" "$TMP/install.sh" 2>/dev/null || :
    origin="local copy $SRC"
  else
    raw="https://raw.githubusercontent.com/$REPO/$REF"
    note "downloading from github.com/$REPO ($REF)"
    fetch "$raw/bin/$NAME" "$TMP/$NAME" || die "could not download $raw/bin/$NAME"
    fetch "$raw/install.sh" "$TMP/install.sh" || warn "could not download the installer itself (only needed to uninstall)"
    origin="github.com/$REPO@$REF"
  fi
  valid_program "$TMP/$NAME" || die "the downloaded program is incomplete or damaged; nothing was changed"
  VERSION=$(sed -n 's/^version="\([^"]*\)".*/\1/p' "$TMP/$NAME" | head -n 1)
  old=
  [ -f "$DIR/bin/$NAME" ] && old=$(sed -n 's/^version="\([^"]*\)".*/\1/p' "$DIR/bin/$NAME" | head -n 1)

  # a new file moved into place: a reader running right now keeps reading the old one
  if ! { chmod 755 "$TMP/$NAME" && mv -f "$TMP/$NAME" "$DIR/bin/$NAME"; }; then die "cannot write $DIR/bin/$NAME"; fi
  if [ -s "$TMP/install.sh" ]; then
    if ! { chmod 755 "$TMP/install.sh" && mv -f "$TMP/install.sh" "$DIR/install.sh"; }; then warn "cannot write $DIR/install.sh"; fi
  fi
  {
    printf 'repo=%s\nref=%s\nversion=%s\nsource=%s\npath=%s\n' "$REPO" "$REF" "$VERSION" "$origin" \
      "$([ "$NO_MODIFY_PATH" = 1 ] && echo unchanged || echo added)"
    [ "${STATIC_JQ:-0}" = 1 ] || [ -f "$DIR/bin/jq" ] && printf 'static_jq=1\n'
  } > "$DIR/.install-receipt"
  if [ -n "$old" ] && [ "$old" != "$VERSION" ]; then ok "updated $old -> $VERSION: $(tilde "$DIR/bin/$NAME")"
  elif [ -n "$old" ]; then ok "reinstalled $VERSION: $(tilde "$DIR/bin/$NAME")"
  else ok "installed $VERSION: $(tilde "$DIR/bin/$NAME")"; fi
}

# ------------------------------------------------------------------------------------------------
# PATH

BEGIN_MARK='# >>> wikirandom >>>'
END_MARK='# <<< wikirandom <<<'

# the startup files of the user's shell that get the PATH line
rc_files() {
  case "${SHELL##*/}" in
    zsh)  printf '%s\n' "${ZDOTDIR:-$HOME}/.zshrc" ;;
    bash)
      printf '%s\n' "$HOME/.bashrc"
      # login shells (macOS Terminal opens those) read the first of these and maybe not .bashrc
      for f in "$HOME/.bash_profile" "$HOME/.bash_login" "$HOME/.profile"; do
        if [ -f "$f" ]; then printf '%s\n' "$f"; return 0; fi
      done
      if [ "$OS" = Darwin ]; then printf '%s\n' "$HOME/.bash_profile"; else printf '%s\n' "$HOME/.profile"; fi ;;
    fish) printf '%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/$NAME.fish" ;;
    *)    printf '%s\n' "$HOME/.profile" ;;
  esac
}
all_rc_files() {   # every file an installation may have touched (for --uninstall)
  printf '%s\n' "${ZDOTDIR:-$HOME}/.zshrc" "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.bash_profile" \
    "$HOME/.bash_login" "$HOME/.profile" "${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/$NAME.fish"
}

# strip_block <file>: remove our block (and the blank line before it), keeping the file itself
# (a symlink to a dotfiles repository stays a symlink, its permissions stay)
strip_block() {
  [ -f "$1" ] && grep -qF "$BEGIN_MARK" "$1" 2>/dev/null || return 0
  awk -v b="$BEGIN_MARK" -v e="$END_MARK" '
    $0 == b { skip = 1; pend = 0; next }
    skip    { if ($0 == e) skip = 0; next }
    { if (pend) print ""; pend = 0; if ($0 == "") { pend = 1; next } print }
    END { if (pend) print "" }' "$1" > "$TMP/rc" && cat "$TMP/rc" > "$1"
}

setup_path() {
  BIN=$DIR/bin
  step "PATH"
  if [ "$NO_MODIFY_PATH" = 1 ]; then
    note "left alone (--no-modify-path). Add $(tilde "$BIN") to PATH yourself to run \"$NAME\"."
    return 0
  fi
  rel=$(home_rel "$BIN")
  changed=
  case ":$PATH:" in
    *":$BIN:"*)
      ours=0
      for f in $(rc_files); do [ -f "$f" ] && grep -qF "$rel" "$f" && ours=1; done
      if [ "$ours" = 0 ]; then ok "$(tilde "$BIN") is already in PATH"; PATH_LIVE=1; return 0; fi ;;
  esac
  for f in $(rc_files); do
    case "$f" in
      *.fish)
        if [ -f "$f" ] && grep -qF "$rel" "$f"; then continue; fi
        mkdir -p "$(dirname "$f")" || continue
        {
          printf '# added by the wikirandom installer; "%s --uninstall" removes it\n' "$(tilde "$DIR/install.sh")"
          printf 'if not contains -- "%s" $PATH\n    set -gx PATH "%s" $PATH\nend\n' "$rel" "$rel"
        } > "$f" || continue ;;
      *)
        if [ -f "$f" ] && grep -qF "$BEGIN_MARK" "$f" && grep -qF "$rel:" "$f"; then continue; fi
        strip_block "$f"
        if [ -s "$f" ] && [ -n "$(tail -c 1 "$f")" ]; then printf '\n' >> "$f"; fi
        # shellcheck disable=SC2094   # appending: the size test sees the file as it was
        {
          [ -s "$f" ] && printf '\n'
          printf '%s\n' "$BEGIN_MARK"
          printf '# added by the wikirandom installer; "%s --uninstall" removes it\n' "$(tilde "$DIR/install.sh")"
          # shellcheck disable=SC2016
          printf 'case ":${PATH}:" in *":%s:"*) ;; *) export PATH="%s:$PATH" ;; esac\n' "$rel" "$rel"
          printf '%s\n' "$END_MARK"
        } >> "$f" || { warn "could not write $(tilde "$f")"; continue; } ;;
    esac
    changed="$changed $(tilde "$f")"
  done
  if [ -n "$changed" ]; then ok "$(tilde "$BIN") added to PATH in:$changed"
  else ok "$(tilde "$BIN") already set up in your shell's startup file"; fi
  case ":$PATH:" in
    *":$BIN:"*) PATH_LIVE=1 ;;
    *) PATH_LIVE=0 ;;
  esac
}

# another wikirandom earlier in PATH would hide this one
check_shadow() {
  found=$(command -v "$NAME" 2>/dev/null) || return 0
  case "$found" in /*) ;; *) return 0 ;; esac
  a=$(cd "$(dirname "$found")" 2>/dev/null && pwd -P)/$NAME
  b=$(cd "$DIR/bin" 2>/dev/null && pwd -P)/$NAME
  [ "$a" = "$b" ] && return 0
  warn "another $NAME comes first in your PATH: $found"
  note "remove it, or put $(tilde "$DIR/bin") before it, to run this one"
}

# ------------------------------------------------------------------------------------------------
# uninstall

uninstall() {
  step "Removing wikirandom"
  if [ -f "$DIR/bin/$NAME" ] || [ -f "$DIR/.install-receipt" ]; then
    static_jq=0
    grep -q '^static_jq=1' "$DIR/.install-receipt" 2>/dev/null && static_jq=1
    rm -f "$DIR/bin/$NAME" "$DIR/.install-receipt" "$DIR/install.sh"
    [ "$static_jq" = 1 ] && rm -f "$DIR/bin/jq"
    rmdir "$DIR/bin" 2>/dev/null; rmdir "$DIR" 2>/dev/null
    if [ -d "$DIR" ]; then warn "$(tilde "$DIR") is not empty: left in place"; else ok "removed $(tilde "$DIR")"; fi
  else
    note "no installation in $(tilde "$DIR")"
  fi
  for f in $(all_rc_files | awk '!seen[$0]++'); do
    case "$f" in
      *.fish) [ -f "$f" ] && rm -f "$f" && ok "removed $(tilde "$f")" ;;
      *) if [ -f "$f" ] && grep -qF "$BEGIN_MARK" "$f"; then strip_block "$f" && ok "PATH line removed from $(tilde "$f")"; fi ;;
    esac
  done
  conf=${XDG_CONFIG_HOME:-$HOME/.config}/$NAME
  data=${XDG_DATA_HOME:-$HOME/.local/share}/$NAME
  cache=${XDG_CACHE_HOME:-$HOME/.cache}/$NAME
  if [ "$PURGE" = 1 ]; then
    if [ -d "$conf" ] || [ -d "$data" ] || [ -d "$cache" ]; then
      if [ -z "$TTY" ] || ask "Delete your settings, history, bookmarks and downloaded voices too?" y; then
        rm -rf "$conf" "$data" "$cache" && ok "removed $(tilde "$conf"), $(tilde "$data"), $(tilde "$cache")"
      fi
    fi
  else
    for d in "$conf" "$data" "$cache"; do
      [ -d "$d" ] && note "kept $(tilde "$d")"
    done
    [ -d "$conf" ] || [ -d "$data" ] || [ -d "$cache" ] && note "(--uninstall --purge removes them too)"
  fi
  note "Packages installed for wikirandom (jq, chafa...) stay: other programs may use them."
}

# ------------------------------------------------------------------------------------------------

main() {
  setup_output
  ASSUME_YES=0; NO_DEPS=0; MINIMAL=0; WITH_VOICE=0; VOICE=; NO_MODIFY_PATH=0; UPDATE=0
  UNINSTALL=0; PURGE=0; FORCE_REMOTE=0; FAILED=; STATIC_JQ=0; BASH4=; PATH_LIVE=0; JQ=
  while [ $# -gt 0 ]; do
    case "$1" in
      -y|--yes)           ASSUME_YES=1 ;;
      --no-deps)          NO_DEPS=1 ;;
      --minimal)          MINIMAL=1 ;;
      --with-voice)       WITH_VOICE=1 ;;
      --voice=*)          VOICE=${1#--voice=} ;;
      --voice)            VOICE=${2:-}; shift ;;
      --no-modify-path)   NO_MODIFY_PATH=1 ;;
      --dir=*)            DIR=${1#--dir=} ;;
      --dir)              DIR=${2:-}; shift ;;
      --ref=*)            REF=${1#--ref=}; REF_SET=1; FORCE_REMOTE=1 ;;
      --ref)              REF=${2:-}; REF_SET=1; FORCE_REMOTE=1; shift ;;
      --update)           UPDATE=1 ;;
      --uninstall)        UNINSTALL=1 ;;
      --purge)            PURGE=1 ;;
      -h|--help)          usage "$0"; exit 0 ;;
      *)                  die "unknown option: $1 (try --help)" ;;
    esac
    shift
  done
  case "$VOICE" in ''|piper|kokoro) ;; *) die "--voice must be piper or kokoro" ;; esac
  [ -n "${HOME:-}" ] || die "HOME is not set"
  case "$DIR" in
    ''|/|"$HOME"|"$HOME/") die "refusing to install into \"$DIR\": choose a folder of its own" ;;
    /*) ;;
    "~"/*) DIR=$HOME/${DIR#"~"/} ;;
    *) DIR=$(pwd)/$DIR ;;
  esac
  DIR=${DIR%/}

  # an update keeps the choices of the installation it updates
  if [ "$UPDATE" = 1 ] && [ -f "$DIR/.install-receipt" ]; then
    r=$(sed -n 's/^repo=//p' "$DIR/.install-receipt" | head -n 1); [ -z "$REPO_SET" ] && [ -n "$r" ] && REPO=$r
    r=$(sed -n 's/^ref=//p' "$DIR/.install-receipt" | head -n 1); [ -z "$REF_SET" ] && [ -n "$r" ] && REF=$r
    grep -q '^path=unchanged' "$DIR/.install-receipt" && NO_MODIFY_PATH=1
  fi

  TTY=
  if (: </dev/tty) 2>/dev/null; then TTY=/dev/tty; fi
  TMP=$(mktemp -d "${TMPDIR:-/tmp}/wikirandom-install.XXXXXX") || die "cannot create a temporary folder"
  trap 'rm -rf "$TMP"' EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM HUP

  detect_platform
  if [ "$UNINSTALL" = 1 ]; then uninstall; exit 0; fi
  case "$OS" in
    Darwin|Linux) ;;
    *) warn "$OS is not tested: macOS and Linux are. Trying anyway." ;;
  esac
  detect_pm

  printf '%swikirandom installer%s %s(%s)%s\n' "$B" "$R" "$D" "github.com/$REPO" "$R"
  find_source
  deps
  install_program
  setup_path
  check_shadow

  if [ -n "$VOICE" ]; then
    step "Setting up the $VOICE voice"
    # on the terminal: the reader asks before it installs the system packages a voice needs
    if [ "$ASSUME_YES" = 1 ]; then WIKI_INSTALL_ASKED=1; export WIKI_INSTALL_ASKED; fi   # --yes: already agreed
    if [ -n "$TTY" ]; then "$DIR/bin/$NAME" --setup-voice "$VOICE" < "$TTY"; else "$DIR/bin/$NAME" --setup-voice "$VOICE" </dev/null; fi ||
      warn "the $VOICE voice could not be set up; the reader works without it (try later: $NAME --setup-voice $VOICE)"
  fi

  step "Done"
  if [ -n "$FAILED" ]; then
    warn "still missing:$FAILED. wikirandom will try to install it on its first start, or tell you what to do."
  fi
  if [ "$NO_MODIFY_PATH" = 1 ] && [ "$PATH_LIVE" = 0 ]; then
    note "Run it with: $(tilde "$DIR/bin/$NAME")"
  elif [ "$PATH_LIVE" = 1 ]; then
    note "Run: ${B}$NAME${R}          ($NAME --help lists the options, ? the keys)"
    note "(if your shell still says \"command not found\", run: hash -r)"
  else
    note "Open a new terminal (or run:  export PATH=\"$(home_rel "$DIR/bin"):\$PATH\")"
    note "then run: ${B}$NAME${R}     ($NAME --help lists the options, ? the keys)"
  fi
  cmd=$NAME
  [ "$NO_MODIFY_PATH" = 1 ] && [ "$PATH_LIVE" = 0 ] && cmd=$(tilde "$DIR/bin/$NAME")
  note "Update: $cmd --update      Uninstall: $cmd --uninstall"
}

main "$@"
