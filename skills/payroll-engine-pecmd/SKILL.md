---
name: payroll-engine-pecmd
description: Write and run Payroll Engine console (pecmd) commands and .pecmd command files — tenant setup and teardown, Exchange imports, payrun, case and report tests, report export, and CI pipelines. Use when the user creates or edits a .pecmd file, scripts a Payroll Engine import or test run, or runs Payroll Engine tests in a build pipeline.
metadata:
  version: "1.3.1"
---

# Payroll Engine Console (pecmd)

The Payroll Console (`PayrollEngine.PayrollConsole`, file type `.pecmd`) is the automation tool of Payroll Engine. It runs single commands or command files against a running backend.

## Workflow

1. **Confirm the command and its parameters** with `pecmd Help <Command>` before writing it. Do not guess parameter names.
2. **Write the command file** — setup first, then the action, one command per line.
3. **Run it** with `pecmd <file>.pecmd` (or open the file when the `.pecmd` type is registered).
4. **Read the result:** the console prints failed tests and errors; in CI the exit code decides.

## Command file syntax

```txt
# Setup.pecmd — recreate the tenant and import the payroll
TenantDelete MyTenant /trydelete
PayrollImport Payroll.json
PayrollImport Payroll.Values.json
```

- `#` starts a comment line
- A line with a `.pecmd` file name runs that file; its folder becomes the working folder unless `/keeppath` is given:

  ```txt
  Tests/Salary/Test.pecmd
  Tools/Import.pecmd /keeppath
  ```

- Parameters of a command file use the placeholder `$Name$` and are passed as `Name:Value`:

  ```txt
  # OwnerTest.pecmd
  PayrunEmployeeTest fileMask:*.et.json owner:$owner$
  ```

  ```txt
  OwnerTest.pecmd owner:Test01
  ```

- Named arguments are `Name:Value` without a space (`tenant:StartTenant`); switches start with `/` (`/trydelete`, `/bulk`, `/showall`).

## Key commands

| Area | Command | Purpose |
|:---|:---|:---|
| Data | `PayrollImport <file>` | Import Exchange JSON, YAML or zip (`/bulk` for large imports) |
| | `PayrollExport` | Export tenant data to JSON or YAML |
| | `PayrollConvert` | Convert payroll files between JSON and YAML |
| | `PayrollResults` | Show payroll results on screen or in a file |
| Tests | `CaseTest <file>.ct.json` | Case availability, build and validation |
| | `PayrunTest <file>.pt.json` | Payrun of a temporary tenant |
| | `PayrunEmployeeTest <file>.et.json` | Payrun on a copy of an employee |
| | `PayrunEmployeePreviewTest <file>.et.json` | Payrun via preview, nothing persisted |
| | `ReportTest <file>.rt.json` | Report build and execution |
| Reports | `Report tenant:… user:… regulation:… report:…` | Report to PDF, Excel or XML (`/pdf`, `/excel`, `/xmlraw`) |
| Regulation | `ScriptExport`, `ScriptPublish`, `RegulationRebuild`, `LookupTextImport` | Script and regulation maintenance |
| Lex | `LexCheck`, `LexVerify`, `LexVerifySource`, `LexApply` | Provenance of statutory values in data regulations |
| Admin | `TenantDelete <tenant> /trydelete` | Delete a tenant, no error when it does not exist |
| Help | `Help [Command]` | Command reference |

## Patterns

Setup and test as separate files, so a test can be repeated without a new setup:

```txt
# Setup.pecmd
TenantDelete AcmeTenant /trydelete
PayrollImport Regulation.json
PayrollImport Employees.json
```

```txt
# Test.All.pecmd
PayrunEmployeeTest Tests/Salary.et.json
PayrunEmployeeTest Tests/Overtime.et.json
CaseTest Tests/Salary.ct.json
```

Test commands in a bulk command file get **no** `/wait`: the console pauses only on a failure, which is what you want. Use `/wait` only in a single-test file that a person opens by double-click.

## CI pipelines

- Pass the backend URL and the API key as environment variables, never in a committed file.
- Run the console with `/nowait`, so a failure ends the job instead of waiting for a key press.
- Order: `TenantDelete … /trydelete` → `PayrollImport` of the fixtures → test commands → cleanup.
- Check the exit code of the console step; a failed test or command makes it non-zero.
- Use the preview test (`PayrunEmployeePreviewTest`) where results must not be persisted and no cleanup is wanted. It cannot see results of earlier preview invocations, so tests that need prior-period results use `PayrunEmployeeTest`.

## Rules

- `pecmd Help <Command>` is the source for parameters — not memory and not other tools.
- Keep command files ASCII where possible; a comment with special characters must be saved as UTF-8.
- Do not delete a tenant that holds productive data: `TenantDelete` belongs only in setup files of test or demo tenants.
