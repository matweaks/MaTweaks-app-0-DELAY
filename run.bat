@echo off
:: 0DELAY Gaming Optimizer - Launcher
:: Auto-elevates to admin and runs the app

setlocal enabledelayedexpansion
set "ROOT=%~dp0"

:: Check for admin privileges
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo ============================================
    echo   0DELAY - Requesting Administrator Rights
    echo ============================================
    echo.
    powershell -Command "Start-Process -FilePath '%~f0' -Verb RunAs -WorkingDirectory '%~dp0'"
    exit /b
)

echo ============================================
echo   0DELAY v2 - Gaming Ultra-Fluid Optimizer
echo   Fortnite Edition
echo ============================================
echo.

:: Build and launch C# WPF app
set "EXE=%ROOT%src\0delay\bin\Release\net8.0-windows\0delay.exe"
if not exist "%EXE%" (
    echo [*] Building 0DELAY v2...
    dotnet publish "%ROOT%src\0delay\0delay.csproj" -c Release -o "%ROOT%src\0delay\bin\Release\net8.0-windows" >nul 2>&1
)

if exist "%EXE%" (
    echo [*] Launching 0DELAY v2...
    start "" "%EXE%"
    exit /b
)

echo [ERROR] Build failed. Run: dotnet build src\0delay\0delay.csproj
pause
