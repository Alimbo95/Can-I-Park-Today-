# Pulls the Saracens fixture list from saracens.com and writes fixtures.json
# next to this script. Runs on Windows PowerShell and on PowerShell 7 (GitHub Actions).
#
#   powershell -ExecutionPolicy Bypass -File update-fixtures.ps1

$ErrorActionPreference = 'Stop'
$api = 'https://www.saracens.com/wp-json/sizzle-plugins/v2/fixtures'

function Clean([object]$s) { if ($null -eq $s) { '' } else { "$s".Trim() } }

# Season runs July to June
$now = Get-Date
$startYear = if ($now.Month -ge 7) { $now.Year } else { $now.Year - 1 }
$from = "$startYear-07-01"
$to = "$($startYear + 1)-07-31"

$all = @()
for ($page = 1; $page -le 40; $page++) {
    $url = "$api`?team=0&home_or_away=&page=$page&date_start=$from&date_end=$to"
    $batch = Invoke-RestMethod -Uri $url -UserAgent 'nw4-parking-checker'
    if (-not $batch -or @($batch).Count -eq 0) { break }
    $all += @($batch)
}

if ($all.Count -lt 10) { throw "Only $($all.Count) fixtures came back; not overwriting fixtures.json" }

$fixtures = foreach ($f in $all) {
    [ordered]@{
        t     = $f.date_time            # unix seconds, null when date not yet fixed
        comp  = Clean $f.event_name
        venue = Clean $f.venue
        home  = Clean $f.teams.team_home.alt
        away  = Clean $f.teams.team_away.alt
        score = Clean $f.teams.score
    }
}

$out = [ordered]@{
    updated  = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
    source   = 'https://www.saracens.com/fixtures-results/'
    fixtures = @($fixtures)
}

$path = Join-Path $PSScriptRoot 'fixtures.json'
$json = $out | ConvertTo-Json -Depth 5
[System.IO.File]::WriteAllText($path, $json, (New-Object System.Text.UTF8Encoding $false))
Write-Output "Saved $(@($fixtures).Count) fixtures to $path"
