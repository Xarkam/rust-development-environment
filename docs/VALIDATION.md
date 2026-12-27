# Validation — v1.0.0

## Validation status

The reference VS Code configuration, integration-test debugging and Flamegraph have been exercised on Kubuntu. Native Windows and macOS acceptance remains pending. The revised hosted CI workflow has not yet been executed. During archive consolidation, Linux Bash syntax, plan mode, all three conflict cases, symbolic-link refusal and exact template checks passed. A local repeat-run simulation using stand-ins for the installed tools also passed; this did not install real tools or extensions.

## Continuous integration

Every push and pull request checks reference SHA-256 hashes, installer syntax, read-only plan mode and refusal of conflicts in each of the three configuration files, as well as acceptance of identical files. Linux and macOS use Bash; Windows uses PowerShell. No additional test language or framework is required. Checksums protect the validated configuration bytes; they are not an independent JSON schema validator.

To exercise real Cargo tool installation, open GitHub Actions, select **Environment validation**, choose **Run workflow**, and enable `full_install`. Each platform installs the pinned tools, runs the installer again, compares Cargo inventories and verifies template copies. This can take considerable time and requires network access. Inventory equality alone does not prove that no redundant compilation occurred. VS Code extensions are skipped in this headless check; graphical and profiling acceptance remains separate.

## Local checks

On Linux:

```bash
sha256sum -c SHA256SUMS
bash -n scripts/install-unix.sh
bash -n scripts/install-linux.sh
bash scripts/install-linux.sh --plan
```

On macOS:

```bash
shasum -a 256 -c SHA256SUMS
bash -n scripts/install-unix.sh
bash -n scripts/install-macos.sh
bash scripts/install-macos.sh --plan
```

On Windows:

```powershell
pwsh -NoProfile -File ./scripts/install-windows.ps1 -Plan
```

For the complete native checks, see `.github/workflows/ci.yml`.

## New machine acceptance checklist

1. Verify prerequisites and run plan mode.
2. Run the installer twice and verify inventory versions.
3. Import the profile and confirm extensions belong to the Rust profile.
4. Apply templates to a test Cargo project with Cargo.lock.
5. Test Debug and Release builds, Check, Format Check and Clippy.
6. Test Nextest, documentation tests, LCOV/JSON/HTML coverage, Audit and Deny.
7. Test documentation generation, macro expansion and the four LLVM tools.
8. Test Flamegraph if its backend is available.
9. Exercise all seven CodeLLDB configurations where applicable; verify breakpoints, variables and stepping.
10. On Windows, run rust-analyzer and Cargo builds concurrently in a project with DLLs or procedural macros; check for LNK1104 and duplicate --target-dir arguments. On macOS, verify native architecture.

Use a dedicated machine or virtual machine where appropriate. A successful exit code alone is insufficient: inspect output artifacts and confirm expected behavior.
