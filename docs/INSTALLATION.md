# Installation and portability

## Prerequisites

All installers run with user privileges. They do not invoke APT, Homebrew, Winget or sudo, and do not install VS Code itself.

- VS Code (reference version: 1.151.1), with the `code` command available in the terminal.
- Internet access to Rustup distribution servers, the Cargo registry and the VS Code Marketplace.
- A Rust-compatible native compiler and linker; Git is recommended.
- Native dependencies may vary by tool version or crate.

### Linux

Prepare the compiler, pkg-config and required libraries for your distribution. On Kubuntu, build-essential, pkg-config and libssl-dev may be useful when compiling tools from source. System package installation is the administrator's responsibility. Prepare perf separately for profiling (see [Profiling](PROFILING.md)).

### macOS

Install Xcode Command Line Tools (`xcode-select --install`) if needed, accept the applicable Apple terms and verify that `cc` works. Install the `code` shell command from the VS Code Command Palette if it is missing. Native profiling requires appropriate Apple tools and permissions.

### Windows

Install PowerShell 7 and Visual Studio Build Tools with Desktop development with C++, MSVC and the Windows SDK. The installer supports native x64 and ARM64 MSVC Rustup bootstrapping. Other Windows architectures require explicit adaptation. System tools and firmware are not modified. If execution policy blocks scripts, use an authorization method consistent with your local security policy rather than automatically bypassing it.

## Installer behavior

- Rustup is installed from its official distribution endpoint only when absent.
- Stable is installed only when absent; an existing stable toolchain is not automatically updated.
- Components: rustfmt, clippy, rust-src, rust-docs and llvm-tools-preview.
- Cargo tools are compiled from source using the exact inventory versions and `--locked`. Build time and native prerequisites vary.
- Extensions use exact inventory identifiers and versions in the Rust profile, not the default profile.
- On failure, the installer stops and retains completed installations. Resolve the issue and rerun. Installation is not transactional and does not roll back completed steps.

Installers do not merge existing configuration files or change an existing default Rustup toolchain. When Rustup is absent, stable is installed as the default. Verify that unqualified `cargo` commands use the intended toolchain in your projects: the reference rust-analyzer build command intentionally uses `cargo` without a toolchain prefix. If necessary, select stable manually or add rust-toolchain.toml to a project with its maintainers' approval.

If Cargo is missing from the current PATH, the installer adds its bin directory only to its own process and children. A new terminal may require manual user PATH configuration. Verify `cargo +stable --version` and restart VS Code. Existing CARGO_HOME and RUSTUP_HOME settings are respected.

## Options

| Linux/macOS | Windows | Effect |
| --- | --- | --- |
| `--plan` | `-Plan` | Display the plan without installing or copying |
| `--sync-versions` | `-SyncVersions` | Permit replacement of differing versions |
| `--skip-extensions` | `-SkipExtensions` | Skip extensions |
| `--skip-flamegraph` | `-SkipFlamegraph` | Skip Flamegraph when its backend is unavailable |
| `--project DIRECTORY` | `-Project DIRECTORY` | Copy missing project configuration files |

No implicit downgrades are performed. Differing versions require an explicit decision. VS Code automatic updates are not globally disabled. A particular extension version may become unavailable or incompatible with a different VS Code version; the installer fails rather than silently selecting another version.

## VS Code profile

Import the profile manually through VS Code profile management. Import may install current extension versions. Rerun the installer with the synchronization option if exact inventory versions are required. The profile includes an icon theme and extensions. GitHub Copilot is disabled in the profile and is not one of the 16 extensions to install.

The complete development settings are provided in the settings.json template. They are not automatically injected into user settings or unrelated projects.

## Official references

- https://rust-lang.github.io/rustup/installation/index.html
- https://doc.rust-lang.org/cargo/commands/cargo-install.html
- https://code.visualstudio.com/docs/configure/command-line
- https://code.visualstudio.com/docs/configure/profiles
