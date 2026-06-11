# ============================================
# NetboxVPN - Build Script
# همه fix های لازم برای این سیستم داخل این اسکریپته
# اجرا: روی فایل راست‌کلیک > Run with PowerShell
#   یا در ترمینال:  .\build-apk.ps1
#   برای نسخه release:  .\build-apk.ps1 -Release
# ============================================
param([switch]$Release)

# --- FIX 1: مسیر temp کوتاه (حل مشکل loopback/AF_UNIX در Java) ---
$env:TEMP = "C:\Temp"
$env:TMP  = "C:\Temp"
New-Item -ItemType Directory -Force -Path "C:\Temp" | Out-Null

# --- FIX 2: IPv6 برای همه JVM ها (مسیر IPv4 استارلینک به CDN گوگل خرابه/404) ---
$env:JAVA_TOOL_OPTIONS = "-Djava.net.preferIPv6Addresses=true"

# --- Java و Flutter mirror ---
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
$env:FLUTTER_STORAGE_BASE_URL = "https://storage.flutter-io.cn"

Set-Location $PSScriptRoot

$flutter = "C:\flutter\bin\flutter.bat"

if ($Release) {
    Write-Host "Building RELEASE APK (split per ABI)..." -ForegroundColor Cyan
    & $flutter build apk --release --no-pub --split-per-abi
    $outDir = "build\app\outputs\flutter-apk"
} else {
    Write-Host "Building DEBUG APK..." -ForegroundColor Cyan
    & $flutter build apk --debug --no-pub
    $outDir = "build\app\outputs\flutter-apk"
}

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n=== BUILD SUCCESS ===" -ForegroundColor Green
    Get-ChildItem "$PSScriptRoot\$outDir\*.apk" | ForEach-Object {
        Write-Host ("  {0}  ({1} MB)" -f $_.Name, [math]::Round($_.Length/1MB,1)) -ForegroundColor Green
    }
} else {
    Write-Host "`n=== BUILD FAILED (exit $LASTEXITCODE) ===" -ForegroundColor Red
}
