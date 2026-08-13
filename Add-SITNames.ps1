param(
    [string]$InputFile = "C:\PurviewReports\FileDiscovered-Full.csv",
    [string]$OutputFile = "C:\PurviewReports\FileDiscovered-Friendly.csv"
)

$ErrorActionPreference = "Stop"

Import-Module ExchangeOnlineManagement -ErrorAction SilentlyContinue

if (-not (Get-Command Get-DlpSensitiveInformationType -ErrorAction SilentlyContinue))
{
    Connect-IPPSSession
}

Write-Host "Loading FileDiscovered-Full.csv..."

$Data = Import-Csv $InputFile

Write-Host "Rows loaded:" $Data.Count

Write-Host "Loading Sensitive Information Type definitions..."

$SITLookup = @{}

Get-DlpSensitiveInformationType | ForEach-Object {

    if ($_.Id)
    {
        $SITLookup[$_.Id.ToString()] = $_.Name
    }
}

Write-Host "SIT definitions loaded:" $SITLookup.Count

$OutputRows = foreach ($Row in $Data)
{
    $SITName = $null

    if ($SITLookup.ContainsKey($Row.SIT_ID))
    {
        $SITName = $SITLookup[$Row.SIT_ID]
    }
    else
    {
        $SITName = "Unknown SIT"
    }

    [PSCustomObject]@{
        EventTime      = $Row.EventTime
        FilePath       = $Row.FilePath
        User           = $Row.User
        DeviceName     = $Row.DeviceName

        SIT_Name       = $SITName
        SIT_ID         = $Row.SIT_ID

        SIT_Count      = $Row.SIT_Count
        Confidence     = $Row.Confidence
        ClassifierType = $Row.ClassifierType
    }
}

$OutputRows |
Export-Csv `
    $OutputFile `
    -NoTypeInformation `
    -Encoding UTF8

Write-Host ""
Write-Host "Completed."
Write-Host "Output file:" $OutputFile

Write-Host ""
Write-Host "Sample rows:"
$OutputRows |
Select-Object -First 10 |
Format-Table -AutoSize