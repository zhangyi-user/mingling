@echo off
chcp 65001 >nul
title File Analysis Tool
color 0A

echo ========================================
echo       File Analysis Tool v1.0
echo ========================================
echo.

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

powershell -ExecutionPolicy Bypass -NoProfile -File "%~dp0FileAnalyzer.ps1" -TargetPath "%targetPath%"

echo.
pause
