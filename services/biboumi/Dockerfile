FROM debian:trixie-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      biboumi ca-certificates \
 && rm -rf /var/lib/apt/lists/*

CMD ["biboumi", "/etc/biboumi/biboumi.cfg"]
