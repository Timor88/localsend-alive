#!/system/bin/sh
. /data/adb/modules/localsend_keepalive/lib.sh

ACT=${PKG}/.MainActivity
PORT_HEX=D045
INTERVAL=60
PIDFILE="$DATA_DIR/heartbeat.pid"
SCHED_CFG="$DATA_DIR/schedule.conf"

check_schedule() {
  [ ! -f "$SCHED_CFG" ] && return 0
  local enabled=$(grep '^SCHEDULE_ENABLED=' "$SCHED_CFG" | cut -d= -f2)
  [ "$enabled" != "true" ] && return 0
  local start=$(grep '^SCHEDULE_START=' "$SCHED_CFG" | cut -d= -f2)
  local end=$(grep '^SCHEDULE_END=' "$SCHED_CFG" | cut -d= -f2)
  [ -z "$start" ] || [ -z "$end" ] && return 0
  local now=$(date +%H:%M)
  if [ "$start" \< "$end" ]; then
    [ "$now" \> "$start" ] && [ "$now" \< "$end" ] && return 0
  else
    { [ "$now" \> "$start" ] || [ "$now" \< "$end" ]; } && return 0
  fi
  return 1
}

cleanup() {
  rm -f "$PIDFILE"
  log INFO "heartbeat daemon stopped"
  exit 0
}

trap cleanup SIGTERM SIGINT SIGHUP

echo $$ > "$PIDFILE"
log INFO "heartbeat start, interval=${INTERVAL}s, port=53317(0x${PORT_HEX})"

prev=false
port_listening && prev=true

while true; do
  if check_schedule; then
    if port_listening; then
      if [ "$prev" = false ]; then
        log OK "port 53317 listening again"
        prev=true
      fi
    else
      if [ "$prev" = true ]; then
        log WARN "port 53317 not listening, restarting app"
        prev=false
      fi
      if am start -n "$ACT" >/dev/null 2>&1; then
        log OK "am start triggered"
      else
        log ERR "am start failed"
      fi
    fi
  fi
  sleep "$INTERVAL"
done
