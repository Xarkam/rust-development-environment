# Contribution guidelines

- Preserve validated reference configurations, especially the rust-analyzer build artifact isolation workaround. Do not make undocumented changes.
- Maintain a single shared settings.json across platforms. Limit platform-specific adaptations to installers and supported VS Code task and launch mechanisms.
- Prefer native VS Code features, including Git integration. Do not introduce GitLens or additional commercial extensions. Verify maintenance and compatibility before recommending new tools.
- Keep scripts readable and document non-obvious behavior. Use English for new documentation and comments. Keep PowerShell command examples on a single line. Avoid minification and automatic privilege escalation.
- Never commit secrets, private keys, tokens, credentials or personal security settings. Do not automatically modify ACLs, groups, sysctl settings, capabilities, execution policies or Git settings.
- Never overwrite existing user configurations. Require explicit consent for tool version replacement. Document system prerequisites.
- Justify changes to inventories or templates and update checksums, tests and the changelog accordingly.
- Use Bash on Linux and macOS and PowerShell on Windows for CI checks. Do not introduce additional test languages or frameworks. Distinguish plan checks from real installation and native acceptance.
- Keep VERSION, README and CHANGELOG consistent before release.
