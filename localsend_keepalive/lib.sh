#!/system/bin/sh

MODDIR=${MODDIR:-/data/adb/modules/localsend_keepalive}
DATA_DIR=/data/adb/localsend_keepalive
PKG=org.localsend.localsend_app
LOG="$DATA_DIR/localsend_keepalive.log"
MAX_BYTES=1048576
WEB_PORT=58080

find_busybox() {
  for b in /data/adb/magisk/busybox /data/adb/busybox \
           /sbin/.magisk/busybox/busybox /system/xbin/busybox \
           /system/bin/busybox /vendor/bin/busybox; do
    [ -x "$b" ] && { printf '%s\n' "$b"; return 0; }
  done
  command -v busybox 2>/dev/null
  return 1
}

BUSYBOX=$(find_busybox)

ensure_data() {
  mkdir -p "$DATA_DIR"
  if [ ! -s "$DATA_DIR/web.token" ]; then
    if [ -n "$BUSYBOX" ]; then
      "$BUSYBOX" od -An -N24 -tx1 /dev/urandom 2>/dev/null | tr -d ' \r\n' > "$DATA_DIR/web.token"
    fi
    if [ ! -s "$DATA_DIR/web.token" ]; then
      od -An -N24 -tx1 /dev/urandom 2>/dev/null | tr -d ' \r\n' > "$DATA_DIR/web.token"
    fi
    [ -s "$DATA_DIR/web.token" ] || printf '%s%s\n' "$(date +%s)" "$$" > "$DATA_DIR/web.token"
  fi
  chmod 0600 "$DATA_DIR/web.token" 2>/dev/null || true
}

log() {
  [ -f "$LOG" ] && [ "$(stat -c %s "$LOG" 2>/dev/null)" -gt $MAX_BYTES ] && mv "$LOG" "$LOG.old"
  echo "$(date '+%Y-%m-%d %H:%M:%S') [$1] $2" >> "$LOG"
}

port_listening() {
  grep -qi ':D045 ' /proc/net/tcp /proc/net/tcp6 2>/dev/null
}

port_listening_n() {
  local port_hex=$1
  grep -qi ":${port_hex} " /proc/net/tcp /proc/net/tcp6 2>/dev/null
}

is_uint() {
  case "$1" in ''|*[!0-9]*) return 1 ;; esac
  return 0
}

read_file_value() {
  local file="$1" default="$2"
  if [ -r "$file" ]; then
    sed -n '1p' "$file"
  else
    printf '%s\n' "$default"
  fi
}
