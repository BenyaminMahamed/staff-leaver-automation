param(
    [Parameter(Mandatory)][string]$Domain,
    [string]$CsvPath = "$PSScriptRoot\staff.csv"
)
$ErrorActionPreference = 'Stop'

Connect-MgGraph -TenantId $Domain -Scopes 'User.Read.All' -ContextScope Process -NoWelcome
$base = 'https://graph.microsoft.com/v1.0'
$me = Invoke-MgGraphRequest -Uri "$base/me"
$today = (Get-Date).Date

foreach ($person in Import-Csv $CsvPath) {
    $result = 'No action: no leave date'
    try {
        if ($person.LeaveDate) {
            $leave = [datetime]::ParseExact($person.LeaveDate, 'yyyy-MM-dd', $null)
            if ($leave -gt $today) {
                $result = 'No action: leaves in the future'
            } else {
                $uri = "$base/users/$($person.Username)@$Domain" + '?$select=id,accountEnabled'
                $user = Invoke-MgGraphRequest -Uri $uri
                if ($user.id -eq $me.id) { $result = 'SKIPPED: your own account' }
                elseif (-not $user.accountEnabled) { $result = 'No action: already disabled' }
                else { $result = 'WOULD DISABLE' }
            }
        }
    } catch {
        $result = "ERROR: $($_.Exception.Message)"
    }
    [pscustomobject]@{ Username = $person.Username; LeaveDate = $person.LeaveDate; Result = $result }
}