$ErrorActionPreference = "Stop"
if ((Get-Content RELEASE_VERSION) -ne "v0.4.0-rc3") { throw "Version mismatch" }
$dev = "$HOME/GameDev"
$env:JAVA_HOME = "$dev/Java/jdk-17.0.21.1+2"
$env:ANDROID_HOME = "$dev/Android"
$env:Path = "$env:JAVA_HOME/bin;$dev/Android/build-tools/36.1.0;$env:Path"
$godot = "$dev/Godot/Godot_v4.8-stable_win64_console.exe"
$apk = "$PWD/build/RightRightRight.apk"
New-Item -ItemType Directory -Force "$PWD/build" | Out-Null
$templates = "$env:APPDATA/Godot/export_templates/4.8.stable"
$env:APPDATA = "$PWD/build/export-profile"
$profileDir = "$env:APPDATA/Godot"
$target = "$profileDir/export_templates/4.8.stable"
New-Item -ItemType Directory -Force $target | Out-Null
foreach ($name in "android_debug.apk","android_release.apk") {
    if (!(Test-Path "$target/$name")) { Copy-Item "$templates/$name" $target }
}
$key = "$profileDir/rrr-debug.keystore"
if (!(Test-Path $key)) {
    & keytool.exe -genkeypair -keystore $key -storepass android -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
    if ($LASTEXITCODE) { throw "Development key failed" }
}
$config = @"
[gd_resource type="EditorSettings" format=3]
[resource]
export/android/java_sdk_path = "$env:JAVA_HOME"
export/android/android_sdk_path = "$env:ANDROID_HOME"
export/android/debug_keystore = "$key"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
"@
[IO.File]::WriteAllText("$profileDir/editor_settings-4.8.tres",$config.Replace('\','/'))
& $godot --headless --path game --import
if ($LASTEXITCODE) { throw "Texture import failed" }
& $godot --headless --path game --script ../scripts/bake.gd
if ($LASTEXITCODE) { throw "Asset bake failed" }
& $godot --headless --path game --import
if ($LASTEXITCODE) { throw "Import failed" }
& $godot --headless --path game --export-debug Android $apk
if ($LASTEXITCODE) { throw "Export failed" }
$signature = & apksigner.bat verify --verbose --print-certs $apk
if ($LASTEXITCODE) { throw "Signature failed" }
$signature
foreach ($scheme in "v2","v3") {
    if (!($signature -match "^Verified using $scheme scheme .*: true$")) { throw "Missing $scheme signature" }
}
$info = & aapt.exe dump badging $apk
$info | Select-String 'package:|uses-permission:|native-code|sdkVersion|targetSdkVersion'
if ($info -notcontains "native-code: 'arm64-v8a'") { throw "ABI mismatch" }
if (!($info -like "package: name='games.rrr.right.preview040rc3' versionCode='9' versionName='0.4.0-rc3'*") -or $info -notcontains "sdkVersion:'24'" -or $info -notcontains "targetSdkVersion:'36'") { throw "Package mismatch" }
$actual = $info | Where-Object { $_ -match "^uses-permission:" } | Sort-Object
if (Compare-Object @("uses-permission: name='android.permission.INTERNET'", "uses-permission: name='android.permission.VIBRATE'") $actual) { throw "Permission mismatch" }
$hash = (Get-FileHash $apk -Algorithm SHA256).Hash.ToLowerInvariant()
"$hash  RightRightRight.apk" | Set-Content build/SHA256SUMS -Encoding ascii
Write-Output $hash
$desktop = "$PWD/build/RightRightRight.exe"
foreach ($name in "windows_release_x86_64.exe","windows_release_x86_64_console.exe") {
    if (!(Test-Path "$target/$name")) { Copy-Item "$templates/$name" $target }
}
& $godot --headless --path game --export-release Windows $desktop
if ($LASTEXITCODE -or !(Test-Path $desktop)) { throw "Windows export failed" }
$binary = [IO.BinaryReader]::new([IO.File]::OpenRead($desktop))
try {
    if (($binary.ReadUInt16() -ne 0x5a4d)) { throw "Missing MZ header" }
    $binary.BaseStream.Position = $binary.BaseStream.Length - 4
    if (($binary.ReadUInt32() -ne 0x43504447)) { throw "Missing GDPC footer" }
} finally { $binary.Dispose() }
$hash = (Get-FileHash $desktop -Algorithm SHA256).Hash.ToLowerInvariant()
"$hash  RightRightRight.exe" | Add-Content build/SHA256SUMS -Encoding ascii
Write-Output $hash
