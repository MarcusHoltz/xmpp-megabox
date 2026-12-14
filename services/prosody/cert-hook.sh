#!/bin/sh
set -eu
prosodyctl --root cert import "$LEGO_PATH/certificates"
find /etc/prosody/certs -name '*.bkp~*' -delete
src="$LEGO_PATH/certificates/$DOMAIN"
install -o 65534 -g 65534 -m 0400 "$src.key" /turn-certs/key.pem.new
mv /turn-certs/key.pem.new /turn-certs/key.pem
install -o 65534 -g 65534 -m 0444 "$src.crt" /turn-certs/cert.pem.new
mv /turn-certs/cert.pem.new /turn-certs/cert.pem
if [ -S /var/lib/prosody/prosody.sock ]; then
	prosodyctl shell config reload
fi
