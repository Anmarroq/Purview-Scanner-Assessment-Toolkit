param(
    [datetime]$StartTime = (Get-Date).AddDays(-7),
    [datetime]$EndTime = (Get-Date).AddMinutes(-5),
    [string]$OutputFile = "C:\PurviewReports\FileDiscovered-Full.csv"
)

Write-Host "StartTime: $StartTime"
Write-Host "EndTime:   $EndTime"

$ErrorActionPreference = "Stop"

Import-Module ExchangeOnlineManagement -ErrorAction SilentlyContinue

if (-not (Get-Command Export-ActivityExplorerData -ErrorAction SilentlyContinue))
{
    Write-Host "Connecting to Compliance PowerShell..."
    Connect-IPPSSession
}

Write-Host "Exporting Activity Explorer data..."

$Response = Export-ActivityExplorerData `
    -StartTime $StartTime `
    -EndTime $EndTime `
    -OutputFormat Json `
    -PageSize 5000

if (-not $Response)
{
    throw "Export-ActivityExplorerData returned no response."
}

if ([string]::IsNullOrWhiteSpace($Response.ResultData))
{
    throw "Export-ActivityExplorerData returned no ResultData."
}

$Data = $Response.ResultData | ConvertFrom-Json

Write-Host "Total records returned:" $Data.Count

$FileDiscovered = $Data | Where-Object {
    $_.ActivityId -eq "FileDiscovered" -and
    $_.Application -eq "Microsoft Purview Information Protection Scanner"
}

Write-Host "Scanner records found:" $FileDiscovered.Count

$OutputRows = foreach ($Record in $FileDiscovered)
{
    foreach ($SIT in $Record.SensitiveInfoTypeData)
    {
        [PSCustomObject]@{
            EventTime      = $Record.Happened
            FilePath       = $Record.FilePath
            User           = $Record.User
            DeviceName     = $Record.DeviceName
            SIT_ID         = $SIT.SensitiveInfoTypeId
            SIT_Count      = $SIT.Count
            Confidence     = $SIT.Confidence
            ClassifierType = $SIT.ClassifierType
        }
    }
}

Write-Host "Rows generated:" $OutputRows.Count

$OutputRows |
    Sort-Object FilePath |
    Export-Csv `
        -Path $OutputFile `
        -NoTypeInformation `
        -Encoding UTF8

Write-Host ""
Write-Host "Export completed."
Write-Host "Output file: $OutputFile"

Write-Host ""
Write-Host "Sample rows:"
$OutputRows |
    Select-Object -First 10 |
    Format-Table -AutoSize