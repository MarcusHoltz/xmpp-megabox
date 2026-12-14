#!/bin/sh
set -eu
src=/lego/certificates/$DOMAIN
dst=/run/edge
mkdir -p "$dst"

install_cert() {
	if [ -s "$src.crt" ] && [ -s "$src.key" ]; then
		cp "$src.crt" "$dst/cert.pem"
		cp "$src.key" "$dst/key.pem"
	else
		openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes \
			-days 1 -subj "/CN=$DOMAIN" -keyout "$dst/key.pem" -out "$dst/cert.pem" 2>/dev/null
	fi
	chmod 600 "$dst/key.pem"
}
sum() { cat "$src.crt" 2>/dev/null | md5sum; }
geo=/etc/nginx/geo/allow.conf
gsum() { cat "$geo" 2>/dev/null | md5sum; }

install_cert
(
	last=$(sum)
	glast=$(gsum)
	while sleep 60; do
		gnow=$(gsum)
		if [ "$gnow" != "$glast" ]; then
			glast=$gnow
			if nginx -t -q; then
				nginx -s reload && echo "40-cert-watch.sh: new country list, nginx reloaded"
			else
				echo "40-cert-watch.sh: new country list fails nginx -t, not reloaded" >&2
			fi
		fi
		now=$(sum)
		[ "$now" = "$last" ] && continue
		last=$now
		install_cert
		nginx -s reload && echo "40-cert-watch.sh: new cert, nginx reloaded"
	done
) &
