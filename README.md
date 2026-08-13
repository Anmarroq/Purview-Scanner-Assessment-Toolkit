# Purview Scanner Assessment Toolkit

Automates Microsoft Purview Information Protection Scanner reporting using Activity Explorer data.

The toolkit exports scanner-discovered files, translates Sensitive Information Type (SIT) GUIDs into friendly names, and generates repository and department-based reporting for customer assessments.

---

## Components

| Script | Purpose |
|----------|----------|
| Invoke-PurviewScannerAssessment.ps1 | Customer-facing launcher |
| Export-ScannerFileDiscovered.ps1 | Exports Activity Explorer File Discovered events |
| Add-SITNames.ps1 | Converts SIT GUIDs into friendly names |
| Split-ScannerResults-Friendly.ps1 | Creates department and summary reports |

---

## Folder Structure

Create:

```text
C:\PurviewReports
```

Copy the following files into the folder:

```text
Invoke-PurviewScannerAssessment.ps1

Export-ScannerFileDiscovered.ps1

Add-SITNames.ps1

Split-ScannerResults-Friendly.ps1

RepositoryList.csv
```

---

## Prerequisites

### PowerShell Modules

```powershell
Install-Module ExchangeOnlineManagement
```

### Permissions

The user running the scripts must be able to:

- Connect to Security and Compliance PowerShell
- Run Export-ActivityExplorerData
- Run Get-DlpSensitiveInformationType
- Access Activity Explorer

---

## Repository List

Create:

```text
RepositoryList.csv
```

Example:

```csv
Department,RepositoryPath,Owner
Finance,\\FS01\Finance,Jane Smith
HR,\\FS01\HR,Bob Jones
Legal,\\FS02\Legal,Sarah White
```

| Column | Required | Description |
|----------|----------|----------|
| Department | Yes | Department name and report filename |
| RepositoryPath | Yes | Repository path used for matching |
| Owner | No | Business owner |

---

## Running the Toolkit

Open PowerShell:

```powershell
cd C:\PurviewReports
```

Run:

```powershell
.\Invoke-PurviewScannerAssessment.ps1
```

The toolkit automatically:

1. Exports Activity Explorer data
2. Expands scanner-discovered SIT matches
3. Converts SIT GUIDs to friendly names
4. Generates department-based reports

---

## Generated Output

```text
C:\PurviewReports
│
├── FileDiscovered-Full.csv
├── FileDiscovered-Friendly.csv
│
└── RepositoryReports-Friendly
```

### Department Reports

```text
Finance.csv

Finance-SITSummary.csv

HR.csv

HR-SITSummary.csv
```

### Summary Reports

```text
RepositorySummary.csv

TopSensitiveFiles.csv

TopSensitiveInfoTypes.csv

UnmatchedRecords.csv
```

---

## Report Descriptions

### RepositorySummary.csv

Summary statistics for each department:

- Repository Path
- Unique Files
- SIT Matches
- Top Sensitive Information Type

### TopSensitiveFiles.csv

Files ranked by total sensitive data matches.

### TopSensitiveInfoTypes.csv

Sensitive Information Types ranked by total matches.

### UnmatchedRecords.csv

Files that did not match a RepositoryPath value.

---

## Notes

- Activity Explorer exports are limited to the previous 30 days.
- The scripts use a rolling lookback window.
- Department values drive report filenames.
- Review UnmatchedRecords.csv after every assessment.
- Friendly SIT names are preserved alongside original GUID values.

---

## Example Outputs

```text
Finance.csv

Finance-SITSummary.csv

RepositorySummary.csv

TopSensitiveFiles.csv

TopSensitiveInfoTypes.csv
```

---

## Version

Current Release: v1.0
