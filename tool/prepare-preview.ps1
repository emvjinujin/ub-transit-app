$ErrorActionPreference = 'Stop'
$projectDirectory = Split-Path -Parent $PSScriptRoot
$previewDirectory = Join-Path $projectDirectory '.preview\source'

# A separate source directory keeps an editor's background pub-get from
# changing the package configuration during compilation.
New-Item -ItemType Directory -Path $previewDirectory -Force | Out-Null
foreach ($folder in @('lib', 'web')) {
    $sourceDirectory = Join-Path $projectDirectory $folder
    $destinationDirectory = Join-Path $previewDirectory $folder
    New-Item -ItemType Directory -Path $destinationDirectory -Force | Out-Null
    Get-ChildItem -LiteralPath $sourceDirectory -Force | Copy-Item -Destination $destinationDirectory -Recurse -Force
}
foreach ($file in @('pubspec.yaml', 'pubspec.lock', 'analysis_options.yaml', '.metadata')) {
    $sourceFile = Join-Path $projectDirectory $file
    if (Test-Path -LiteralPath $sourceFile) {
        Copy-Item -LiteralPath $sourceFile -Destination (Join-Path $previewDirectory $file) -Force
    }
}

Push-Location $previewDirectory
try {
    Write-Host 'Preparing the new UB Transit app. The first build may take a few minutes.'
    & flutter pub get
    if ($LASTEXITCODE -ne 0) { throw 'Flutter dependencies could not be prepared.' }
    & flutter build web --release
    if ($LASTEXITCODE -ne 0) { throw 'The Flutter web build failed. See the message above.' }
    Write-Host 'Build complete. Starting the Wi-Fi preview...'
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
} finally {
    Pop-Location
}
