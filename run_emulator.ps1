$ErrorActionPreference = "Stop"

$androidSdk = "C:\Users\Asus\AppData\Local\Android\Sdk"
$androidUserHome = "C:\Users\Asus\.android"
$avdName = "Pixel_5"

$env:ANDROID_HOME = $androidSdk
$env:ANDROID_SDK_ROOT = $androidSdk
$env:ANDROID_USER_HOME = $androidUserHome
$env:ANDROID_EMULATOR_HOME = $androidUserHome
$env:ANDROID_AVD_HOME = Join-Path $androidUserHome "avd"

$emulator = Join-Path $androidSdk "emulator\emulator.exe"

if (!(Test-Path $emulator)) {
  throw "Android emulator not found at $emulator"
}

if (!(Test-Path (Join-Path $env:ANDROID_AVD_HOME "$avdName.ini"))) {
  throw "AVD '$avdName' not found in $env:ANDROID_AVD_HOME"
}

& $emulator -avd $avdName -no-snapshot-load
