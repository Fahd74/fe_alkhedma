param(
    [string]$ProjectId = "alkhedma-test",
    [string]$EmulatorHost = "127.0.0.1",
    [int]$EmulatorPort = 8080
)

$ErrorActionPreference = "Stop"
$fixturePath = Join-Path $PSScriptRoot "..\tests\fixtures\firestore\seed.json"
$fixture = Get-Content -LiteralPath $fixturePath -Raw | ConvertFrom-Json -AsHashtable -DateKind String
$baseUrl = "http://${EmulatorHost}:$EmulatorPort/v1/projects/$ProjectId/databases/(default)/documents"
# Firestore Emulator's built-in owner token grants test admin access; rules stay unchanged.
$headers = @{ Authorization = "Bearer owner" }

function ConvertTo-FirestoreValue($Value) {
    if ($null -eq $Value) { return @{ nullValue = $null } }
    if ($Value -is [System.Collections.IDictionary] -and $Value.Count -eq 1 -and $Value.Contains('$timestamp')) {
        return @{ timestampValue = [string]$Value['$timestamp'] }
    }
    if ($Value -is [bool]) { return @{ booleanValue = $Value } }
    if ($Value -is [string]) { return @{ stringValue = $Value } }
    if ($Value -is [byte] -or $Value -is [int16] -or $Value -is [int32] -or $Value -is [int64]) {
        return @{ integerValue = [string]$Value }
    }
    if ($Value -is [float] -or $Value -is [double] -or $Value -is [decimal]) {
        return @{ doubleValue = [double]$Value }
    }
    if ($Value -is [System.Collections.IDictionary]) {
        $fields = @{}
        foreach ($key in $Value.Keys) { $fields[$key] = ConvertTo-FirestoreValue $Value[$key] }
        return @{ mapValue = @{ fields = $fields } }
    }
    if ($Value -is [System.Collections.IEnumerable]) {
        $values = @()
        foreach ($item in $Value) { $values += ,(ConvertTo-FirestoreValue $item) }
        return @{ arrayValue = @{ values = $values } }
    }
    throw "Unsupported fixture value type: $($Value.GetType().FullName)"
}

foreach ($document in $fixture.documents) {
    $fields = @{}
    foreach ($key in $document.data.Keys) { $fields[$key] = ConvertTo-FirestoreValue $document.data[$key] }
    $body = @{ fields = $fields } | ConvertTo-Json -Depth 50
    $url = "$baseUrl/$($document.path)"
    Invoke-RestMethod -Method Patch -Uri $url -Headers $headers -ContentType "application/json" -Body $body | Out-Null
}

Write-Output "Seeded $($fixture.documents.Count) fixture documents into Firestore Emulator project '$ProjectId'."
