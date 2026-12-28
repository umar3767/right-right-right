$dev = Join-Path $HOME GameDev
$env:JAVA_HOME = "$dev/Java/jdk-17.0.21.1+2"
$env:ANDROID_HOME = "$dev/Android"
$env:Path = "$env:JAVA_HOME/bin;$dev/Android/build-tools/36.0.0;$dev/Android/platform-tools;$env:Path"
$godot = "$dev/Godot/Godot_v4.8-stable_win64_console.exe"
if ($args[0] -ne '--export-debug') {
    $env:APPDATA = "$PWD/build/profile"
    New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
}
& $godot --path game @args
exit $LASTEXITCODE
