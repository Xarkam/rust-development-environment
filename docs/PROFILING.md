# Performance profiling

## Flamegraph

Flamegraph is installed through Cargo and does not require a project dependency. Its platform backend may require separate installation and authorization.

- Linux: perf. Verify `perf --version` and confirm sampling works.
- Windows: check the installed Flamegraph version's Windows backend prerequisites and event access requirements. Do not run VS Code as administrator.
- macOS: xctrace / Instruments, according to the installed version's requirements. Xcode and access permissions may be necessary.

On Linux, the VS Code task requests 99 Hz sampling and enables release debug symbols through `CARGO_PROFILE_RELEASE_DEBUG=2`. It writes flamegraph.svg in the workspace. Profiling data may contain internal paths, symbols and other information; do not publish it automatically.

## Linux permissions

The Kubuntu reference validation demonstrated user-space DWARF sampling without sudo using restricted group access to perf with CAP_PERFMON. The global perf_event_paranoid setting remained at 4 and kernel pointer restrictions were unchanged.

This is not a universal permission configuration. The installers do not create groups, change ownership, assign Linux capabilities, modify sysctl settings or run Cargo or VS Code with sudo. File capabilities grant extended profiling access to authorized users and may be lost during perf updates. Obtain explicit administrative approval and follow kernel security documentation before making any such changes.

Read-only checks:

```bash
perf --version
cat /proc/sys/kernel/perf_event_paranoid
getcap "$(command -v perf)"
id -nG
ls -l "$(command -v perf)"
```

Kernel symbol warnings did not prevent user-space profiling during reference validation. Do not weaken kernel security settings merely to suppress these warnings.

## References

- https://github.com/flamegraph-rs/flamegraph
- https://www.kernel.org/doc/html/latest/admin-guide/perf-security.html
