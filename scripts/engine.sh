set -eu
base=Godot_v4.8-stable_linux.x86_64
curl -fLsS --retry 3 "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/$base.zip" -o /tmp/engine.zip
echo "df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893  /tmp/engine.zip" | sha256sum -c -
unzip -p /tmp/engine.zip "$base" > /usr/local/bin/godot
chmod 755 /usr/local/bin/godot
rm /tmp/engine.zip
godot --headless --version
