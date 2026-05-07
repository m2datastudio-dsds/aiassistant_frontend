$ErrorActionPreference = "Stop"

$androidSdk = "C:\Users\Asus\AppData\Local\Android\Sdk"
$androidUserHome = "C:\Users\Asus\.android"

$env:ANDROID_HOME = $androidSdk
$env:ANDROID_SDK_ROOT = $androidSdk
$env:ANDROID_USER_HOME = $androidUserHome
$env:ANDROID_EMULATOR_HOME = $androidUserHome
$env:ANDROID_AVD_HOME = Join-Path $androidUserHome "avd"

flutter run
