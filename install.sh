#!/bin/sh
# haiku-commit installer. Usage:
#   curl -fsSL https://raw.githubusercontent.com/binaryofbaaj/haiku-commit/main/install.sh | sh
# Options (environment): PREFIX=~/.local (install location), HAIKU_COMMIT_FROM_SOURCE=1 (build instead of download).
set -eu

REPO="${HAIKU_COMMIT_REPO:-binaryofbaaj/haiku-commit}"
PREFIX="${PREFIX:-$HOME/.local}"

say() { printf '\033[38;5;230mhaiku-commit\033[0m %s\n' "$1"; }
fail() { printf '\033[1;31mhaiku-commit\033[0m %s\n' "$1" >&2; exit 1; }

[ "$(uname -s)" = "Darwin" ] || fail "This installer is for macOS. On Windows, see install.ps1 in the README."
major=$(sw_vers -productVersion | cut -d. -f1)
[ "$major" -ge 13 ] || fail "haiku-commit needs macOS 13 Ventura or later (this Mac runs $(sw_vers -productVersion))."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

if [ "${HAIKU_COMMIT_FROM_SOURCE:-0}" != "1" ] &&
   curl -fsSL "https://github.com/$REPO/releases/latest/download/haiku-commit-macos.tar.gz" -o "$tmp/haiku-commit.tar.gz" 2>/dev/null; then
    tar -xzf "$tmp/haiku-commit.tar.gz" -C "$tmp"
    say "Downloaded the latest release."
else
    if ! xcrun --find swiftc >/dev/null 2>&1; then
        xcode-select --install 2>/dev/null || true
        fail "Building needs Apple's Command Line Tools. Finish their install, then run this again."
    fi
    say "Building from source..."
    curl -fsSL "https://github.com/$REPO/archive/refs/heads/main.tar.gz" | tar -xz -C "$tmp"
    src=$(find "$tmp" -maxdepth 1 -type d -name 'haiku-commit*' | head -n 1)
    (cd "$src" && make -s .build/haiku-commit) || fail "Build failed."
    mkdir -p "$tmp/haiku-commit/bin" && cp "$src/.build/haiku-commit" "$tmp/haiku-commit/bin/"
fi

[ -x "$tmp/haiku-commit/bin/haiku-commit" ] || fail "The download didn't contain haiku-commit."
mkdir -p "$PREFIX/bin"
cp "$tmp/haiku-commit/bin/haiku-commit" "$PREFIX/bin/haiku-commit"
xattr -d com.apple.quarantine "$PREFIX/bin/haiku-commit" 2>/dev/null || true
"$PREFIX/bin/haiku-commit" --help >/dev/null || fail "Installed, but haiku-commit didn't start. Try HAIKU_COMMIT_FROM_SOURCE=1."

case ":$PATH:" in
    *":$PREFIX/bin:"*) ;;
    *)
        rc="$HOME/.zshrc"
        [ "${SHELL##*/}" = "bash" ] && rc="$HOME/.bash_profile"
        line="export PATH=\"$PREFIX/bin:\$PATH\""
        if ! grep -qsF "$line" "$rc"; then
            printf '\n# Added by the haiku-commit installer\n%s\n' "$line" >> "$rc"
            say "Added $PREFIX/bin to your PATH in $rc. Open a new terminal tab to use it."
        fi
        ;;
esac

say "Installed. Run:  haiku-commit"
say "Try it inside any git repository:  haiku-commit"
say "Uninstall:  rm \"$PREFIX/bin/haiku-commit\""
