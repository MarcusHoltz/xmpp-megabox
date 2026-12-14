#!/bin/sh
set -eu
: "${DOMAIN:?DOMAIN not set}"
signup=
[ "${SIGNUP:-}" = gated ] && signup="join.$DOMAIN"
turns=
case ",${CERT_PROFILES:-}," in *,calls,*) turns="turns.$DOMAIN" ;; esac
social=
case ",${CERT_PROFILES:-}," in *,social,*) social=1 ;; esac
set -- "${1:-}" -d "$DOMAIN" -d "conference.$DOMAIN" -d "upload.$DOMAIN" ${signup:+-d "$signup"} \
	${turns:+-d "$turns"} ${social:+-d "pubsub.$DOMAIN" -d "comments.$DOMAIN" -d "social.$DOMAIN"} \
	--force-cert-domains
if echo "$DOMAIN" | grep -Eqx '[0-9]{1,3}(\.[0-9]{1,3}){3}'; then
	set -- "$1" -d "$DOMAIN" --profile shortlived --force-cert-domains
fi
case "${CERTS:-}" in dns:?*)
	export LEGO_DNS="${CERTS#dns:}"
	unset LEGO_TLS
	;;
esac

case "$1" in
once)
	shift
	flock "$LEGO_PATH/.lock" lego run "$@" --no-random-sleep
	cert-hook.sh
	;;
loop)
	shift
	while :; do
		flock "$LEGO_PATH/.lock" lego run "$@" --deploy-hook /usr/local/bin/cert-hook.sh \
			|| echo "renew.sh: lego failed, next try in 12 hours" >&2
		sleep 43200
	done
	;;
*)
	echo "usage: renew.sh once|loop" >&2
	exit 2
	;;
esac
