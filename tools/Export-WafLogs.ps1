
param(
    [Parameter(Mandatory = $true)]
    [string]$Phase,

    [datetime]$Since,

    [datetime]$Until
)

if ($Since -and $Until -and $Until -lt $Since) {
    throw "-Until must be later than or equal to -Since."
}

Set-Location (Join-Path $PSScriptRoot "..")

$outDir = Join-Path "evidence" $Phase
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function Hide-Cookies($text) {
    $text -replace '(\.AspNetCore\.[A-Za-z0-9.]+=)[^;"\\ ]+', '$1[REDACTED]'
}

$static = '\.(css|js|map|ico|png|jpg|svg|woff2?)(\?|\s|"|$)'

$culture = [Globalization.CultureInfo]::InvariantCulture

$wafLog = @(
    docker compose logs --no-log-prefix --no-color waf 2>&1 |
        ForEach-Object { "$_" }
)

$appLog = @(
    docker compose logs --no-log-prefix --no-color app 2>&1 |
        ForEach-Object { "$_" }
)

Hide-Cookies $wafLog |
    Out-File (Join-Path $outDir "waf-raw-redacted.log") -Encoding utf8

Hide-Cookies $appLog |
    Out-File (Join-Path $outDir "app.log") -Encoding utf8

$accessEntries = @(
    foreach ($line in $wafLog) {
        $match = [regex]::Match(
            $line,
            '^\d+\.\d+\.\d+\.\d+ - - \[([^\]]+)\]'
        )

        if (-not $match.Success) {
            continue
        }

        if ($line -match $static) {
            continue
        }

        $timestampText = $match.Groups[1].Value -replace '\s+[+-]\d{4}$', ''

        $timestamp = [datetime]::ParseExact(
            $timestampText,
            "dd/MMM/yyyy:HH:mm:ss",
            $culture
        )

        if ($Since -and $timestamp -lt $Since) {
            continue
        }

        if ($Until -and $timestamp -gt $Until) {
            continue
        }

        $line
    }
)

$accessPath = Join-Path $outDir "waf-access-filtered.log"

$accessEntries |
    Out-File $accessPath -Encoding utf8

$audit = @(
    foreach ($line in $wafLog) {
        if ($line -notmatch '^\{"transaction"') {
            continue
        }

        if ($Since -or $Until) {
            $timestampText = [regex]::Match(
                $line,
                '"time_stamp":"([^"]*)"'
            ).Groups[1].Value
            $timestampText = ($timestampText -replace '\s+', ' ').Trim()

            $timestamp = [datetime]::MinValue
            $parsed = [datetime]::TryParseExact(
                $timestampText,
                'ddd MMM d HH:mm:ss yyyy',
                $culture,
                [Globalization.DateTimeStyles]::None,
                [ref]$timestamp
            )

            if (-not $parsed) { continue }
            if ($Since -and $timestamp -lt $Since) { continue }
            if ($Until -and $timestamp -gt $Until) { continue }
        }

        $line
    }
)

$rows = @(
    foreach ($line in $audit) {
        $uri = [regex]::Match(
            $line,
            '"uri":"((?:[^"\\]|\\.)*)"'
        ).Groups[1].Value

        $vars = [regex]::Matches(
            $line,
            'against variable `([^'']+)'''
        ) |
            ForEach-Object { $_.Groups[1].Value } |
            Where-Object { $_ -notmatch '^TX:' } |
            Select-Object -Unique

        $ids = [regex]::Matches(
            $line,
            '"ruleId":"(\d+)"'
        ) |
            ForEach-Object { $_.Groups[1].Value } |
            Select-Object -Unique

        try {
            $decoded = [uri]::UnescapeDataString($uri)
        }
        catch {
            $decoded = $uri
        }

        if ($decoded -notmatch $static) {
            [pscustomobject]@{
                Time      = [regex]::Match($line, '"time_stamp":"([^"]*)"').Groups[1].Value
                Method    = [regex]::Match($line, '"method":"([^"]*)"').Groups[1].Value
                Url       = $decoded
                Status    = [regex]::Match($line, '"http_code":(\d+)').Groups[1].Value
                Engine    = [regex]::Match($line, '"secrules_engine":"([^"]*)"').Groups[1].Value
                Score     = [regex]::Match($line, 'Total Score: (\d+)').Groups[1].Value
                MatchedIn = ($vars -join ", ")
                RuleIds   = ($ids -join ", ")
            }
        }
    }
)

$summaryPath = Join-Path $outDir "waf-summary.csv"

$summaryHeader = '"Time","Method","Url","Status","Engine","Score","MatchedIn","RuleIds"'

Set-Content -Path $summaryPath -Value $summaryHeader -Encoding utf8

if ($rows.Count -gt 0) {
    $rows |
        ConvertTo-Csv -NoTypeInformation |
        Select-Object -Skip 1 |
        Add-Content -Path $summaryPath -Encoding utf8

    $rows |
        Format-Table -AutoSize |
        Out-String -Width 250 |
        Out-File (Join-Path $outDir "waf-summary.txt") -Encoding utf8
}
else {
    "No relevant ModSecurity audit events were captured during this phase." |
        Out-File (Join-Path $outDir "waf-summary.txt") -Encoding utf8
}

$rules = @(
    foreach ($line in $audit) {
        [regex]::Matches(
            $line,
            '"message":"([^"]+)","details":.*?"ruleId":"(\d+)"'
        ) |
            ForEach-Object {
                [pscustomobject]@{
                    RuleId  = $_.Groups[2].Value
                    Message = $_.Groups[1].Value
                }
            }
    }
) | Sort-Object RuleId -Unique

$rulesPath = Join-Path $outDir "waf-rules-triggered.csv"

Set-Content -Path $rulesPath -Value '"RuleId","Message"' -Encoding utf8

if ($rules.Count -gt 0) {
    $rules |
        ConvertTo-Csv -NoTypeInformation |
        Select-Object -Skip 1 |
        Add-Content -Path $rulesPath -Encoding utf8
}

Write-Host ""
Write-Host "Phase: $Phase"
Write-Host "Access-log entries exported: $($accessEntries.Count)"
Write-Host "ModSecurity audit records exported: $($audit.Count)"
Write-Host "Summary rows created: $($rows.Count)"
Write-Host "Unique triggered rules: $($rules.Count)"
Write-Host "Saved to: $outDir"

if ($Since -or $Until) {
    Write-Host "Time filter: $Since through $Until"
}
else {
    Write-Host "No time filter supplied; exporting all retained log entries."
}
