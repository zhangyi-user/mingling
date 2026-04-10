# File Analyzer Tool
param(
    [string]$Path = (Get-Location).Path
)

$ErrorActionPreference = "SilentlyContinue"

function Get-FileCategory {
    param([string]$Extension)
    $ext = $Extension.ToLower()
    
    $imageExts = @(".jpg", ".jpeg", ".png", ".gif", ".bmp", ".tiff", ".svg", ".webp", ".ico", ".heic")
    $documentExts = @(".doc", ".docx", ".pdf", ".txt", ".xls", ".xlsx", ".ppt", ".pptx", ".csv", ".rtf", ".odt", ".ods", ".odp")
    $videoExts = @(".mp4", ".avi", ".mkv", ".mov", ".wmv", ".flv", ".webm", ".m4v", ".mpeg", ".mpg")
    $audioExts = @(".mp3", ".wav", ".flac", ".aac", ".ogg", ".wma", ".m4a")
    $archiveExts = @(".zip", ".rar", ".7z", ".tar", ".gz", ".bz2", ".iso", ".cab")
    $programExts = @(".exe", ".dll", ".msi", ".bat", ".cmd", ".ps1", ".py", ".js", ".html", ".css", ".java", ".cpp", ".c")
    
    if ($imageExts -contains $ext) { return "Image" }
    elseif ($documentExts -contains $ext) { return "Document" }
    elseif ($videoExts -contains $ext) { return "Video" }
    elseif ($audioExts -contains $ext) { return "Audio" }
    elseif ($archiveExts -contains $ext) { return "Archive" }
    elseif ($programExts -contains $ext) { return "Program/Code" }
    else { return "Other" }
}

function Format-FileSize {
    param([long]$Bytes)
    $sizes = @("B", "KB", "MB", "GB", "TB")
    $i = 0
    $size = [double]$Bytes
    while ($size -ge 1024 -and $i -lt $sizes.Count - 1) {
        $size = $size / 1024
        $i++
    }
    return "{0:N2} {1}" -f $size, $sizes[$i]
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "         File Analyzer Tool" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Scanning: $Path" -ForegroundColor Yellow
Write-Host ""

$files = Get-ChildItem -Path $Path -File -Recurse
$totalFiles = $files.Count
$totalSize = ($files | Measure-Object -Property Length -Sum).Sum

Write-Host "Scan Complete!" -ForegroundColor Green
Write-Host "Total Files: $totalFiles" -ForegroundColor White
Write-Host "Total Size: $(Format-FileSize $totalSize)" -ForegroundColor White
Write-Host ""

$categories = @{}
foreach ($file in $files) {
    $category = Get-FileCategory $file.Extension
    if (-not $categories.ContainsKey($category)) {
        $categories[$category] = @{ Count = 0; Size = 0 }
    }
    $categories[$category].Count++
    $categories[$category].Size += $file.Length
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "       File Category Statistics" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

foreach ($cat in $categories.Keys | Sort-Object) {
    $info = $categories[$cat]
    $percentage = [math]::Round(($info.Count / $totalFiles) * 100, 1)
    Write-Host ("{0,-15}: {1,5} files ({2,5}%)  -  {3,12}" -f $cat, $info.Count, $percentage, (Format-FileSize $info.Size)) -ForegroundColor White
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "       Top 10 Largest Files" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$topFiles = $files | Sort-Object Length -Descending | Select-Object -First 10
$index = 1
foreach ($file in $topFiles) {
    Write-Host ("{0,2}. {1}" -f $index, (Format-FileSize $file.Length)) -ForegroundColor Yellow
    Write-Host ("    $($file.FullName)") -ForegroundColor Gray
    $index++
}

$computerName = $env:COMPUTERNAME
$dateTime = Get-Date -Format "yyyyMMdd_HHmmss"
$desktopPath = [Environment]::GetFolderPath("Desktop")
$reportFileName = "FileAnalysis_${computerName}_${dateTime}.txt"
$reportPath = Join-Path $desktopPath $reportFileName

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "       Generating Report" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$reportContent = @()
$reportContent += "File Analysis Report"
$reportContent += "=" * 50
$reportContent += "Computer Name: $computerName"
$reportContent += "Analysis Time: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
$reportContent += "Analysis Path: $Path"
$reportContent += ""
$reportContent += "Total Files: $totalFiles"
$reportContent += "Total Size: $(Format-FileSize $totalSize)"
$reportContent += ""
$reportContent += "File Category Statistics"
$reportContent += "-" * 50

foreach ($cat in $categories.Keys | Sort-Object) {
    $info = $categories[$cat]
    $percentage = [math]::Round(($info.Count / $totalFiles) * 100, 1)
    $reportContent += ("{0,-15}: {1,5} files ({2,5}%)  -  {3,12}" -f $cat, $info.Count, $percentage, (Format-FileSize $info.Size))
}

$reportContent += ""
$reportContent += "Top 10 Largest Files"
$reportContent += "-" * 50

$index = 1
foreach ($file in $topFiles) {
    $reportContent += ("{0,2}. {1}" -f $index, (Format-FileSize $file.Length))
    $reportContent += ("    $($file.FullName)")
    $reportContent += ""
    $index++
}

$reportContent | Out-File -FilePath $reportPath -Encoding Default

Write-Host "Report Generated: $reportPath" -ForegroundColor Green
Write-Host ""
Write-Host "Analysis Complete!" -ForegroundColor Green
