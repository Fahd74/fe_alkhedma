param(
    [string]$ProjectId = "alkhedma-test",
    [string]$EmulatorHost = "127.0.0.1",
    [int]$EmulatorPort = 8080
)

$ErrorActionPreference = "Stop"
$endpoint = "http://${EmulatorHost}:$EmulatorPort/v1/projects/$ProjectId/databases/(default)/documents:runQuery"
# Firestore Emulator's built-in owner token grants test admin access; rules stay unchanged.
$headers = @{ Authorization = "Bearer owner" }

function New-FieldFilter($Field, $Operator, $Value) {
    return @{ fieldFilter = @{ field = @{ fieldPath = $Field }; op = $Operator; value = $Value } }
}

function New-StringValue($Value) { return @{ stringValue = $Value } }
function New-TimestampValue($Value) { return @{ timestampValue = $Value } }
function New-StringArrayValue($Values) {
    return @{ arrayValue = @{ values = @($Values | ForEach-Object { @{ stringValue = $_ } }) } }
}

function Invoke-BookingQuery($Filters, $OrderField, $Direction) {
    $body = @{
        structuredQuery = @{
            from = @(@{ collectionId = "bookings" })
            where = @{ compositeFilter = @{ op = "AND"; filters = @($Filters) } }
            orderBy = @(@{ field = @{ fieldPath = $OrderField }; direction = $Direction })
        }
    } | ConvertTo-Json -Depth 40
    return @(Invoke-RestMethod -Method Post -Uri $endpoint -Headers $headers -ContentType "application/json" -Body $body)
}

function Get-BookingId($Row) {
    if ($null -eq $Row.document) { return $null }
    return ($Row.document.name -split "/")[-1]
}

$customerActiveRows = Invoke-BookingQuery @(
    (New-FieldFilter "customerAccountId" "EQUAL" (New-StringValue "test-customer-001")),
    (New-FieldFilter "status" "IN" (New-StringArrayValue @("Pending", "Clarification", "Accepted", "On The Way", "In Progress")))
) "latestActivityAt" "DESCENDING"
$customerActiveIds = @($customerActiveRows | ForEach-Object { Get-BookingId $_ } | Where-Object { $_ })
if (($customerActiveIds -join ",") -ne "test-booking-request-002,test-booking-request-001,test-booking-schedule-002,test-booking-schedule-001") {
    throw "Customer Active Bookings query returned unexpected booking order/results: $($customerActiveIds -join ', ')"
}

$providerRequestRows = Invoke-BookingQuery @(
    (New-FieldFilter "providerAccountId" "EQUAL" (New-StringValue "test-provider-001")),
    (New-FieldFilter "status" "IN" (New-StringArrayValue @("Pending", "Clarification")))
) "latestActivityAt" "DESCENDING"
$providerRequestIds = @($providerRequestRows | ForEach-Object { Get-BookingId $_ } | Where-Object { $_ })
if (($providerRequestIds -join ",") -ne "test-booking-request-002,test-booking-request-001") {
    throw "Provider Booking Requests query returned unexpected booking order/results: $($providerRequestIds -join ', ')"
}

$monthStart = "2026-12-01T00:00:00Z"
$nextMonthStart = "2027-01-01T00:00:00Z"
$scheduleRows = Invoke-BookingQuery @(
    (New-FieldFilter "providerAccountId" "EQUAL" (New-StringValue "test-provider-001")),
    (New-FieldFilter "status" "IN" (New-StringArrayValue @("Accepted", "On The Way", "In Progress"))),
    (New-FieldFilter "serviceAppointmentAt" "GREATER_THAN_OR_EQUAL" (New-TimestampValue $monthStart)),
    (New-FieldFilter "serviceAppointmentAt" "LESS_THAN" (New-TimestampValue $nextMonthStart))
) "serviceAppointmentAt" "ASCENDING"
$scheduleIds = @($scheduleRows | ForEach-Object { Get-BookingId $_ } | Where-Object { $_ })
if (($scheduleIds -join ",") -ne "test-booking-schedule-001,test-booking-schedule-002") {
    throw "Provider Schedule query returned unexpected booking order/results: $($scheduleIds -join ', ')"
}

$historyRows = Invoke-BookingQuery @(
    (New-FieldFilter "participantAccountIds" "ARRAY_CONTAINS" (New-StringValue "test-customer-001")),
    (New-FieldFilter "status" "IN" (New-StringArrayValue @("Completed", "Cancelled", "Rejected")))
) "serviceAppointmentAt" "DESCENDING"
$historyIds = @($historyRows | ForEach-Object { Get-BookingId $_ } | Where-Object { $_ })
if (($historyIds -join ",") -ne "test-booking-history-001,test-booking-history-002") {
    throw "Booking History query returned unexpected booking order/results: $($historyIds -join ', ')"
}

Write-Output "PASS: Customer Active Bookings, Provider Booking Requests, Provider Schedule month filtering/order, and Booking History participant/status/order queries."
