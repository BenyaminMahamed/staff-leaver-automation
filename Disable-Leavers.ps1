param(
    [Parameter(Mandatory)][string]$Domain,
    [switch]$Apply,
    [string]$CsvPath = "$PSScriptRoot\staff.csv",
    [string]$LogPath = "$PSScriptRoot\leaver-log.csv"
)
$ErrorActionPreference = 'Stop'
$scopes = 'User.Read.All','User.EnableDisableAccount.All','User.RevokeSessions.All','GroupMember.ReadWrite.All'
Connect-MgGraph -TenantId $Domain -Scopes $scopes -ContextScope Process -NoWelcome
$base = 'https://graph.microsoft.com/v1.0'
$me = Invoke-MgGraphRequest -Uri "$base/me"

function Write-Log($Username, $Action) {
    $row = [pscustomobject]@{ Time = Get-Date -Format s; Username = $Username; Action = $Action }
    if ($Apply) { $row | Export-Csv $LogPath -Append -NoTypeInformation }
    $row
}

foreach ($person in Import-Csv $CsvPath) {
    $name = $person.Username
    try {
        if (-not $person.LeaveDate) { continue }
        $leave = [datetime]::ParseExact($person.LeaveDate, 'yyyy-MM-dd', $null)
        if ($leave -gt (Get-Date).Date) { continue }

        $user = Invoke-MgGraphRequest -Uri ("$base/users/$name@$Domain" + '?$select=id,accountEnabled')
        $memberships = (Invoke-MgGraphRequest -Uri "$base/users/$($user.id)/memberOf").value
        $isAdmin = $memberships | Where-Object { $_.'@odata.type' -eq '#microsoft.graph.directoryRole' }
        if ($user.id -eq $me.id -or $isAdmin) { Write-Log $name 'SKIPPED: protected account'; continue }
        $groups = $memberships | Where-Object { $_.'@odata.type' -eq '#microsoft.graph.group' }

        if (-not $Apply) {
            Write-Log $name "PREVIEW: would disable, sign out and remove $(@($groups).Count) group(s)"
            continue
        }
        if ($user.accountEnabled) {
            Invoke-MgGraphRequest -Method PATCH -Uri "$base/users/$($user.id)" -Body @{ accountEnabled = $false } | Out-Null
            Write-Log $name 'Disabled account'
        }
        Invoke-MgGraphRequest -Method POST -Uri "$base/users/$($user.id)/revokeSignInSessions" | Out-Null
        Write-Log $name 'Revoked sign-in sessions'
        foreach ($group in $groups) {
            Invoke-MgGraphRequest -Method DELETE -Uri "$base/groups/$($group.id)/members/$($user.id)/`$ref" | Out-Null
            Write-Log $name "Removed from group $($group.displayName)"
        }
    } catch {
        Write-Log $name "ERROR: $($_.Exception.Message)"
    }
}