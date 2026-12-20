param(
  [Parameter(Mandatory = $true)]
  [string]$ApiBaseUrl,

  [string]$AppEnv = "staging",
  [string]$AppName = "Aashrya Hub",
  [switch]$EnableFcm,
  [switch]$BuildAab,
  [switch]$StrictSigning
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  Write-Error "Flutter SDK (>= 3.24) is not installed on PATH. Install Flutter and Android SDK, or run the GitHub Actions 'Aashrya Hub Mobile CI' workflow."
}

if (-not $ApiBaseUrl.StartsWith("https://")) {
  Write-Error "Release build requires an HTTPS API_BASE_URL (got '$ApiBaseUrl'). Never bake localhost or unverified cleartext URLs into a release package."
}

$mobileRoot = Split-Path -Parent $PSScriptRoot
Set-Location $mobileRoot

$fcmFlag = if ($EnableFcm) { "true" } else { "false" }

Write-Host "Running flutter pub get..."
flutter pub get
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Running flutter analyze..."
flutter analyze
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Running flutter test..."
flutter test
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if ($StrictSigning) {
  $keyProps = Join-Path $mobileRoot "android\key.properties"
  if (-not (Test-Path $keyProps)) {
    Write-Error "StrictSigning requested, but $keyProps does not exist. Copy android\key.properties.example and configure your release keystore."
  }
  $env:ANDROID_STRICT_SIGNING = "true"
}

if ($BuildAab) {
  Write-Host "Building Play Store AAB for $ApiBaseUrl ..."
  flutter build appbundle --release `
    --dart-define="APP_NAME=$AppName" `
    --dart-define="APP_ENV=$AppEnv" `
    --dart-define="API_BASE_URL=$ApiBaseUrl" `
    --dart-define="ENABLE_FCM=$fcmFlag"
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  $aabPath = Join-Path $mobileRoot "build\app\outputs\bundle\release\app-release.aab"
  Write-Host "AAB built successfully: $aabPath"
} else {
  Write-Host "Building release APK for $ApiBaseUrl ..."
  flutter build apk --release `
    --dart-define="APP_NAME=$AppName" `
    --dart-define="APP_ENV=$AppEnv" `
    --dart-define="API_BASE_URL=$ApiBaseUrl" `
    --dart-define="ENABLE_FCM=$fcmFlag"
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  $apkPath = Join-Path $mobileRoot "build\app\outputs\flutter-apk\app-release.apk"
  Write-Host "APK built successfully: $apkPath"
  Write-Host "Install via USB debugging: adb install -r `"$apkPath`""
}
