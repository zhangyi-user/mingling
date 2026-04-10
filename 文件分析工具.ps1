# 文件分析工具
# 功能：扫描文件夹、按类型分类统计、找出最大文件、生成报告

param(
    [Parameter(Mandatory=$true, HelpMessage="请输入要扫描的文件夹路径")]
    [string]$TargetPath,
    
    [Parameter(HelpMessage="是否包含子文件夹")]
    [switch]$IncludeSubfolders = $true
)

# 设置输出编码为UTF-8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

# 文件类型分类定义
$FileCategories = @{
    "Images" = @("*.jpg", "*.jpeg", "*.png", "*.gif", "*.bmp", "*.tiff", "*.webp", "*.svg", "*.ico", "*.raw", "*.psd", "*.ai")
    "Documents" = @("*.doc", "*.docx", "*.pdf", "*.txt", "*.xls", "*.xlsx", "*.ppt", "*.pptx", "*.csv", "*.rtf", "*.odt", "*.ods", "*.odp", "*.md")
    "Videos" = @("*.mp4", "*.avi", "*.mkv", "*.mov", "*.wmv", "*.flv", "*.webm", "*.m4v", "*.mpg", "*.mpeg", "*.3gp", "*.ts")
    "Audio" = @("*.mp3", "*.wav", "*.flac", "*.aac", "*.ogg", "*.wma", "*.m4a", "*.opus", "*.ape")
    "Archives" = @("*.zip", "*.rar", "*.7z", "*.tar", "*.gz", "*.bz2", "*.xz", "*.iso", "*.dmg")
    "Programs" = @("*.exe", "*.msi", "*.bat", "*.cmd", "*.ps1", "*.vbs", "*.js", "*.jar", "*.dll", "*.sys")
    "Code" = @("*.cs", "*.cpp", "*.c", "*.h", "*.hpp", "*.java", "*.py", "*.rb", "*.go", "*.rs", "*.php", "*.html", "*.css", "*.js", "*.ts", "*.json", "*.xml", "*.sql")
    "Databases" = @("*.db", "*.sqlite", "*.mdb", "*.accdb", "*.frm", "*.myd", "*.myi")
}

# 格式化文件大小函数
function Format-FileSize {
    param([long]$Size)
    if ($Size -ge 1TB) { return "{0:N2} TB" -f ($Size / 1TB) }
    elseif ($Size -ge 1GB) { return "{0:N2} GB" -f ($Size / 1GB) }
    elseif ($Size -ge 1MB) { return "{0:N2} MB" -f ($Size / 1MB) }
    elseif ($Size -ge 1KB) { return "{0:N2} KB" -f ($Size / 1KB) }
    else { return "$Size B" }
}

# 获取文件类别
function Get-FileCategory {
    param([string]$Extension)
    $ext = $Extension.ToLower()
    foreach ($category in $FileCategories.Keys) {
        if ($FileCategories[$category] -contains "*$ext") {
            return $category
        }
    }
    return "Others"
}

# 主程序
function Start-FileAnalysis {
    param([string]$Path, [bool]$Recurse)
    
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "         File Analysis Tool v1.0        " -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
    
    # 验证路径
    if (-not (Test-Path -Path $Path)) {
        Write-Error "Error: Path does not exist - $Path"
        exit 1
    }
    
    $resolvedPath = Resolve-Path $Path
    Write-Host "Scan Path: $resolvedPath" -ForegroundColor Yellow
    Write-Host "Include Subfolders: $Recurse" -ForegroundColor Yellow
    Write-Host "Starting scan..." -ForegroundColor Green
    Write-Host ""
    
    # 获取所有文件
    $searchOption = if ($Recurse) { "AllDirectories" } else { "TopDirectoryOnly" }
    $allFiles = Get-ChildItem -Path $Path -File -Recurse:$Recurse -ErrorAction SilentlyContinue
    
    if ($allFiles.Count -eq 0) {
        Write-Warning "No files found"
        exit 0
    }
    
    Write-Host "Found $($allFiles.Count) files" -ForegroundColor Green
    Write-Host ""
    
    # 初始化统计变量
    $totalSize = 0
    $categoryStats = @{}
    $allFileList = @()
    
    # 初始化分类统计
    foreach ($cat in $FileCategories.Keys) {
        $categoryStats[$cat] = @{ Count = 0; Size = 0 }
    }
    $categoryStats["Others"] = @{ Count = 0; Size = 0 }
    
    # 分析每个文件
    foreach ($file in $allFiles) {
        $size = $file.Length
        $totalSize += $size
        $category = Get-FileCategory -Extension $file.Extension
        
        $categoryStats[$category].Count++
        $categoryStats[$category].Size += $size
        
        $allFileList += [PSCustomObject]@{
            Name = $file.Name
            FullPath = $file.FullName
            Size = $size
            SizeFormatted = Format-FileSize -Size $size
            Extension = $file.Extension
            Category = $category
            LastModified = $file.LastWriteTime
        }
    }
    
    # 生成报告内容
    $computerName = $env:COMPUTERNAME
    $dateTime = Get-Date -Format "yyyyMMdd_HHmmss"
    $reportFileName = "FileAnalysis_${computerName}_${dateTime}.txt"
    $desktopPath = [Environment]::GetFolderPath("Desktop")
    $reportPath = Join-Path $desktopPath $reportFileName
    
    # 构建报告内容
    $reportLines = @()
    $reportLines += "=" * 60
    $reportLines += "                    FILE ANALYSIS REPORT"
    $reportLines += "=" * 60
    $reportLines += ""
    $reportLines += "Computer: $computerName"
    $reportLines += "Analysis Time: $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")"
    $reportLines += "Scan Path: $resolvedPath"
    $reportLines += "Include Subfolders: $Recurse"
    $reportLines += ""
    $reportLines += "-" * 60
    $reportLines += "                     SUMMARY"
    $reportLines += "-" * 60
    $reportLines += "Total Files: $($allFiles.Count)"
    $reportLines += "Total Size: $(Format-FileSize -Size $totalSize)"
    $reportLines += ""
    
    # 按类型分类统计
    $reportLines += "-" * 60
    $reportLines += "                  FILE TYPE STATISTICS"
    $reportLines += "-" * 60
    $reportLines += ""
    $reportLines += "{0,-15} {1,10} {2,15}" -f "Type", "Count", "Size"
    $reportLines += "-" * 42
    
    # 按大小排序显示分类
    $sortedCategories = $categoryStats.GetEnumerator() | 
        Where-Object { $_.Value.Count -gt 0 } |
        Sort-Object { $_.Value.Size } -Descending
    
    foreach ($cat in $sortedCategories) {
        $reportLines += "{0,-15} {1,10} {2,15}" -f 
            $cat.Key, 
            $cat.Value.Count, 
            (Format-FileSize -Size $cat.Value.Size)
    }
    
    $reportLines += ""
    $reportLines += "-" * 60
    $reportLines += "              TOP 10 LARGEST FILES"
    $reportLines += "-" * 60
    $reportLines += ""
    $reportLines += "{0,-6} {1,-40} {2,-12} {3,-10}" -f "Rank", "File Name", "Size", "Type"
    $reportLines += "-" * 70
    
    # 获取最大的10个文件
    $top10Files = $allFileList | Sort-Object Size -Descending | Select-Object -First 10
    $rank = 1
    foreach ($file in $top10Files) {
        $fileName = $file.Name
        if ($fileName.Length -gt 38) {
            $fileName = $fileName.Substring(0, 35) + "..."
        }
        $reportLines += "{0,-6} {1,-40} {2,-12} {3,-10}" -f 
            $rank, 
            $fileName, 
            $file.SizeFormatted, 
            $file.Category
        $rank++
    }
    
    $reportLines += ""
    $reportLines += "-" * 60
    $reportLines += "              TOP 10 FILES DETAILS"
    $reportLines += "-" * 60
    $reportLines += ""
    
    $rank = 1
    foreach ($file in $top10Files) {
        $reportLines += "[$rank] $($file.Name)"
        $reportLines += "    Full Path: $($file.FullPath)"
        $reportLines += "    Size: $($file.SizeFormatted) ($($file.Size) bytes)"
        $reportLines += "    Type: $($file.Category)"
        $reportLines += "    Modified: $($file.LastModified)"
        $reportLines += ""
        $rank++
    }
    
    $reportLines += "=" * 60
    $reportLines += "                    END OF REPORT"
    $reportLines += "=" * 60
    
    # 输出报告到文件
    $reportContent = $reportLines -join "`r`n"
    [System.IO.File]::WriteAllText($reportPath, $reportContent, [System.Text.Encoding]::UTF8)
    
    # 同时在控制台显示摘要
    Write-Host "-" * 60 -ForegroundColor Cyan
    Write-Host "                     ANALYSIS SUMMARY" -ForegroundColor Cyan
    Write-Host "-" * 60 -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Total Files: $($allFiles.Count)" -ForegroundColor White
    Write-Host "Total Size: $(Format-FileSize -Size $totalSize)" -ForegroundColor White
    Write-Host ""
    Write-Host "File Type Statistics:" -ForegroundColor Yellow
    Write-Host "{0,-15} {1,10} {2,15}" -f "Type", "Count", "Size" -ForegroundColor Gray
    Write-Host "-" * 42 -ForegroundColor Gray
    
    foreach ($cat in $sortedCategories) {
        Write-Host ("{0,-15} {1,10} {2,15}" -f $cat.Key, $cat.Value.Count, (Format-FileSize -Size $cat.Value.Size)) -ForegroundColor White
    }
    
    Write-Host ""
    Write-Host "Top 10 Largest Files:" -ForegroundColor Yellow
    Write-Host "{0,-6} {1,-35} {2,-12} {3,-10}" -f "Rank", "File Name", "Size", "Type" -ForegroundColor Gray
    Write-Host "-" * 65 -ForegroundColor Gray
    
    $rank = 1
    foreach ($file in $top10Files) {
        $fileName = $file.Name
        if ($fileName.Length -gt 33) {
            $fileName = $fileName.Substring(0, 30) + "..."
        }
        Write-Host ("{0,-6} {1,-35} {2,-12} {3,-10}" -f $rank, $fileName, $file.SizeFormatted, $file.Category) -ForegroundColor White
        $rank++
    }
    
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "Report saved to: $reportPath" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    
    # 打开报告文件
    Start-Process notepad.exe $reportPath
}

# 执行主程序
Start-FileAnalysis -Path $TargetPath -Recurse $IncludeSubfolders
