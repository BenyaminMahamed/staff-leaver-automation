# Staff Leaver Automation

Removing access for staff who have left, using Microsoft Entra ID, PowerShell, Microsoft Graph and Azure.

## Overview
A script reads a staff list, finds people whose leave date has arrived, then disables their account, signs them out, removes their groups and logs each step. It currently runs by hand. The next stage moves it into Azure so it runs daily on its own.

## Problem
> When someone leaves a business, their access should be removed straight away, and too often nobody does it.

A [Proton survey of UK SMBs](https://www.itsecurityguru.org/2026/01/23/more-than-half-of-former-uk-employees-still-have-access-to-company-spreadsheets-study-finds/) reported former staff keeping access as a common gap.

Gyms and dental practices with regular staff turnover are my target example. I have not yet confirmed the problem with one.

## Status

| Stage | State |
|---|---|
| Preview mode | Tested |
| Disable, sign out, remove groups, log | Tested by hand on 31 December 2026 with fictitious users |
| Admin accounts skipped | Tested in preview on 1 January 2027 |
| Daily run in Azure | Planned |
| Email notification | Planned |

## Current architecture

```mermaid
flowchart LR
    A[staff.csv] --> B[PowerShell script]
    B --> C{Leave date reached?}
    C -- No --> D[No action]
    C -- Yes --> E[Look up user in Entra ID]
    E --> F{Own or admin account?}
    F -- Yes --> G[Skip]
    F -- No --> H{-Apply added?}
    H -- No --> I[Preview only]
    H -- Yes --> J[Disable, sign out, remove groups, log]
```

## Planned architecture

| Part | What it does | Azure service |
|---|---|---|
| Data | Holds the staff list | Blob Storage |
| Trigger | Runs the script daily | Automation |
| Storage | Keeps the log of actions | Table Storage |
| Notification | Emails a manager what was removed | Communication Services |

```mermaid
flowchart LR
    A[(Blob Storage: staff.csv)] --> B[Azure Automation: daily run]
    B --> C[Entra ID via Microsoft Graph]
    B --> D[(Table Storage: log)]
    B --> E[Communication Services: email]
```

## Prerequisites
- Windows PowerShell 5.1
- The `Microsoft.Graph.Authentication` module
- A Microsoft Entra ID tenant and admin permission to disable users, revoke sessions and edit group members

## Setup and run

```powershell
Install-Module Microsoft.Graph.Authentication -Scope CurrentUser
Set-ExecutionPolicy -Scope Process RemoteSigned
```

### Preview
Shows what would happen without changing anything.

```powershell
.\Disable-Leavers.ps1 -Domain <tenant>.onmicrosoft.com
```

### Make changes

```powershell
.\Disable-Leavers.ps1 -Domain <tenant>.onmicrosoft.com -Apply
```

`Preview-Leavers.ps1` is the earlier read-only version.

## Test cases

| User | Leave date | Expected | Result |
|---|---|---|---|
| achen | 30 Dec 2026 | Disabled, signed out, removed from group | Passed (31 Dec) |
| jpatel | None | No change | Passed (31 Dec) |
| mokafor | 31 Jan 2027 | No change | Passed (31 Dec) |
| tadmin (Reports Reader) | 30 Dec 2026 | Skipped in preview | Passed (1 Jan) |

A second run with `-Apply` did not disable or remove anything again.

## Evidence

Preview:

![Preview](02-apply-preview.png)

Changes applied, then run a second time:

![Apply result](04-apply-result.png)

Account after the run:

![Account disabled](03-alex-disabled.png)

Admin account skipped:

![Admin skipped](05-admin-skip.png)

The log is in [leaver-log.csv](leaver-log.csv).

## Decisions
- **Preview by default**, so mistakes show up before anything changes.
- **CSV as the staff list**, because a small business can edit it without technical skills.
- **Usernames without the domain**, so the same staff list works with any tenant.
- **Own and admin accounts are skipped**, to avoid locking out administrators.
- **Safe to run again**, as a second run only revokes sessions again.
- **Azure Automation for scheduling**, because it runs PowerShell without a laptop being on.

## Limitations
- Only covers accounts in Entra ID, not shared passwords or separate apps.
- Run by hand for now.
- Relies on the staff list being up to date.
- Admin roles held through a group, or only eligible (PIM), may not be detected.
- Some apps can stay signed in for a while after sessions are revoked.

## Roadmap
1. Run daily in Azure Automation with a managed identity, so no password is stored
2. Keep the staff list and log in Azure Storage
3. Email a summary after each run
4. Deploy with Terraform and GitHub Actions
5. Add new starters

All users and data are fictitious.
