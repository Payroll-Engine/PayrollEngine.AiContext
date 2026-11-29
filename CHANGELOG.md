# Changelog

All notable changes to the Payroll Engine AI Context Package will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

> **For maintainers:** The version of this package follows the version of
> `PayrollEngine.Mcp.Server`. Add changes under `[Unreleased]`; the release
> workflow renames it to `[{version}] - {date}` and inserts a new empty
> `[Unreleased]` block — see [CONTRIBUTING.md](CONTRIBUTING.md#releases).

---

<!-- UNRELEASED-START -->
## [Unreleased]

## [1.3.1] - 2026-11-29

### Added
- Agent skills in `skills/`: `payroll-engine-mcp-setup`, `payroll-engine-payroll-analysis`, `payroll-engine-pecmd`, `payroll-engine-payroll-test`
- `devops/Generate-AiContext.ps1` copies the context files referenced by the skills into `skills/*/references`
- Versioning: the package version follows `PayrollEngine.Mcp.Server`; `Generate-AiContext.ps1 -Version` writes it into `context/05-mcp-tools.md`, the skill references and `metadata.version` of every skill
- `.github/workflows/release.yml`: manual release for a version — regenerates the context from the MCP Server README, closes the CHANGELOG section (`devops/Update-Changelog.ps1`), commits and tags `v<version>` and creates the GitHub release with a zip of `context/`, `prompts/` and `skills/`
- Read tools of the `Regulator` role in `context/05-mcp-tools.md`
- `Regulator` role in `context/01-pe-overview.md`: user roles, architecture, access control
- Initial release of `PayrollEngine.AiContext`
- `context/01-pe-overview.md` — core concepts, architecture, three roles
- `context/05-mcp-tools.md` — MCP Server tool inventory (generated)
- `prompts/provider.md` — system prompt for REST API integration
- `prompts/automator.md` — system prompt for CLI / Client SDK automation
- `docs/TestScenarios.md` — integration test scenarios
- `devops/Generate-AiContext.ps1` — context regeneration script

### Changed
- `context/01-pe-overview.md`: case data entry through the REST API (available cases, build, submit) replaces the Global Cases section
- `prompts/provider.md`: endpoint table and onboarding workflow use the real REST routes; payrun jobs are started asynchronously and polled
- `prompts/automator.md`: `Report` command instead of `ReportExport`; Client SDK example uses the real `PayrollHttpClient` and `TenantService` signatures
- `docs/TestScenarios.md`: payslip scenario at `Tenant` isolation (payroll tools are not registered at `Employee` isolation); new skill scenario

### Removed
- Tools that the read-only MCP Server does not have (`build_case`, `create_employee_case_change`)
- Adapter commands and the adapter provider section from `prompts/automator.md`
- References to context files that are not part of this package

---

<!-- LINKS-START — updated by devops/Update-Changelog.ps1 -->
[Unreleased]: https://github.com/Payroll-Engine/PayrollEngine.AiContext/compare/v1.3.1...HEAD
[1.3.1]: https://github.com/Payroll-Engine/PayrollEngine.AiContext/releases/tag/v1.3.1
