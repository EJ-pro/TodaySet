# Run once from the repo root:
#   powershell -ExecutionPolicy Bypass -File .\setup.ps1
# Creates pubspec.yaml and the android/ and ios/ folders around the
# existing lib/ and test/ code. Existing files are NOT overwritten.

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  Write-Host "flutter was not found on PATH."
  Write-Host "Add the Flutter bin folder (for example C:\src\flutter\bin) to PATH, reopen the terminal, and run this again."
  exit 1
}

flutter --version
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

flutter create . --project-name todayset --org com.ejpro --platforms android,ios
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

flutter pub get
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

flutter analyze
flutter test
