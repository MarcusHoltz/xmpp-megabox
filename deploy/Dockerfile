FROM ghcr.io/opentofu/opentofu:1.13.9-minimal AS tofu

FROM debian:trixie-20261104-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl openssh-client openssl age \
 && rm -rf /var/lib/apt/lists/*
COPY --from=tofu /usr/local/bin/tofu /usr/local/bin/tofu
ARG DEPLOY_UID=1000
ARG DEPLOY_GID=1000
RUN groupadd -g $DEPLOY_GID deploy && useradd -u $DEPLOY_UID -g $DEPLOY_GID -M -d /work/.cache deploy
