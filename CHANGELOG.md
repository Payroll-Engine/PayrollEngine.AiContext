# Changelog

All notable changes to the Payroll Engine AI Context Package will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

> **For maintainers:** The `Release-Changelog.ps1` script automatically
> replaces `[Unreleased]` with `[{version}] - {date}` and inserts a new
> empty `[Unreleased]` block on each release. Do not manually rename this
> section.

---

<!-- UNRELEASED-START -->
## [Unreleased]

### Added
- Agent skills in `skills/`: `payroll-engine-mcp-setup`, `payroll-engine-payroll-analysis`, `payroll-engine-pecmd`, `payroll-engine-payroll-test`
- `devops/Generate-AiContext.ps1` copies the context files referenced by the skills into `skills/*/references`
- Read tools of the `Regulator` role in `context/05-mcp-tools.md`
- `Regulator` role in `context/01-pe-overview.md`: user roles, architecture, access control
- Initial release of `PayrollEngine.AiContext`
- `context/01-pe-overview.md` — core concepts, architecture, three roles
- `context/05-mcp-tools.md` — MCP Server tool inventory (generated)
- `prompts/provider.md` — system prompt for REST API integration
- `prompts/automator.md` — system prompt for CLI / Client SDK automation
- `docs/TestScenarios.md` — integration test scenarios
- `devops/Generate-AiContext.ps1` — context regeneration script

---

<!-- LINKS-START — managed by Release-Changelog.ps1, do not edit manually -->
[Unreleased]: https://github.com/Payroll-Engine/PayrollEngine.AiContext/compare/main...HEAD
