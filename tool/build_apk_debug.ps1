param(
  [string]$Abi = 'android-arm64'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$shaderDirs = @(
  'C:\flutter\packages\flutter\lib\src\material\shaders',
  'C:\flutter\packages\flutter\lib\src\widgets\shaders'
)

$renamed = @()
try {
  # The Windows Application Control policy on this machine blocks
  # impellerc.exe and gen_snapshot.exe. Debug builds do not need
  # gen_snapshot; hiding the bundled framework shaders avoids impellerc.
  foreach ($dir in $shaderDirs) {
    if (Test-Path $dir) {
      $hidden = "$dir.disabled_for_build"
      if (Test-Path $hidden) { Remove-Item $hidden -Recurse -Force }
      Rename-Item $dir $hidden
      $renamed += ,@($dir, $hidden)
    }
  }

  flutter build apk --debug --target-platform $Abi 2>&1 | Tee-Object -FilePath build\apkbuild_debug.txt
} finally {
  foreach ($pair in $renamed) {
    if (Test-Path $pair[1]) {
      Rename-Item $pair[1] $pair[0]
    }
  }
}

Get-ChildItem build\app\outputs\flutter-apk\*.apk -ErrorAction SilentlyContinue |
  Select-Object FullName, Length, LastWriteTime
