#!/system/bin/sh
DATA_DIR=/data/adb/localsend_keepalive
MODDIR=/data/adb/modules/localsend_keepalive
LOG="$DATA_DIR/localsend_keepalive.log"

echo "========== LocalSend Keepalive Diagnose =========="
echo "time: $(date '+%Y-%m-%d %H:%M:%S')"
echo

echo "--- Magisk ---"
magisk -V 2>&1
magisk -v 2>&1
echo

echo "--- Module installed? ---"
ls -la "$MODDIR" 2>&1 || echo "MODULE NOT INSTALLED at $MODDIR"
echo

echo "--- Busybox candidates ---"
for b in /data/adb/magisk/busybox /data/adb/busybox \
         /sbin/.magisk/busybox/busybox /system/xbin/busybox \
         /system/bin/busybox /vendor/bin/busybox; do
  if [ -x "$b" ]; then
    echo "FOUND: $b"
    "$b" httpd --help 2>&1 | head -3
  else
    echo "missing: $b"
  fi
done
echo "command -v busybox -> $(command -v busybox 2>&1)"
echo "command -v nc -> $(command -v nc 2>&1)"
echo "command -v toybox -> $(command -v toybox 2>&1)"
echo

echo "--- Port 58080 (hex E2E0) ---"
grep -i ':E2E0' /proc/net/tcp /proc/net/tcp6 2>&1 || echo "NOT LISTENING"
echo

echo "--- Web server pidfile ---"
cat "$DATA_DIR/httpd.pid" 2>&1
echo
echo "--- Heartbeat pidfile ---"
cat "$DATA_DIR/heartbeat.pid" 2>&1
echo

echo "--- httpd.log (if any) ---"
cat "$DATA_DIR/httpd.log" 2>&1 || echo "(no httpd.log)"
echo

echo "--- main log (tail 40) ---"
tail -40 "$LOG" 2>&1 || echo "(no main log)"
echo

echo "--- token (first 16 chars) ---"
TOKEN=$(cat "$DATA_DIR/web.token" 2>&1)
echo "${TOKEN:0:16}..." 
echo

echo "--- try start web server manually ---"
sh "$MODDIR/start-web.sh" 2>&1
sleep 2
echo "--- after start, port check ---"
grep -i ':E2E0' /proc/net/tcp /proc/net/tcp6 2>&1 || echo "STILL NOT LISTENING"
echo "--- httpd.log after ---"
cat "$DATA_DIR/httpd.log" 2>&1
echo "--- main log tail after ---"
tail -10 "$LOG" 2>&1
