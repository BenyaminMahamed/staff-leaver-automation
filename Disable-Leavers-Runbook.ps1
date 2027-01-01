param(
    [Parameter(Mandatory)][string]$Domain,
    [string]$StorageAccount = 'leaverdatabm27',
    [bool]$Apply = $false
)
$ErrorActionPreference = 'Stop'
Connect-MgGraph -Identity -NoWelcome
$base = 'https://graph.microsoft.com/v1.0'

$token = (Invoke-RestMethod -Uri "$($env:IDENTITY_ENDPOINT)?resource=https://storage.azure.com/" -Headers @{ 'X-IDENTITY-HEADER' = $env:IDENTITY_HEADER; Metadata = 'True' }).access_token
$text = Invoke-RestMethod -Uri "https://$StorageAccount.blob.core.windows.net/staff-data/staff.csv" -Headers @{ Authorization = "Bearer $token"; 'x-ms-version' = '2023-11-03' }
$staff = $text -replace '^[^U]*(?=Username)', '' | ConvertFrom-Csv

foreach ($person in $staff) {
    $name = $person.Username
    try {
        if (-not $person.LeaveDate) { continue }
        $leave = [datetime]::ParseExact($person.LeaveDate, 'yyyy-MM-dd', $null)
        if ($leave -gt (Get-Date).Date) { continue }

        $user = Invoke-MgGraphRequest -Uri ("$base/users/$name@$Domain" + '?$select=id,accountEnabled')
        $memberships = (Invoke-MgGraphRequest -Uri "$base/users/$($user.id)/memberOf").value
        if ($memberships | Where-Object { $_.'@odata.type' -eq '#microsoft.graph.directoryRole' }) {
            "$name : SKIPPED: admin account"; continue
        }
        $groups = @($memberships | Where-Object { $_.'@odata.type' -eq '#microsoft.graph.group' })

        if (-not $Apply) { "$name : PREVIEW: would disable, sign out and remove $($groups.Count) group(s)"; continue }

        if ($user.accountEnabled) {
            Invoke-MgGraphRequest -Method PATCH -Uri "$base/users/$($user.id)" -Body @{ accountEnabled = $false } | Out-Null
            "$name : Disabled account"
        }
        Invoke-MgGraphRequest -Method POST -Uri "$base/users/$($user.id)/revokeSignInSessions" | Out-Null
        "$name : Revoked sign-in sessions"
        foreach ($group in $groups) {
            Invoke-MgGraphRequest -Method DELETE -Uri "$base/groups/$($group.id)/members/$($user.id)/`$ref" | Out-Null
            "$name : Removed from group $($group.displayName)"
        }
    } catch {
        "$name : ERROR: $($_.Exception.Message)"
    }
}
