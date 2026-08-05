#!/system/bin/sh

MODDIR=${0%/*}
. "$MODDIR/lib.sh"
ensure_data

chmod 755 "$MODDIR"/web/cgi-bin/* 2>/dev/null

PIDFILE="$DATA_DIR/httpd.pid"
WEB_PORT_HEX=E2E0

log INFO "start-web invoked (busybox=${BUSYBOX:-none})"

if [ -r "$PIDFILE" ]; then
  pid=$(sed -n '1p' "$PIDFILE")
  if [ -n "$pid" ] && [ -r "/proc/$pid/cmdline" ]; then
    cmdline=$(tr '\000' ' ' < "/proc/$pid/cmdline")
    case "$cmdline" in
      *httpd*|*httpd_fallback*) log INFO "web server already running (pid=$pid)"; exit 0 ;;
    esac
  fi
  rm -f "$PIDFILE"
fi

start_fallback() {
  log WARN "starting pure-shell fallback web server"
  nohup sh "$MODDIR/httpd_fallback.sh" "$WEB_PORT" "$MODDIR/web" \
    </dev/null >> "$DATA_DIR/httpd.log" 2>&1 &
  printf '%s\n' "$!" > "$PIDFILE"
}

# ---- Attempt 1: busybox httpd (IPv4 bind, default CGI via /cgi-bin/) ----
if [ -n "$BUSYBOX" ] && "$BUSYBOX" httpd --help >/dev/null 2>&1; then
  "$BUSYBOX" setsid "$BUSYBOX" httpd -f -p "0.0.0.0:$WEB_PORT" -h "$MODDIR/web" \
    </dev/null >> "$DATA_DIR/httpd.log" 2>&1 &
  pid=$!
  printf '%s\n' "$pid" > "$PIDFILE"
  sleep 1
  if port_listening_n "$WEB_PORT_HEX"; then
    log OK "web server started (busybox httpd, pid=$pid)"
    exit 0
  fi
  log ERR "busybox httpd started but not listening (pid=$pid), killing and falling back"
  kill "$pid" 2>/dev/null
fi

start_fallback
sleep 1
if port_listening_n "$WEB_PORT_HEX"; then
  log OK "fallback web server listening on port $WEB_PORT"
else
  log ERR "fallback web server also failed to listen"
fi
