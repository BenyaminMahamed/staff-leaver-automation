# Staff Leaver Automation

Removing access for staff who have left, using Microsoft Entra ID, PowerShell, Microsoft Graph and Azure.

## Overview
An Azure Automation runbook reads a staff list from Blob Storage, finds people whose leave date has arrived, then disables their account, revokes sign-in sessions and removes their groups. It signs in with a managed identity, so no password is stored.

## Problem
> When someone leaves a business, their access should be removed straight away, and too often nobody does it.

A [Proton survey of UK SMBs](https://www.itsecurityguru.org/2026/01/23/more-than-half-of-former-uk-employees-still-have-access-to-company-spreadsheets-study-finds/) reported former staff keeping access as a common gap.

Gyms and dental practices with regular staff turnover are my target example. I have not yet confirmed the problem with one.

## Status

| Stage | State |
|---|---|
| Script run by hand | Tested |
| Run in Azure Automation with Apply | Tested on 1 January 2027 |
| Daily schedule (06:00 UK) | Set up, first run due 2 January 2027 |
| Log in Table Storage | Planned |
| Email summary | Planned |

## Architecture

```mermaid
flowchart LR
    S[Daily schedule] --> B[Azure Automation runbook]
    A[(Blob Storage: staff.csv)] --> B
    B --> C[Entra ID via Microsoft Graph]
    B -.planned.-> D[(Table Storage: log)]
    B -.planned.-> E[Communication Services: email]
```

## Prerequisites
- An Azure subscription and a Microsoft Entra ID tenant
- An Automation account with a system-assigned managed identity
- `Microsoft.Graph.Authentication` module (PowerShell 5.1 runtime)
- Graph permissions for the identity: `User.Read.All`, `User.EnableDisableAccount.All`, `User.RevokeSessions.All`, `GroupMember.ReadWrite.All`
- A private `staff-data` container holding `staff.csv`, with `Storage Blob Data Reader` for the identity

## Run

Runbook: [`Disable-Leavers-Runbook.ps1`](Disable-Leavers-Runbook.ps1)

| Parameter | Value |
|---|---|
| Domain | `<tenant>.onmicrosoft.com` |
| StorageAccount | Your storage account name |
| Apply | `False` previews (default), `True` makes changes |

To run it by hand from a laptop instead:

```powershell
.\Disable-Leavers.ps1 -Domain <tenant>.onmicrosoft.com          # preview
.\Disable-Leavers.ps1 -Domain <tenant>.onmicrosoft.com -Apply   # make changes
```

## Test cases

| Test | Expected | Result |
|---|---|---|
| Leave date passed (by hand) | Disabled, signed out, removed from group | Passed |
| No leave date (by hand) | No change | Passed |
| Future leave date (by hand) | No change | Passed |
| Second run (by hand) | Nothing disabled or removed twice | Passed |
| Admin account, preview in Azure | Skipped | Passed |
| Leave date passed, Apply in Azure | Disabled, signed out, removed from group | Passed |

## Evidence

Permissions granted to the managed identity:

![Permissions](06-permissions.png)

Cloud sign-in and reading the staff list:

![Sign-in](07-cloud-signin.png)
![Blob read](08-blob-read.png)

Preview and admin skip in Azure:

![Cloud preview](09-cloud-preview.png)
![Cloud admin skip](10-cloud-admin-skip.png)

Real run in Azure:

![Cloud apply](11-cloud-apply.png)

Schedule:

![Schedule](12-schedule.png)

## Problems I hit

| Problem | Fix |
|---|---|
| Free trial subscription could not create Automation in UK South | Used North Europe |
| Permissions script reported success with an empty ID | Set the ID first and stopped the script on any error |

## Decisions
- **Preview by default**, so mistakes show up before anything changes.
- **Managed identity**, so there is no password to store or leak.
- **CSV in Blob Storage**, so the list can change without touching the code.
- **Admin accounts are skipped**, to avoid locking out administrators.
- **Azure Automation**, so it runs without a laptop being on.

## Limitations
- Only covers accounts in Entra ID, not shared passwords or separate apps.
- The cloud run's output is only kept in Automation job history for now.
- Relies on the staff list being up to date.
- Admin roles held through a group, or only eligible (PIM), may not be detected.
- Some apps can stay signed in for a while after sessions are revoked.

## Roadmap
1. Log each action to Table Storage
2. Email a summary after each run
3. Deploy with Terraform and GitHub Actions
4. Add new starters

All users and data are fictitious.
