param([string] $OutputDirectory = "$PSScriptRoot/../build")

$ErrorActionPreference = "Stop"
if ((Get-Content RELEASE_VERSION) -ne "v0.4.0-rc4") { throw "Version mismatch" }
$dev = "$HOME/GameDev"
$env:JAVA_HOME = "$dev/Java/jdk-17.0.21.1+2"
$env:ANDROID_HOME = "$dev/Android"
$env:Path = "$env:JAVA_HOME/bin;$dev/Android/build-tools/36.1.0;$env:Path"
$godot = "$dev/Godot/Godot_v4.8-stable_win64_console.exe"
New-Item -ItemType Directory -Force "$PWD/build" | Out-Null
$output = (New-Item -ItemType Directory -Force $OutputDirectory).FullName
$attempt = (New-Item -ItemType Directory "$output/package-$([guid]::NewGuid())").FullName
$apk = "$attempt/RightRightRight.apk"
$templates = "$env:APPDATA/Godot/export_templates/4.8.stable"
$env:APPDATA = "$PWD/build/export-profile"
$env:LOCALAPPDATA = "$PWD/build/export-profile/local"
New-Item -ItemType Directory -Force $env:LOCALAPPDATA | Out-Null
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

function Invoke-GodotStep($Name, $Arguments, $Marker) {
    $stdout = "$attempt/$Name.log"
    $stderr = "$attempt/$Name.err.log"
    $command = @('--headless', '--path', 'game') + $Arguments
    $process = Start-Process $godot -ArgumentList $command -WindowStyle Hidden -Wait -PassThru `
        -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $lines = Get-Content $stdout, $stderr | ForEach-Object { $_ -replace '\x1b\[[0-9;]*m', '' }
    # Windows sandbox may deny the system CA store. Import/bake/export read local files.
    $diagnostics = $lines | Where-Object {
        $_ -match '(^\s*(?:ERROR:|FAIL\b)|SCRIPT ERROR|Parse Error)' -and
        $_ -ne 'ERROR: Failed to read the root certificate store.'
    }
    if ($process.ExitCode -ne 0 -or $diagnostics -or !($lines -match $Marker)) {
        $diagnostics | Write-Output
        throw "$Name failed or lacked a completion marker. See $stdout and $stderr"
    }
    Write-Output "$Name completed ($stdout)"
}

Invoke-GodotStep 'textures' @('--import') '\[ DONE \]\s+first_scan_filesystem$'
Invoke-GodotStep 'bake' @('--script', '../scripts/bake.gd') '^Baked original surfaces, nine effects and three radio tracks$'
Invoke-GodotStep 'import' @('--import') '\[ DONE \]\s+first_scan_filesystem$'
Invoke-GodotStep 'android' @('--export-debug', 'Android', ('"' + $apk + '"')) '\[ DONE \]\s+export$'
if (!(Test-Path -LiteralPath $apk -PathType Leaf)) { throw "Android export missing" }
$signature = & apksigner.bat verify --verbose --print-certs $apk
if ($LASTEXITCODE) { throw "Signature failed" }
$signature | Set-Content "$attempt/signature.log" -Encoding utf8
$signature
foreach ($scheme in "v2","v3") {
    if (!($signature -match "^Verified using $scheme scheme .*: true$")) { throw "Missing $scheme signature" }
}
$info = & aapt.exe dump badging $apk
if ($LASTEXITCODE) { throw "Could not read APK manifest" }
$info | Set-Content "$attempt/manifest.log" -Encoding utf8
$info | Select-String 'package:|uses-permission:|native-code|sdkVersion|targetSdkVersion'
if ($info -notcontains "native-code: 'arm64-v8a'") { throw "ABI mismatch" }
if (!($info -like "package: name='games.rrr.right.preview040rc4' versionCode='10' versionName='0.4.0-rc4'*") -or $info -notcontains "sdkVersion:'24'" -or $info -notcontains "targetSdkVersion:'36'") { throw "Package mismatch" }
$actual = $info | Where-Object { $_ -match "^uses-permission:" } | Sort-Object
if (Compare-Object @("uses-permission: name='android.permission.INTERNET'", "uses-permission: name='android.permission.VIBRATE'") $actual) { throw "Permission mismatch" }
$desktop = "$attempt/RightRightRight.exe"
foreach ($name in "windows_release_x86_64.exe","windows_release_x86_64_console.exe") {
    if (!(Test-Path "$target/$name")) { Copy-Item "$templates/$name" $target }
}
Invoke-GodotStep 'windows' @('--export-release', 'Windows', ('"' + $desktop + '"')) '\[ DONE \]\s+savepack$'
if (!(Test-Path -LiteralPath $desktop -PathType Leaf)) { throw "Windows export missing" }
$binary = [IO.BinaryReader]::new([IO.File]::OpenRead($desktop))
try {
    if (($binary.ReadUInt16() -ne 0x5a4d)) { throw "Missing MZ header" }
    $binary.BaseStream.Position = 0x3c
    $binary.BaseStream.Position = $binary.ReadUInt32()
    if ($binary.ReadUInt32() -ne 0x4550 -or $binary.ReadUInt16() -ne 0x8664) { throw "Windows x64 PE expected" }
    $binary.BaseStream.Position = $binary.BaseStream.Length - 4
    if (($binary.ReadUInt32() -ne 0x43504447)) { throw "Missing GDPC footer" }
} finally { $binary.Dispose() }
$sums = foreach ($artifact in $apk, $desktop) {
    $hash = (Get-FileHash -LiteralPath $artifact -Algorithm SHA256).Hash.ToLowerInvariant()
    "$hash  $([IO.Path]::GetFileName($artifact))"
    Copy-Item -LiteralPath $artifact -Destination $output -Force
}
$sums | Set-Content "$output/SHA256SUMS" -Encoding ascii
$sums
