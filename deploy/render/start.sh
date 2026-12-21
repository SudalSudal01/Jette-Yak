#!/usr/bin/env bash
set -Eeuo pipefail

# Build and verify hosting while the app stays private. No DB or frontend starts.
if [[ "${JETTE_DEMO_RELEASE:-hold}" == hold ]]; then
  if [[ -n "${JDBC_PASSWORD:-}" ]]; then
    if ! timeout 25s java -cp /opt/jette/ojdbc.jar /opt/jette/OraclePreflight.java; then
      echo 'Oracle preflight did not pass; keeping the demo closed.' >&2
    fi
  fi
  cat >/tmp/jette-hold.Caddyfile <<'CADDY'
{
  auto_https off
  admin off
}
:{$PORT} {
  header X-Robots-Tag "noindex, nofollow"
  respond /healthz "ok" 200
  respond "Portfolio demo is not open yet." 503
}
CADDY
  exec caddy run --config /tmp/jette-hold.Caddyfile --adapter caddyfile
fi

# No defaults are allowed for a connection to a real database.
: "${JDBC_URL:?demo JDBC_URL required}"
: "${JDBC_USERNAME:?demo JDBC_USERNAME required}"
: "${JDBC_PASSWORD:?demo JDBC_PASSWORD required}"
case "${JDBC_USERNAME^^}" in
  JETTE_DEMO) ;;
  *) echo 'The deployment requires the dedicated JETTE_DEMO schema.' >&2; exit 1 ;;
esac
case "$JDBC_URL" in
  jdbc:oracle:thin:@*) ;;
  *) echo 'The deployment requires an Oracle JDBC connection.' >&2; exit 1 ;;
esac
if [[ "${JETTE_DEMO_RELEASE:-}" != reviewed ]]; then
  echo 'Blocked: review demo isolation and synthetic data before enabling public deployment.' >&2
  exit 1
fi

export JDBC_DRIVER=oracle.jdbc.OracleDriver
export JETTE_PORTFOLIO_DEMO=true
export CATALINA_OPTS="${CATALINA_OPTS:-} -Xms64m -Xmx192m -XX:MaxMetaspaceSize=120m -XX:ReservedCodeCacheSize=48m -XX:ActiveProcessorCount=1 -XX:+UseSerialGC -Xss512k"
catalina.sh run &
backend_pid=$!
caddy run --config /etc/caddy/Caddyfile --adapter caddyfile &
proxy_pid=$!
trap 'kill "$backend_pid" "$proxy_pid" 2>/dev/null || true; wait || true' EXIT
trap 'exit 143' TERM
trap 'exit 130' INT
wait -n "$backend_pid" "$proxy_pid"
