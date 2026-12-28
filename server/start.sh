set -eu
sed "s/PORT_NUMBER/${PORT:-8080}/g" server/nginx.conf > /tmp/road.conf
nginx -c /tmp/road.conf
exec godot --headless --path game --script ../server/main.gd
