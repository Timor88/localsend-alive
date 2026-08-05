#!/system/bin/sh

. /data/adb/modules/localsend_keepalive/lib.sh

send_json_header() {
  printf 'Content-Type: application/json; charset=utf-8\r\nCache-Control: no-store\r\n\r\n'
}

send_text_header() {
  printf 'Content-Type: text/plain; charset=utf-8\r\nCache-Control: no-store\r\n\r\n'
}

fail_json() {
  printf 'Status: %s\r\n' "$1"
  send_json_header
  printf '{"ok":false,"error":"%s"}\n' "$2"
  exit 0
}

require_auth() {
  local expected
  expected=$(sed -n '1p' "$DATA_DIR/web.token")
  [ -n "$expected" ] || fail_json '500 Internal Server Error' 'token_missing'
  [ "$HTTP_X_KA_TOKEN" = "$expected" ] || fail_json '403 Forbidden' 'forbidden'
}

decode_form_value() {
  "$BUSYBOX" httpd -d "$1"
}

read_request_body() {
  local len=${CONTENT_LENGTH:-0}
  is_uint "$len" || fail_json '400 Bad Request' 'invalid_length'
  [ "$len" -le 131072 ] || fail_json '413 Payload Too Large' 'request_too_large'
  "$BUSYBOX" dd bs=1 count="$len" 2>/dev/null
}
