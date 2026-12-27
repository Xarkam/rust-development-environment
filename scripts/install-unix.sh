#!/usr/bin/env bash
# User-level installation, without sudo or changes to system settings.
# The supplied inventories are the source of truth for versions.
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
plan=0
sync=0
extensions=1
flamegraph=1
project=""
profile="Rust"

die() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --plan) plan=1 ;;
        --sync-versions) sync=1 ;;
        --skip-extensions) extensions=0 ;;
        --skip-flamegraph) flamegraph=0 ;;
        --project)
            [[ $# -ge 2 && -n "$2" ]] || die "--project requires a directory."
            project="$2"
            shift ;;
        --help|-h)
            echo "Usage: install-{linux,macos}.sh [--plan] [--sync-versions] [--skip-extensions] [--skip-flamegraph] [--project DIRECTORY]"
            exit 0 ;;
        *) die "Unknown option: $1" ;;
    esac
    shift
done

# Check project files before installing anything: a conflicting configuration
# must never be overwritten. Identical files are left untouched.
check_project() {
    [[ -z "$project" ]] && return 0
    [[ -d "$project" && -f "$project/Cargo.toml" ]] || die "Invalid Cargo project: $project"
    [[ ! -L "$project/.vscode" ]] || die ".vscode is a symbolic link."
    if [[ -e "$project/.vscode" && ! -d "$project/.vscode" ]]; then
        die ".vscode is not a directory."
    fi
    local f dest
    for f in settings.json tasks.json launch.json; do
        dest="$project/.vscode/$f"
        [[ ! -L "$dest" ]] || die "Symbolic link rejected: $dest"
        if [[ -e "$dest" ]] && ! cmp -s "$root/templates/.vscode/$f" "$dest"; then
            die "Conflicting configuration: $dest. Manual merge required."
        fi
    done
}

check_project

# Plan mode does not invoke installers, external tool CLIs or network access.
if [[ "$plan" == 1 ]]; then
    echo "PLAN: rustup + stable ; rustfmt, clippy, rust-src, rust-docs, llvm-tools-preview"
    echo "Cargo tools:"
    cat "$root/cargo-tools.txt"
    if [[ "$flamegraph" == 0 ]]; then
        echo "Flamegraph skipped as requested."
    fi
    if [[ "$extensions" == 1 ]]; then
        echo "Extensions in the $profile profile:"
        cat "$root/extensions.txt"
    fi
    echo "Synchronize existing versions: $sync"
    echo "Project: ${project:-none}"
    exit 0
fi

# Respect custom installations (CARGO_HOME, RUSTUP_HOME).
cargo_home="${CARGO_HOME:-$HOME/.cargo}"
export PATH="$cargo_home/bin:$PATH"

# Check prerequisite tools without invoking a system package manager.
if [[ "$extensions" == 1 ]]; then
    command -v code >/dev/null || die "Install VS Code and make its code command available (or use --skip-extensions)."
fi
command -v cc >/dev/null || die "Install the native build tools (see documentation)."

# Download the official installer only if Rustup is missing.
# Avoid a curl | sh pipeline: download the temporary file first.
if ! command -v rustup >/dev/null; then
    command -v curl >/dev/null || die "curl is required to install Rustup."
    temp="$(mktemp -d)"
    trap 'rm -rf -- "$temp"' EXIT
    curl --proto '=https' --tlsv1.2 -fsSL https://sh.rustup.rs -o "$temp/rustup-init.sh"
    sh "$temp/rustup-init.sh" -y --profile minimal --default-toolchain stable --no-modify-path
fi

# Do not update an existing stable toolchain or change the default.
if ! rustup toolchain list | grep -Eq '^stable(-|[[:space:]]|$)'; then
    rustup toolchain install stable --profile minimal
fi
installed_components="$(rustup component list --toolchain stable --installed)"
for component in rustfmt clippy rust-src rust-docs llvm-tools-preview; do
    # Rustup can report llvm-tools (canonical name) or llvm-tools-preview.
    base="${component%-preview}"
    if ! printf '%s\n' "$installed_components" | grep -Eq "^${base}(-|$)"; then
        rustup component add --toolchain stable "$component"
    fi
done
rustc +stable --version

# Check exact versions before compiling. Do not force reinstallation
# when the requested version is already present.
cargo_list="$(cargo +stable install --list)"
while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    if [[ "$line" =~ ^([a-zA-Z0-9_-]+)[[:space:]]v([0-9]+\.[0-9]+\.[0-9]+):$ ]]; then
        name="${BASH_REMATCH[1]}"
        version="${BASH_REMATCH[2]}"
        if [[ "$name" == flamegraph && "$flamegraph" == 0 ]]; then
            continue
        fi
        if printf '%s\n' "$cargo_list" | grep -Fxq "$name v$version:"; then
            echo "Already installed: $name $version"
        else
            if printf '%s\n' "$cargo_list" | grep -q "^$name v" && [[ "$sync" == 0 ]]; then
                die "$name has a different version installed; rerun with --sync-versions to replace it."
            fi
            cargo +stable install "$name" --version "$version" --locked
            actual="$(cargo +stable install --list)"
            printf '%s\n' "$actual" | grep -Fxq "$name v$version:" || die "Cargo version not confirmed: $name $version"
        fi
    fi
done < "$root/cargo-tools.txt"

# Install extensions in the Rust profile, never in the default profile.
# Import the exported profile before running this script (see README).
if [[ "$extensions" == 1 ]]; then
    extension_list="$(code --profile "$profile" --list-extensions --show-versions)"
    while IFS= read -r spec || [[ -n "$spec" ]]; do
        spec="${spec%$'\r'}"
        [[ -z "$spec" ]] && continue
        name="${spec%@*}"
        if printf '%s\n' "$extension_list" | grep -Fxiq "$spec"; then
            echo "Already installed: $spec"
        else
            if printf '%s\n' "$extension_list" | grep -Fqi "$name@" && [[ "$sync" == 0 ]]; then
                die "$name has a different version installed; rerun with --sync-versions to replace it."
            fi
            code --profile "$profile" --install-extension "$spec"
            actual="$(code --profile "$profile" --list-extensions --show-versions)"
            printf '%s\n' "$actual" | grep -Fxiq "$spec" || die "Extension version not confirmed: $spec"
        fi
    done < "$root/extensions.txt"
fi

# Copy missing files only. A second check reduces the chance of concurrent
# changes; cp -n prevents overwriting an existing file.
check_project
if [[ -n "$project" ]]; then
    mkdir -p "$project/.vscode"
    for f in settings.json tasks.json launch.json; do
        if [[ ! -e "$project/.vscode/$f" ]]; then
            cp -n "$root/templates/.vscode/$f" "$project/.vscode/$f"
        fi
        cmp -s "$root/templates/.vscode/$f" "$project/.vscode/$f" || die "Copy mismatch: $f"
    done
fi
echo "Installation complete. Check PATH in a new session and see docs/VALIDATION.md."
