param(
    [Parameter(Mandatory=$true, Position=0)]
    [string]$TargetPath
)

if (-not (Test-Path $TargetPath)) {
    Write-Host "Error: Path not found: $TargetPath" -ForegroundColor Red
    exit 1
}

$TargetPath = (Resolve-Path $TargetPath).Path

Write-Host "Scanning folder: $TargetPath" -ForegroundColor Cyan
Write-Host "Please wait..." -ForegroundColor Yellow

$FileCategories = @{
    'Image' = @('.jpg', '.jpeg', '.png', '.gif', '.bmp', '.ico', '.svg', '.webp', '.tiff', '.tif', '.raw', '.heic', '.heif')
    'Document' = @('.doc', '.docx', '.pdf', '.txt', '.xls', '.xlsx', '.ppt', '.pptx', '.odt', '.ods', '.odp', '.rtf', '.csv', '.md', '.xml', '.html', '.htm')
    'Video' = @('.mp4', '.avi', '.mkv', '.mov', '.wmv', '.flv', '.webm', '.m4v', '.mpeg', '.mpg', '.3gp', '.ts')
    'Audio' = @('.mp3', '.wav', '.flac', '.aac', '.ogg', '.wma', '.m4a', '.ape')
    'Archive' = @('.zip', '.rar', '.7z', '.tar', '.gz', '.bz2', '.xz', '.iso')
    'Program' = @('.exe', '.msi', '.bat', '.cmd', '.ps1', '.sh', '.py', '.js', '.ts', '.java', '.cpp', '.c', '.cs', '.go', '.rs')
    'Other' = @()
}

$CategoryStats = @{}
foreach ($Category in $FileCategories.Keys) {
    $CategoryStats[$Category] = @{
        Count = 0
        Size = 0
    }
}

$AllFiles = Get-ChildItem -Path $TargetPath -File -Recurse -ErrorAction SilentlyContinue
$TotalFiles = $AllFiles.Count
$TotalSize = ($AllFiles | Measure-Object -Property Length -Sum).Sum

$FileList = @()

foreach ($File in $AllFiles) {
    $Extension = $File.Extension.ToLower()
    $FileSize = $File.Length
    $FoundCategory = $false
    
    foreach ($Category in $FileCategories.Keys) {
        if ($FileCategories[$Category] -contains $Extension) {
            $CategoryStats[$Category]['Count']++
            $CategoryStats[$Category]['Size'] += $FileSize
            $FoundCategory = $true
            break
        }
    }
    
    if (-not $FoundCategory) {
        $CategoryStats['Other']['Count']++
        $CategoryStats['Other']['Size'] += $FileSize
    }
    
    $FileList += [PSCustomObject]@{
        Name = $File.Name
        Path = $File.FullName
        Size = $FileSize
        Extension = $Extension
    }
}

$Top10Files = $FileList | Sort-Object -Property Size -Descending | Select-Object -First 10

function Format-FileSize {
    param([long]$Size)
    
    if ($Size -ge 1GB) {
        return "{0:N2} GB" -f ($Size / 1GB)
    } elseif ($Size -ge 1MB) {
        return "{0:N2} MB" -f ($Size / 1MB)
    } elseif ($Size -ge 1KB) {
        return "{0:N2} KB" -f ($Size / 1KB)
    } else {
        return "{0} B" -f $Size
    }
}

$ComputerName = $env:COMPUTERNAME
$DateTime = Get-Date -Format "yyyyMMdd_HHmmss"
$DesktopPath = [Environment]::GetFolderPath("Desktop")
$ReportFileName = "FileAnalysis_${ComputerName}_${DateTime}.txt"
$ReportPath = Join-Path $DesktopPath $ReportFileName

$Report = @()
$Report += "=" * 80
$Report += "                    File Analysis Report"
$Report += "=" * 80
$Report += ""
$Report += "Scan Path: $TargetPath"
$Report += "Computer Name: $ComputerName"
$Report += "Scan Time: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
$Report += ""
$Report += "=" * 80
$Report += "                    Summary"
$Report += "=" * 80
$Report += ""
$Report += "Total Files: $TotalFiles"
$Report += "Total Size: $(Format-FileSize $TotalSize)"
$Report += ""

$Report += "=" * 80
$Report += "                    Category Statistics"
$Report += "=" * 80
$Report += ""
$Report += "{0,-12} {1,12} {2,20}" -f "Category", "File Count", "Size"
$Report += "-" * 50

foreach ($Category in @('Image', 'Document', 'Video', 'Audio', 'Archive', 'Program', 'Other')) {
    $Stats = $CategoryStats[$Category]
    if ($Stats['Count'] -gt 0) {
        $SizeStr = Format-FileSize $Stats['Size']
        $Report += "{0,-12} {1,12} {2,20}" -f $Category, $Stats['Count'], $SizeStr
    }
}

$Report += ""
$Report += "=" * 80
$Report += "                 Top 10 Largest Files"
$Report += "=" * 80
$Report += ""

$Rank = 1
foreach ($File in $Top10Files) {
    $Report += "[$Rank] $($File.Name)"
    $Report += "    Path: $($File.Path)"
    $Report += "    Size: $(Format-FileSize $File.Size)"
    $Report += "    Type: $($File.Extension)"
    $Report += ""
    $Rank++
}

$Report += "=" * 80
$Report += "                    End of Report"
$Report += "=" * 80

$Report | Out-File -FilePath $ReportPath -Encoding UTF8

Write-Host ""
Write-Host "Analysis Complete!" -ForegroundColor Green
Write-Host ""
Write-Host "Summary:" -ForegroundColor Cyan
Write-Host "  Total Files: $TotalFiles"
Write-Host "  Total Size: $(Format-FileSize $TotalSize)"
Write-Host ""
Write-Host "Category Statistics:" -ForegroundColor Cyan
foreach ($Category in @('Image', 'Document', 'Video', 'Audio', 'Archive', 'Program', 'Other')) {
    $Stats = $CategoryStats[$Category]
    if ($Stats['Count'] -gt 0) {
        $SizeStr = Format-FileSize $Stats['Size']
        Write-Host "  $Category`: $($Stats['Count']) files, $SizeStr"
    }
}
Write-Host ""
Write-Host "Report saved to: $ReportPath" -ForegroundColor Green
Write-Host ""
