# Reference configuration

The three VS Code templates are maintained byte-for-byte as reference files, including their original localized task descriptions. The settings.json template uses JSONC with a trailing comma supported by VS Code. Do not rewrite it as strict JSON or reformat the reference files. Verify their integrity using SHA256SUMS.

## Rust-analyzer: build artifact isolation

The shared Windows, Linux and macOS configuration isolates rust-analyzer build artifacts to mitigate DLL locking on Windows:

```jsonc
"rust-analyzer.check.extraArgs": [
    "--target-dir",
    ".rust-analyzer-cache"
],
"rust-analyzer.cargo.buildScripts.overrideCommand": [
    "cargo",
    "check",
    "--quiet",
    "--workspace",
    "--message-format=json",
    "--all-targets",
    "--keep-going",
    "--target-dir",
    ".rust-analyzer-cache"
],
```

Do not add `rust-analyzer.cargo.targetDir` without reevaluating this workaround: doing so may introduce duplicate `--target-dir` arguments. Exclude `target/` and `.rust-analyzer-cache/` in project Git ignore rules.

## VS Code tasks

Open the Command Palette (Ctrl+Shift+P on Windows/Linux), then select Tasks: Run Task. Ctrl+Shift+B runs the Debug build. Nextest is the default test task.

| Group | Tasks |
| --- | --- |
| Build | Debug, Release, Check, Clean |
| Quality | Format, Format Check, Clippy |
| Tests | Nextest, Doc Tests |
| Coverage | LCOV, JSON, HTML |
| Security | Audit, Deny |
| Documentation | Generate, Open |
| Inspection | Expand |
| LLVM | Size, Symbols, Disassembly, Binary Information |
| Profiling | Flamegraph |

The 22 tasks use the installed Rust and Cargo tools. LLVM tasks resolve executable paths from the stable sysroot; provide the path to an actual compiled binary. For Coverage Gutters, run the LCOV task, then Coverage Gutters: Watch. Reports are written under `target/`.

Clean removes Cargo artifacts and Format modifies source files. Do not use these as read-only checks. Cargo Deny requires a project-specific license policy; no global allowlist is imposed. Documentation tests run separately through Cargo test rather than Nextest.

## CodeLLDB

Open Run and Debug, select a configuration and start debugging with F5. Seven configurations are available: Binary, Release, Example, Unit Tests (library), Integration Tests, Attach Process and External Binary.

Read each input prompt carefully: target and package names are distinct. For `tests/layout.rs` in a package named `example-core`, select Integration Tests, enter `layout` as the target and `example-core` as the package. Use Example for example targets, not Binary or Release.

The `--test=${input:targetName}` and `--package=${input:packageName}` syntax without a Cargo filter has been validated for integration tests on Kubuntu.

The rust-analyzer Debug action above tests remains available. Other debugging modes, particularly Attach Process, may require platform-specific permissions. Do not weaken security policies to bypass permission errors.
