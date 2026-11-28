[CmdletBinding()]
param(
    [string]$InputCsv = (Join-Path $PSScriptRoot 'sample-events.csv'),
    [ValidateRange(1, 10000)][int]$FailureThreshold = 5,
    [ValidateRange(1, 1440)][int]$WindowMinutes = 10
)

$events = Import-Csv -LiteralPath $InputCsv -ErrorAction Stop |
    Where-Object { $_.EventId -in '4624', '4625' } |
    ForEach-Object {
        [pscustomobject]@{
            Time = [datetimeoffset]::Parse($_.Timestamp)
            EventId = $_.EventId
            Computer = $_.Computer
            Account = $_.Account
            SourceIp = $_.SourceIp
        }
    }

# Track failures independently for each account on each computer.
foreach ($group in ($events | Group-Object -Property Computer, Account)) {
    $failures = [System.Collections.Generic.Queue[object]]::new()
    foreach ($event in ($group.Group | Sort-Object Time)) {
        $cutoff = $event.Time.AddMinutes(-$WindowMinutes)
        while ($failures.Count -gt 0 -and $failures.Peek().Time -lt $cutoff) {
            $null = $failures.Dequeue()
        }

        if ($event.EventId -eq '4625') {
            $failures.Enqueue($event)
            continue
        }

        # A failure must precede the success. Equal timestamps cannot establish order.
        $preceding = @($failures.ToArray() | Where-Object { $_.Time -lt $event.Time })
        if ($preceding.Count -ge $FailureThreshold) {
            [pscustomobject]@{
                Computer = $event.Computer
                Account = $event.Account
                FailureCount = $preceding.Count
                FirstFailureUtc = $preceding[0].Time.UtcDateTime.ToString('o')
                SuccessUtc = $event.Time.UtcDateTime.ToString('o')
                FailureSourceIps = ($preceding.SourceIp | Where-Object { $_ } | Sort-Object -Unique) -join ', '
                SuccessSourceIp = $event.SourceIp
                FailureTimesUtc = ($preceding | ForEach-Object { $_.Time.UtcDateTime.ToString('o') }) -join ', '
            }
        }
        $failures.Clear()
    }
}
