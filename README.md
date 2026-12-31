# Staff Leaver Automation

Removing access for staff who have left, using Microsoft Entra ID, PowerShell and Microsoft Graph.

## Problem
Small businesses often remove staff access by hand, so people who have left can keep getting into accounts. A [Proton survey of UK SMBs](https://www.itsecurityguru.org/2026/01/23/more-than-half-of-former-uk-employees-still-have-access-to-company-spreadsheets-study-finds/) reported this as a common gap.

Gyms and dental practices with regular staff turnover are my target example. I have not yet confirmed the problem with one.

## Status
Working when run by hand: disables leavers, revokes sessions, removes groups and logs each step. Tested on 31 December 2026 with fictitious users.

## How it works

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

| User | Leave date | Expected | Result on 31 Dec 2026 |
|---|---|---|---|
| achen | 30 Dec 2026 | Disabled, signed out, removed from group | Passed |
| jpatel | None | No change | Passed |
| mokafor | 31 Jan 2027 | No change | Passed |

A second run with `-Apply` did not disable or remove anything again.

## Evidence

Preview:

![Preview](02-apply-preview.png)

Changes applied, then run a second time:

![Apply result](04-apply-result.png)

Account after the run:

![Account disabled](03-alex-disabled.png)

The log is in [leaver-log.csv](leaver-log.csv).

## Decisions
- **Preview by default**, so mistakes show up before anything changes.
- **CSV as the staff list**, because a small business can edit it without technical skills.
- **Usernames without the domain**, so the same staff list works with any tenant.
- **Own and admin accounts are skipped**, to avoid locking out administrators.
- **Safe to run again**, as a second run only revokes sessions again.

## Limitations
- Only covers accounts in Entra ID, not shared passwords or separate apps.
- Run by hand for now.
- Relies on the staff list being up to date.
- Skipping admin accounts has not been tested yet.

## Roadmap
1. Run daily in Azure Automation
2. Deploy with Terraform and GitHub Actions
3. Add new starters

All users and data are fictitious.
