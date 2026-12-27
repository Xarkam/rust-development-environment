# Rust Development Environment

![Version](https://img.shields.io/badge/version-1.0.0-blue)

A portable Rust development environment for Visual Studio Code on Linux, macOS and Windows. It combines advanced debugging, testing, coverage, dependency auditing, LLVM inspection and performance profiling without requiring commercial extensions.

## Features

- Dedicated Rust profile with 16 extensions and six Cargo tools at reference versions.
- Shared VS Code settings, 22 development tasks and seven CodeLLDB configurations.
- Native VS Code Git integration.
- Rustfmt, Clippy, Nextest, documentation tests and LCOV, JSON and HTML coverage reports.
- Cargo Audit, Cargo Deny, Cargo Expand, LLVM tools and Flamegraph.
- User-level installers with dry-run planning and protection against overwriting existing project configurations.

## Quick start

1. Prepare the system prerequisites in the [installation guide](docs/INSTALLATION.md).
2. Import `profiles/Rust.code-profile` using VS Code's profile management interface.
3. Run the appropriate installer from the repository root, starting with plan mode.

### Linux

```bash
bash scripts/install-linux.sh --plan
bash scripts/install-linux.sh
```

### macOS

```bash
bash scripts/install-macos.sh --plan
bash scripts/install-macos.sh
```

### Windows (PowerShell 7)

```powershell
pwsh -NoProfile -File .\scripts\install-windows.ps1 -Plan
pwsh -NoProfile -File .\scripts\install-windows.ps1
```

The installers use the reference versions listed in `extensions.txt` and `cargo-tools.txt`. If an installed version differs, use `--sync-versions` or `-SyncVersions` only when replacement is intended. Profile import may install newer extension versions. The Rust stable channel is not pinned to a specific compiler release.

## Apply the configuration to a project

```bash
bash scripts/install-linux.sh --project /path/to/project
```

```powershell
pwsh -NoProfile -File .\scripts\install-windows.ps1 -Project "C:\Projects\MyProject"
```

On macOS, use `install-macos.sh` with the same options as Linux. Missing configuration files are copied; conflicting files are not overwritten. Alternatively, review and copy the files from `templates/.vscode/` manually.

## Repository structure

| Path | Purpose |
| --- | --- |
| `profiles/` | Portable VS Code profile |
| `templates/.vscode/` | Settings, tasks and debug configurations |
| `extensions.txt` | Extension version inventory |
| `cargo-tools.txt` | Cargo tool version inventory |
| `rust-toolchain.toml` | Stable channel and Rust components |
| `scripts/` | Platform installers |
| `.github/workflows/ci.yml` | Cross-platform validation workflow |
| `SHA256SUMS` | Reference file checksums |

## Platform validation

The reference configuration has been exercised on Kubuntu, including integration-test debugging and Flamegraph. The CI workflow checks reference checksums, native script syntax, plan mode and conflict protection on all three platforms. An optional manual workflow run installs real Cargo tools and checks repeat execution and template copies. VS Code extension installation, graphical debugging and profiling require separate native acceptance checks. Hosted CI results and native Windows and macOS acceptance are not yet established.

## Documentation

- [Installation and options](docs/INSTALLATION.md)
- [VS Code configuration and usage](docs/CONFIGURATION.md)
- [Performance profiling and security](docs/PROFILING.md)
- [Validation procedures](docs/VALIDATION.md)
- [Changelog](CHANGELOG.md)
- [Contribution guidelines](AGENTS.md)

## License

This project is licensed under the [MIT License](LICENSE). Third-party tools retain their respective licenses. Their binaries and VSIX packages are not redistributed.
