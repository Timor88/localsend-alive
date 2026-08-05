#!/system/bin/sh
MODDIR=${0%/*}
. "$MODDIR/lib.sh"
ensure_data

PIDFILE="$DATA_DIR/httpd.pid"
WEB_PORT=58080
TOKEN_FILE="$DATA_DIR/web.token"

web_running=false
if [ -r "$PIDFILE" ]; then
  pid=$(sed -n '1p' "$PIDFILE")
  [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null && web_running=true
fi

if ! $web_running; then
  log INFO "action: web server not running, starting..."
  "$BUSYBOX" setsid "$BUSYBOX" httpd -f -p "0.0.0.0:$WEB_PORT" -h "$MODDIR/web" \
    </dev/null >> "$DATA_DIR/httpd.log" 2>&1 &
  printf '%s\n' "$!" > "$PIDFILE"
  log OK "action: web server started, pid=$!"
  sleep 1
fi

TOKEN=""
[ -r "$TOKEN_FILE" ] && TOKEN=$(sed -n '1p' "$TOKEN_FILE")

IP="127.0.0.1"
for iface in wlan0 eth0 rmnet_data0; do
  candidate=$(ip addr show "$iface" 2>/dev/null | grep 'inet ' | awk '{print $2}' | cut -d/ -f1)
  if [ -n "$candidate" ] && [ "$candidate" != "127.0.0.1" ]; then
    IP="$candidate"; break
  fi
done

URL="http://${IP}:${WEB_PORT}/#${TOKEN}"

am start -a android.intent.action.VIEW -d "$URL" --user 0 >/dev/null 2>&1
