@echo off
setlocal EnableDelayedExpansion
rem ------------------------------------------------------------------
rem  Build script for Frost's Gen 5 Editor (.NET Framework 4.8 WinForms)
rem  Usage:  build.bat [Release|Debug]      (default: Release)
rem  Output: bin\<Config>\FrostsGen5Editor.exe
rem ------------------------------------------------------------------

cd /d "%~dp0"

set "CONFIG=%~1"
if "%CONFIG%"=="" set "CONFIG=Release"

set "PROJECT=FrostsGen5Editor.csproj"
rem The csproj references packages via ..\packages, so restore them there.
set "PKGDIR=%~dp0..\packages"

rem ---- Locate MSBuild through vswhere -------------------------------
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%VSWHERE%" (
    echo [ERROR] vswhere.exe not found. Install Visual Studio 2022 or the
    echo         "Build Tools for Visual Studio" with the ".NET desktop build tools"
    echo         workload and the .NET Framework 4.8 targeting pack.
    exit /b 1
)

set "MSBUILD="
for /f "usebackq delims=" %%i in (`"%VSWHERE%" -latest -products * -requires Microsoft.Component.MSBuild -find MSBuild\**\Bin\MSBuild.exe`) do set "MSBUILD=%%i"
if not defined MSBUILD (
    echo [ERROR] MSBuild.exe not found. Install the ".NET desktop development"
    echo         workload ^(or Build Tools^) from the Visual Studio Installer.
    exit /b 1
)
echo Using MSBuild: %MSBUILD%

rem ---- Locate or download nuget.exe ---------------------------------
set "NUGET="
where nuget >nul 2>nul && set "NUGET=nuget"
if not defined NUGET (
    if not exist "%~dp0tools\nuget.exe" (
        echo Downloading nuget.exe ...
        if not exist "%~dp0tools" mkdir "%~dp0tools"
        powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -Uri https://dist.nuget.org/win-x86-commandline/latest/nuget.exe -OutFile '%~dp0tools\nuget.exe'"
        if errorlevel 1 (
            echo [ERROR] Could not download nuget.exe. Download it manually from
            echo         https://www.nuget.org/downloads and put it in "%~dp0tools\".
            exit /b 1
        )
    )
    set "NUGET=%~dp0tools\nuget.exe"
)

rem ---- Restore packages ---------------------------------------------
echo Restoring NuGet packages to "%PKGDIR%" ...
"%NUGET%" restore "%~dp0packages.config" -PackagesDirectory "%PKGDIR%" -NonInteractive
if errorlevel 1 (
    echo [ERROR] NuGet restore failed.
    exit /b 1
)

rem ---- Build ---------------------------------------------------------
echo Building %PROJECT% ^(%CONFIG%^) ...
"%MSBUILD%" "%PROJECT%" /t:Rebuild /p:Configuration=%CONFIG% /p:Platform=AnyCPU /m /v:minimal /nologo
if errorlevel 1 (
    echo.
    echo [ERROR] Build failed. See the errors above.
    exit /b 1
)

echo.
echo Build succeeded: "%~dp0bin\%CONFIG%\FrostsGen5Editor.exe"
endlocal
exit /b 0
