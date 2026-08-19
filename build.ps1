#==============================================================================
# VOID SURVIVOR - Automated Build Script for Windows (EXE & ZIP)
#==============================================================================

$ErrorActionPreference = "Stop"

$ProjectDir = $PSScriptRoot
if (-not $ProjectDir) { $ProjectDir = Get-Location }

$DistDir = Join-Path $ProjectDir "dist"
$BuildDir = Join-Path $DistDir "void-survivor-windows-x64"
$LovePath = "C:\Program Files\LOVE"

if (-not (Test-Path (Join-Path $LovePath "love.exe"))) {
    $LoveCmd = Get-Command love -ErrorAction SilentlyContinue
    if ($LoveCmd) {
        $LovePath = Split-Path $LoveCmd.Source
    } else {
        Write-Error "LÖVE2D installation not found in 'C:\Program Files\LOVE' or system PATH."
        exit 1
    }
}

Write-Host ">>> Using LÖVE from: $LovePath" -ForegroundColor Cyan

# 1. Clean and prepare dist directory
if (Test-Path $DistDir) {
    Remove-Item $DistDir -Recurse -Force
}
New-Item -ItemType Directory -Path $BuildDir -Force | Out-Null

# 2. Package game files into .love
Write-Host ">>> Packaging .love archive..." -ForegroundColor Cyan
$LoveFile = Join-Path $DistDir "void-survivor.love"
$ZipTemp = Join-Path $DistDir "temp.zip"

$LuaFiles = Get-ChildItem -Path $ProjectDir -Filter "*.lua" | ForEach-Object { $_.FullName }
Compress-Archive -Path $LuaFiles -DestinationPath $ZipTemp -Force
Rename-Item -Path $ZipTemp -NewName "void-survivor.love"

# 3. Fuse love.exe + void-survivor.love = void-survivor.exe
Write-Host ">>> Fusing executable (void-survivor.exe)..." -ForegroundColor Cyan
$TargetExe = Join-Path $BuildDir "void-survivor.exe"
$LoveExe = Join-Path $LovePath "love.exe"

& cmd.exe /c "copy /b `"$LoveExe`" + `"$LoveFile`" `"$TargetExe`"" | Out-Null

# 4. Copy required DLLs and License
Write-Host ">>> Copying required DLLs..." -ForegroundColor Cyan
$Dlls = @("love.dll", "lua51.dll", "mpg123.dll", "msvcp120.dll", "msvcr120.dll", "OpenAL32.dll", "SDL2.dll", "license.txt")
foreach ($file in $Dlls) {
    $src = Join-Path $LovePath $file
    if (Test-Path $src) {
        Copy-Item -Path $src -Destination $BuildDir
    }
}

# Copy README to build folder
if (Test-Path (Join-Path $ProjectDir "README.md")) {
    Copy-Item -Path (Join-Path $ProjectDir "README.md") -Destination $BuildDir
}

# 5. Create final ZIP package for release
Write-Host ">>> Creating Release ZIP..." -ForegroundColor Cyan
$FinalZip = Join-Path $DistDir "void-survivor-windows-x64.zip"
Compress-Archive -Path "$BuildDir\*" -DestinationPath $FinalZip -Force

Write-Host "`n========================================================" -ForegroundColor Green
Write-Host " BUILD SUCCESSFUL!" -ForegroundColor Green
Write-Host " Standalone folder : $BuildDir" -ForegroundColor Yellow
Write-Host " Release ZIP       : $FinalZip" -ForegroundColor Yellow
Write-Host " Universal .love   : $LoveFile" -ForegroundColor Yellow
Write-Host "========================================================`n" -ForegroundColor Green
