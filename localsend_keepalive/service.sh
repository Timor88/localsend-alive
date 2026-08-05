#!/system/bin/sh
MODDIR=${0%/*}
. "$MODDIR/lib.sh"

log INFO "module started, MODDIR=$MODDIR"

chmod 755 "$MODDIR"/web/cgi-bin/* 2>/dev/null

while [ "$(getprop sys.boot_completed)" != "1" ]; do
  sleep 2
done
sleep 15

if dumpsys deviceidle whitelist +$PKG >/dev/null 2>&1; then
  log OK "deviceidle whitelist added"
else
  log ERR "deviceidle whitelist failed"
fi

for op in RUN_IN_BACKGROUND RUN_ANY_IN_BACKGROUND; do
  if cmd appops set $PKG $op allow 2>>"$LOG"; then
    log OK "appops $op=allow"
  else
    log ERR "appops $op failed"
  fi
done

nohup sh "$MODDIR/heartbeat.sh" >/dev/null 2>&1 &
log INFO "heartbeat daemon launched, pid=$!"

sleep 2
nohup sh "$MODDIR/start-web.sh" >>"$LOG" 2>&1 &
log INFO "web server launcher spawned"
