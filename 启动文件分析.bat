@echo off
chcp 65001 >nul
echo ========================================
echo        文件分析工具启动器
echo ========================================
echo.
echo 请输入要扫描的文件夹路径 (直接回车扫描当前目录):
set /p folder=

if "%folder%"=="" (
    powershell.exe -ExecutionPolicy Bypass -File "%~dp0FileAnalyzer.ps1"
) else (
    powershell.exe -ExecutionPolicy Bypass -File "%~dp0FileAnalyzer.ps1" -Path "%folder%"
)

echo.
echo 按任意键退出...
pause >nul
