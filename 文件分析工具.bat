@echo off
chcp 65001 >nul
title File Analysis Tool
color 0A

echo ========================================
echo       File Analysis Tool v1.0
echo ========================================
echo.

:: Check if folder was dragged
if "%~1"=="" (
    echo Please drag and drop a folder onto this batch file
    echo Or press any key to enter path manually...
    echo.
    pause >nul
    
    cls
    echo ========================================
    echo       File Analysis Tool v1.0
echo ========================================
    echo.
    set /p targetPath="Enter folder path to scan: "
) else (
    set "targetPath=%~1"
)

:: Verify path
if not exist "%targetPath%" (
    echo.
    echo Error: Path does not exist!
    pause
    exit /b 1
)

echo.
echo Starting analysis...
echo Target: %targetPath%
echo.

:: Execute PowerShell script
powershell -ExecutionPolicy Bypass -NoProfile -File "%~dp0文件分析工具.ps1" -TargetPath "%targetPath%"

echo.
pause
