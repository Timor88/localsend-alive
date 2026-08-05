#!/system/bin/sh
# Magisk install script. $MODPATH is exported by Magisk.
chmod 755 "$MODPATH" 2>/dev/null

for f in \
  "$MODPATH"/action.sh "$MODPATH"/cgi-lib.sh "$MODPATH"/diagnose.sh \
  "$MODPATH"/heartbeat.sh "$MODPATH"/httpd_fallback.sh "$MODPATH"/lib.sh \
  "$MODPATH"/service.sh "$MODPATH"/start-web.sh "$MODPATH"/status.sh \
  "$MODPATH"/web/cgi-bin/status "$MODPATH"/web/cgi-bin/action \
  "$MODPATH"/web/cgi-bin/schedule "$MODPATH"/web/cgi-bin/log; do
  chmod 755 "$f"
done
