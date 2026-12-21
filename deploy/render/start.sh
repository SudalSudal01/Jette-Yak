#!/usr/bin/env bash
set -Eeuo pipefail

release="${JETTE_DEMO_RELEASE:-hold}"

# Verify mode has the same closed public proxy as hold.
if [[ "$release" == hold || "$release" == verify ]]; then
  if [[ -n "${JDBC_PASSWORD:-}" ]]; then
    if timeout 60s java -Xms16m -Xmx96m -XX:+UseSerialGC -XX:ActiveProcessorCount=1 \
        -cp /opt/jette/ojdbc.jar:/opt/jette/smoke OraclePreflight; then
      preflight_ok=1
    else
      status=$?
      echo "JETTE_ORACLE_PREFLIGHT_EXIT status=$status; keeping the demo closed." >&2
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
  if [[ "$release" == hold || "${preflight_ok:-0}" != 1 ]]; then
    exec caddy run --config /tmp/jette-hold.Caddyfile --adapter caddyfile
  fi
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
if [[ "$release" != reviewed && "$release" != verify ]]; then
  echo 'Blocked: review demo isolation and synthetic data before enabling public deployment.' >&2
  exit 1
fi

export JDBC_DRIVER=oracle.jdbc.OracleDriver
export JETTE_PORTFOLIO_DEMO=true
export CATALINA_OPTS="${CATALINA_OPTS:-} -Xms64m -Xmx192m -XX:MaxMetaspaceSize=120m -XX:ReservedCodeCacheSize=48m -XX:ActiveProcessorCount=1 -XX:TieredStopAtLevel=1 -XX:+UseSerialGC -Xss512k"
if [[ "$release" == verify ]]; then
  export JETTE_DEMO_ORIGIN=https://jette-yak-portfolio-demo.onrender.com
fi
catalina.sh run &
backend_pid=$!
if [[ "$release" == verify ]]; then
  proxy_config=/tmp/jette-hold.Caddyfile
else
  proxy_config=/etc/caddy/Caddyfile
fi
caddy run --config "$proxy_config" --adapter caddyfile &
proxy_pid=$!
trap 'kill "$backend_pid" "$proxy_pid" 2>/dev/null || true; wait || true' EXIT
trap 'exit 143' TERM
trap 'exit 130' INT
if [[ "$release" == verify ]]; then
  if timeout 270s java -Xms12m -Xmx40m -XX:+UseSerialGC -XX:TieredStopAtLevel=1 -XX:ActiveProcessorCount=1 \
      -cp /opt/jette/smoke SpringSmoke; then
    :
  else
    status=$?
    echo "JETTE_SPRING_SMOKE_EXIT status=$status; keeping the demo closed." >&2
  fi
fi
wait -n "$backend_pid" "$proxy_pid"
