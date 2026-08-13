param(
    [string]$InputFile = "C:\PurviewReports\FileDiscovered-Friendly.csv",
    [string]$RepositoryFile = "C:\PurviewReports\RepositoryList.csv",
    [string]$OutputFolder = "C:\PurviewReports\RepositoryReports-Friendly"
)

Write-Host "Records loaded: $($Data.Count)" -ForegroundColor Green

$ErrorActionPreference = "Stop"

############################################################
# LOAD REPOSITORY CSV
############################################################

if (-not (Test-Path -LiteralPath $RepositoryFile))
{
    throw "Repository file not found: $RepositoryFile"
}

$Repositories = Import-Csv -LiteralPath $RepositoryFile

if ($Repositories.Count -eq 0)
{
    throw "Repository file contains no data."
}

$RequiredRepoColumns = @(
    "Department",
    "RepositoryPath"
)

$RepoColumns = $Repositories[0].PSObject.Properties.Name

$MissingRepoColumns = $RequiredRepoColumns |
Where-Object { $_ -notin $RepoColumns }

if ($MissingRepoColumns.Count -gt 0)
{
    throw "Repository CSV missing columns: $($MissingRepoColumns -join ', ')"
}

############################################################
# VALIDATE INPUT
############################################################

if (-not (Test-Path -LiteralPath $InputFile))
{
    throw "Input file not found: $InputFile"
}

if (-not (Test-Path -LiteralPath $OutputFolder))
{
    New-Item `
        -Path $OutputFolder `
        -ItemType Directory `
        -Force | Out-Null
}

Write-Host "Loading friendly scanner data..." -ForegroundColor Cyan

$Data = @(
    Import-Csv -LiteralPath $InputFile
)

Write-Host "Records loaded: $($Data.Count)" -ForegroundColor Green

if ($Data.Count -eq 0)
{
    throw "The input CSV contains no data."
}

############################################################
# VALIDATE REQUIRED COLUMNS
############################################################

$RequiredColumns = @(
    "EventTime",
    "FilePath",
    "User",
    "DeviceName",
    "SIT_Name",
    "SIT_ID",
    "SIT_Count",
    "Confidence",
    "ClassifierType"
)

$AvailableColumns = @(
    $Data[0].PSObject.Properties.Name
)

$MissingColumns = @(
    $RequiredColumns | Where-Object {
        $_ -notin $AvailableColumns
    }
)

if ($MissingColumns.Count -gt 0)
{
    throw "Missing required CSV columns: $($MissingColumns -join ', ')"
}


############################################################
# CREATE REPOSITORY REPORTS AND SUMMARY
############################################################

$RepositorySummary = foreach ($Repository in $Repositories)
{
    $Department = $Repository.Department
    $RepositoryPath = $Repository.RepositoryPath

    if ($Repository.PSObject.Properties.Name -contains "Owner")
    {
        $Owner = $Repository.Owner
    }
    else
    {
        $Owner = ""
    }

    Write-Host "Processing repository: $Department" -ForegroundColor Cyan

    $RepositoryPathPattern = "$RepositoryPath*"

    $RepoData = @(
        $Data | Where-Object {
            $_.FilePath -like $RepositoryPathPattern
        }
    )

    $RepositoryOutputFile = Join-Path `
        -Path $OutputFolder `
        -ChildPath "$Department.csv"

    if ($RepoData.Count -gt 0)
    {
        $RepoData |
            Sort-Object FilePath, SIT_Name, Confidence |
            Export-Csv `
                -LiteralPath $RepositoryOutputFile `
                -NoTypeInformation `
                -Encoding UTF8
    }
    else
    {
        $Data |
            Select-Object -First 0 |
            Export-Csv `
                -LiteralPath $RepositoryOutputFile `
                -NoTypeInformation `
                -Encoding UTF8
    }

    $UniqueFiles = @(
        $RepoData |
            Where-Object {
                -not [string]::IsNullOrWhiteSpace($_.FilePath)
            } |
            Select-Object -ExpandProperty FilePath -Unique
    ).Count

    $TotalSITMatches = 0

    if ($RepoData.Count -gt 0)
    {
        $TotalSITMatches = (
            $RepoData |
                Measure-Object `
                    -Property SIT_Count `
                    -Sum
        ).Sum
    }

    $TopSIT = ""

    if ($RepoData.Count -gt 0)
    {
        $TopSITResult = $RepoData |
            Where-Object {
                -not [string]::IsNullOrWhiteSpace($_.SIT_Name)
            } |
            Group-Object SIT_Name |
            ForEach-Object {
                [PSCustomObject]@{
                    SIT_Name = $_.Name
                    Matches  = (
                        $_.Group |
                            Measure-Object `
                                -Property SIT_Count `
                                -Sum
                    ).Sum
                }
            } |
            Sort-Object Matches -Descending |
            Select-Object -First 1

        if ($null -ne $TopSITResult)
        {
            $TopSIT = $TopSITResult.SIT_Name
        }
    }

    [PSCustomObject]@{
        Department      = $Department
        RepositoryPath  = $RepositoryPath
        Owner           = $Owner
        Rows            = $RepoData.Count
        UniqueFiles     = $UniqueFiles
        TotalSITMatches = $TotalSITMatches
        TopSIT          = $TopSIT
        OutputFile      = $RepositoryOutputFile
    }
}

$RepositorySummaryFile = Join-Path `
    -Path $OutputFolder `
    -ChildPath "RepositorySummary.csv"

$RepositorySummary |
    Export-Csv `
        -LiteralPath $RepositorySummaryFile `
        -NoTypeInformation `
        -Encoding UTF8

############################################################
# TOP SENSITIVE FILES
############################################################

Write-Host "Creating Top Sensitive Files report..." `
    -ForegroundColor Cyan

$TopFiles = $Data |
    Where-Object {
        -not [string]::IsNullOrWhiteSpace($_.FilePath)
    } |
    Group-Object FilePath |
    ForEach-Object {
        $FileRows = @($_.Group)

        $UniqueSITNames = @(
            $FileRows |
                Where-Object {
                    -not [string]::IsNullOrWhiteSpace($_.SIT_Name)
                } |
                Select-Object -ExpandProperty SIT_Name -Unique
        )

        [PSCustomObject]@{
            FilePath        = $_.Name
            TotalSITMatches = (
                $FileRows |
                    Measure-Object `
                        -Property SIT_Count `
                        -Sum
            ).Sum
            UniqueSITTypes  = $UniqueSITNames.Count
            SITNames        = $UniqueSITNames -join "; "
            User            = (
                $FileRows |
                    Select-Object -ExpandProperty User -Unique
            ) -join "; "
            DeviceName      = (
                $FileRows |
                    Select-Object -ExpandProperty DeviceName -Unique
            ) -join "; "
        }
    }

$TopSensitiveFilesOutput = Join-Path `
    -Path $OutputFolder `
    -ChildPath "TopSensitiveFiles.csv"

$TopFiles |
    Sort-Object TotalSITMatches -Descending |
    Export-Csv `
        -LiteralPath $TopSensitiveFilesOutput `
        -NoTypeInformation `
        -Encoding UTF8

############################################################
# TOP SENSITIVE INFORMATION TYPES
############################################################

Write-Host "Creating Top Sensitive Information Types report..." `
    -ForegroundColor Cyan

$TopSITs = $Data |
    Where-Object {
        -not [string]::IsNullOrWhiteSpace($_.SIT_Name)
    } |
    Group-Object SIT_Name |
    ForEach-Object {
        $SITRows = @($_.Group)

        [PSCustomObject]@{
            SIT_Name     = $_.Name
            SIT_ID       = (
                $SITRows |
                    Select-Object -ExpandProperty SIT_ID -Unique
            ) -join "; "
            TotalMatches = (
                $SITRows |
                    Measure-Object `
                        -Property SIT_Count `
                        -Sum
            ).Sum
            UniqueFiles  = @(
                $SITRows |
                    Select-Object -ExpandProperty FilePath -Unique
            ).Count
            Rows         = $SITRows.Count
        }
    }

$TopSensitiveInfoTypesOutput = Join-Path `
    -Path $OutputFolder `
    -ChildPath "TopSensitiveInfoTypes.csv"

$TopSITs |
    Sort-Object TotalMatches -Descending |
    Export-Csv `
        -LiteralPath $TopSensitiveInfoTypesOutput `
        -NoTypeInformation `
        -Encoding UTF8

############################################################
# REPOSITORY-SPECIFIC SIT SUMMARIES
############################################################

Write-Host "Creating repository SIT summaries..." `
    -ForegroundColor Cyan

foreach ($Repository in $Repositories)
{
    $RepositoryPathPattern = "$RepositoryPath*"

    $RepoData = @(
        $Data | Where-Object {
            $_.FilePath -like $RepositoryPathPattern
        }
    )

    $RepoSITSummary = $RepoData |
        Where-Object {
            -not [string]::IsNullOrWhiteSpace($_.SIT_Name)
        } |
        Group-Object SIT_Name |
        ForEach-Object {
            $SITRows = @($_.Group)

            [PSCustomObject]@{
                Repository   = $Repository.Name
                SIT_Name     = $_.Name
                SIT_ID       = (
                    $SITRows |
                        Select-Object -ExpandProperty SIT_ID -Unique
                ) -join "; "
                TotalMatches = (
                    $SITRows |
                        Measure-Object `
                            -Property SIT_Count `
                            -Sum
                ).Sum
                UniqueFiles  = @(
                    $SITRows |
                        Select-Object -ExpandProperty FilePath -Unique
                ).Count
                Rows         = $SITRows.Count
            }
        }

    $RepoSITSummaryOutput = Join-Path `
    -Path $OutputFolder `
    -ChildPath "$Department-SITSummary.csv"

    if ($null -ne $RepoSITSummary)
    {
        $RepoSITSummary |
            Sort-Object TotalMatches -Descending |
            Export-Csv `
                -LiteralPath $RepoSITSummaryOutput `
                -NoTypeInformation `
                -Encoding UTF8
    }
    else
    {
        [PSCustomObject]@{
            Repository   = ""
            SIT_Name     = ""
            SIT_ID       = ""
            TotalMatches = ""
            UniqueFiles  = ""
            Rows         = ""
        } |
            Select-Object -First 0 |
            Export-Csv `
                -LiteralPath $RepoSITSummaryOutput `
                -NoTypeInformation `
                -Encoding UTF8
    }
}

############################################################
# UNMATCHED RECORDS
############################################################

Write-Host "Checking for unmatched repository records..." `
    -ForegroundColor Cyan

$UnmatchedRecords = @(
    $Data | Where-Object {
        $CurrentPath = $_.FilePath
        $Matched = $false

        foreach ($Repository in $Repositories)
        {
            $RepositoryPathPattern = "$($Repository.Path)*"

            if ($CurrentPath -like $RepositoryPathPattern)
            {
                $Matched = $true
                break
            }
        }

        -not $Matched
    }
)

$UnmatchedOutputFile = Join-Path `
    -Path $OutputFolder `
    -ChildPath "UnmatchedRecords.csv"

if ($UnmatchedRecords.Count -gt 0)
{
    $UnmatchedRecords |
        Sort-Object FilePath |
        Export-Csv `
            -LiteralPath $UnmatchedOutputFile `
            -NoTypeInformation `
            -Encoding UTF8
}
else
{
    $Data |
        Select-Object -First 0 |
        Export-Csv `
            -LiteralPath $UnmatchedOutputFile `
            -NoTypeInformation `
            -Encoding UTF8
}

############################################################
# COMPLETION MESSAGE
############################################################

Write-Host ""
Write-Host "====================================" `
    -ForegroundColor Green
Write-Host "Friendly Reports Created" `
    -ForegroundColor Green
Write-Host "====================================" `
    -ForegroundColor Green
Write-Host "RepositorySummary.csv"
Write-Host "TopSensitiveFiles.csv"
Write-Host "TopSensitiveInfoTypes.csv"
Write-Host "Quarantine.csv"
Write-Host "TestFiles.csv"
Write-Host "Quarantine-SITSummary.csv"
Write-Host "TestFiles-SITSummary.csv"
Write-Host "UnmatchedRecords.csv"
Write-Host "====================================" `
    -ForegroundColor Green
Write-Host "Output folder: $OutputFolder"