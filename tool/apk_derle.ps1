# Release APK derler ve proje kökündeki dist/ klasörüne kopyalar; -Kur verilirse telefona kurar.
# Uygulamaya artık API anahtarı GÖMÜLMEZ: kullanıcılar kendi OpenRouter hesabıyla giriş yapar.
param([switch]$Kur)
$ErrorActionPreference = 'Stop'
$kok = Split-Path -Parent $PSScriptRoot

Push-Location $kok
try {
    flutter build apk --release --target-platform android-arm64
    if ($LASTEXITCODE -ne 0) { throw "flutter build başarısız ($LASTEXITCODE)" }
} finally { Pop-Location }
$hedefKlasor = Join-Path $kok 'dist'
New-Item -ItemType Directory -Force $hedefKlasor | Out-Null
$hedef = Join-Path $hedefKlasor 'YksAsistani.apk'
Copy-Item (Join-Path $kok 'build\app\outputs\flutter-apk\app-release.apk') $hedef -Force
Write-Host "Hazır: $hedef"
if ($Kur) { adb install -r $hedef }
