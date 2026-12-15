param(
    [Parameter(Mandatory = $true)]
    [uri]$BaseUrl,
    [ValidateSet("warm", "first-after-reload")]
    [string]$Mode = "warm",
    [ValidateRange(1, 100)]
    [int]$Samples = 5,
    [string]$OutputCsv,
    [switch]$AllowHttpForLocal
)

$ErrorActionPreference = "Stop"
if ($BaseUrl.Scheme -ne "https" -and -not $AllowHttpForLocal) {
    throw "BaseUrl must use HTTPS. Pass -AllowHttpForLocal only for a local development server."
}
if ($Mode -eq "first-after-reload" -and $Samples -ne 1) {
    throw "Run one first-after-reload sample at a time; reload the PythonAnywhere web app before each run."
}

$healthUrl = "$($BaseUrl.AbsoluteUri.TrimEnd('/'))/health"
$results = [System.Collections.Generic.List[object]]::new()

if ($Mode -eq "warm") {
    $warmup = Invoke-WebRequest -Method Get -Uri $healthUrl -TimeoutSec 180
    if ([int]$warmup.StatusCode -ne 200 -or $warmup.Content -notmatch '"status"\s*:\s*"ok"') {
        throw "Warm-up health request failed with HTTP $([int]$warmup.StatusCode)."
    }
    Write-Output "Warm-up health request passed; measured samples follow."
}
else {
    Write-Output "Measure the first request after manually reloading the PythonAnywhere web app."
}

for ($trial = 1; $trial -le $Samples; $trial++) {
    $startedAt = [DateTimeOffset]::UtcNow
    $timer = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        $response = Invoke-WebRequest -Method Get -Uri $healthUrl -TimeoutSec 180
        $timer.Stop()
        $statusCode = [int]$response.StatusCode
        $body = [string]$response.Content
    }
    catch {
        $timer.Stop()
        $statusCode = $null
        if ($_.Exception.Response) {
            $statusCode = [int]$_.Exception.Response.StatusCode
        }
        $body = $_.Exception.GetType().Name
    }

    $record = [pscustomobject]@{
        timestampUtc = $startedAt.ToString("o")
        mode = $Mode
        trial = $trial
        statusCode = $statusCode
        elapsedMs = [math]::Round($timer.Elapsed.TotalMilliseconds, 2)
        body = $body.Trim()
    }
    $results.Add($record)
    $record | ConvertTo-Json -Compress

    if ($statusCode -ne 200 -or $body -notmatch '"status"\s*:\s*"ok"') {
        throw "Health request failed on trial $trial with HTTP $statusCode."
    }
}

if ($OutputCsv) {
    $results | Export-Csv -LiteralPath $OutputCsv -NoTypeInformation
    Write-Output "Measurements saved to $OutputCsv"
}
