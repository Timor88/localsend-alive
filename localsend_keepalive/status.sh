#!/system/bin/sh
PKG=org.localsend.localsend_app
DATA_DIR=/data/adb/localsend_keepalive
LOG="$DATA_DIR/localsend_keepalive.log"
PIDFILE="$DATA_DIR/heartbeat.pid"
WEB_PIDFILE="$DATA_DIR/httpd.pid"
WEB_PORT=58080

echo "=== LocalSend Keepalive Status ==="
echo "Time: $(date '+%Y-%m-%d %H:%M:%S')"
echo

echo "[Port 53317]"
grep -qi ':D045 ' /proc/net/tcp /proc/net/tcp6 2>/dev/null \
  && echo "  LISTENING" || echo "  NOT listening"
echo

echo "[Heartbeat Daemon]"
if [ -f "$PIDFILE" ]; then
  PID=$(cat "$PIDFILE")
  kill -0 "$PID" 2>/dev/null && echo "  pid=$PID (running)" || echo "  pid=$PID (stale)"
else
  echo "  NOT running"
fi
echo

echo "[Web Server :$WEB_PORT]"
if [ -f "$WEB_PIDFILE" ]; then
  PID=$(cat "$WEB_PIDFILE")
  kill -0 "$PID" 2>/dev/null && echo "  pid=$PID (running)" || echo "  pid=$PID (stale)"
else
  echo "  NOT running"
fi
echo

echo "[App process]"
APP_PID=$(pidof $PKG)
if [ -n "$APP_PID" ]; then
  echo "  pid=$APP_PID"
else
  echo "  NOT running"
fi
echo

echo "[Doze whitelist]"
dumpsys deviceidle whitelist 2>/dev/null | grep -q localsend \
  && echo "  +$PKG (whitelisted)" || echo "  NOT whitelisted"
echo

echo "[AppOps]"
for op in RUN_IN_BACKGROUND RUN_ANY_IN_BACKGROUND; do
  RESULT=$(cmd appops get $PKG $op 2>/dev/null)
  printf "  %-30s %s\n" "$op" "$RESULT"
done
echo

echo "[Schedule]"
SCHED_CFG="$DATA_DIR/schedule.conf"
if [ -f "$SCHED_CFG" ]; then
  cat "$SCHED_CFG" | while IFS='=' read -r k v; do
    printf "  %-25s %s\n" "$k" "$v"
  done
  enabled=$(grep '^SCHEDULE_ENABLED=' "$SCHED_CFG" | cut -d= -f2)
  start=$(grep '^SCHEDULE_START=' "$SCHED_CFG" | cut -d= -f2)
  end=$(grep '^SCHEDULE_END=' "$SCHED_CFG" | cut -d= -f2)
  if [ "$enabled" = "true" ] && [ -n "$start" ] && [ -n "$end" ]; then
    now=$(date +%H:%M)
    if [ "$start" \< "$end" ]; then
      [ "$now" \> "$start" ] && [ "$now" \< "$end" ] && active=true || active=false
    else
      { [ "$now" \> "$start" ] || [ "$now" \< "$end" ]; } && active=true || active=false
    fi
    $active && echo "  Status: ACTIVE (inside window)" || echo "  Status: INACTIVE (outside window)"
  fi
else
  echo "  (not configured)"
fi
echo

echo "[Web Token]"
TOKEN_FILE="$DATA_DIR/web.token"
if [ -f "$TOKEN_FILE" ]; then
  echo "  $(cat "$TOKEN_FILE")"
  echo "  Access: http://<device-ip>:$WEB_PORT/#<token>"
else
  echo "  (not generated)"
fi
echo

echo "[Recent log (last 20 lines)]"
if [ -f "$LOG" ]; then
  tail -20 "$LOG" | sed 's/^/  /'
else
  echo "  (no log file)"
fi
