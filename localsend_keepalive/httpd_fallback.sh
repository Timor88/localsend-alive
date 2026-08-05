#!/system/bin/sh
# Pure-shell HTTP server fallback. No busybox httpd required.
# Usage: httpd_fallback.sh <port> <web_root>

PORT=$1
WEB_ROOT=$2
DATA_DIR=/data/adb/localsend_keepalive
TMP_DIR=/data/local/tmp
REQ_FIFO=$TMP_DIR/ls_http_req
RES_FIFO=$TMP_DIR/ls_http_res

NC_CMD=""
if command -v nc >/dev/null 2>&1; then NC_CMD="nc"; fi
if [ -z "$NC_CMD" ] && command -v toybox >/dev/null 2>&1; then NC_CMD="toybox nc"; fi
if [ -z "$NC_CMD" ] && [ -x /data/adb/busybox ]; then NC_CMD="/data/adb/busybox nc"; fi
[ -z "$NC_CMD" ] && exit 1

MKFIFO_CMD=""
if command -v mkfifo >/dev/null 2>&1; then MKFIFO_CMD="mkfifo"; fi
if [ -z "$MKFIFO_CMD" ] && command -v toybox >/dev/null 2>&1; then MKFIFO_CMD="toybox mkfifo"; fi
[ -z "$MKFIFO_CMD" ] && MKFIFO_CMD="/data/adb/busybox mkfifo"

rm -f "$REQ_FIFO" "$RES_FIFO"
$MKFIFO_CMD "$REQ_FIFO" 2>/dev/null || exit 1
$MKFIFO_CMD "$RES_FIFO" 2>/dev/null || exit 1

handle_request() {
  IFS= read -r request_line || return 1
  method=$(printf '%s' "$request_line" | cut -d' ' -f1)
  path=$(printf '%s' "$request_line" | cut -d' ' -f2)

  content_length=0
  req_token=""
  while IFS= read -r line; do
    line=$(printf '%s' "$line" | tr -d '\r')
    [ -z "$line" ] && break
    key=${line%%:*}
    val=${line#*:}
    val=$(printf '%s' "$val" | sed 's/^[[:space:]]*//')
    case "$key" in
      [Cc]ontent-[Ll]ength) content_length=$(printf '%s' "$val" | tr -cd '0-9') ;;
      [Xx]-[Kk][Aa]-[Tt]oken) req_token=$(printf '%s' "$val" | tr -d '\r') ;;
    esac
  done

  query=$(printf '%s' "$path" | cut -d'?' -f2-)
  clean=$(printf '%s' "$path" | cut -d'?' -f1)

  export HTTP_X_KA_TOKEN="$req_token"
  export REQUEST_METHOD="$method"
  export QUERY_STRING="$query"
  export CONTENT_LENGTH="$content_length"

  case "$clean" in
    /cgi-bin/status|/cgi-bin/action|/cgi-bin/schedule|/cgi-bin/log)
      cgi="$WEB_ROOT$clean"
      [ -f "$cgi" ] || { printf 'HTTP/1.0 404 Not Found\r\nContent-Type: text/plain\r\n\r\n404\n'; return 0; }
      if [ "$method" = "POST" ]; then
        dd bs=1 count="$content_length" 2>/dev/null | sh "$cgi"
      else
        sh "$cgi" </dev/null
      fi
      ;;
    /|/index.html)
      printf 'HTTP/1.0 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nCache-Control: no-store\r\n\r\n'
      cat "$WEB_ROOT/index.html"
      ;;
    *)
      printf 'HTTP/1.0 404 Not Found\r\nContent-Type: text/plain\r\n\r\n404 Not Found\n'
      ;;
  esac
  return 0
}

while true; do
  handle_request < "$REQ_FIFO" > "$RES_FIFO" &
  cat "$RES_FIFO" | $NC_CMD -l -p "$PORT" | cat > "$REQ_FIFO"
  wait 2>/dev/null
done
