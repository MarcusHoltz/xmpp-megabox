#!/bin/sh
set -eu
: "${DOMAIN:?DOMAIN not set}" "${SERVER_IP:?SERVER_IP not set}"
[ -n "${TURN_PRIVATE_IP:-}" ] || { echo "run.sh: TURN_PRIVATE_IP empty: start coturn with make up" >&2; exit 1; }
cert=/turn-certs/cert.pem
until [ -s "$cert" ] && [ -s /turn-secret/secret ]; do
	echo "run.sh: waiting for the cert (make certs) and the secret (make up)"
	sleep 10
done

turnserver -c /coturn/turnserver.conf --realm="$DOMAIN" \
	--static-auth-secret="$(cat /turn-secret/secret)" \
	--listening-ip="$TURN_PRIVATE_IP" --relay-ip="$TURN_PRIVATE_IP" \
	--external-ip="$SERVER_IP/$TURN_PRIVATE_IP" &
pid=$!
trap 'kill "$pid"; wait "$pid"; exit 0' TERM INT

sum() { md5sum < "$cert"; }
last=$(sum)
while kill -0 "$pid" 2>/dev/null; do
	sleep 60 & wait $! || true
	now=$(sum)
	[ "$now" = "$last" ] && continue
	last=$now
	kill -USR2 "$pid" && echo "run.sh: new cert, coturn reloads it (SIGUSR2)"
done
wait "$pid"
