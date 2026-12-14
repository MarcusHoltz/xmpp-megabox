FROM goacme/lego:latest AS lego

FROM debian:trixie-slim

COPY prosody.sources /etc/apt/sources.list.d/prosody.sources

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      prosody lua-unbound lua-readline lua-dbi-sqlite3 \
      ca-certificates \
      libjs-bootstrap4 libjs-jquery curl \
 && rm -rf /var/lib/apt/lists/*

ADD https://hg.prosody.im/prosody-modules/archive/tip.tar.gz /tmp/modules.tar.gz
RUN mkdir -p /usr/local/lib/prosody-modules-src /usr/local/lib/prosody-modules \
 && tar xzf /tmp/modules.tar.gz -C /usr/local/lib/prosody-modules-src --strip-components=1 \
 && rm /tmp/modules.tar.gz \
 && for m in anti_spam spam_reporting report_forward watch_spam_reports \
      password_policy sasl2 sasl2_bind2 sasl2_sm sasl2_fast client_management \
      cloud_notify_extensions muc_moderation muc_rtbl muc_offline_delivery \
      muc_auto_reserve_nicks invites_page invites_register_web register_apps \
      conversejs dnsbl invites_api onions muc_notifications \
      rtbl pubsub_subscription cloud_notify_encrypted cloud_notify_filters \
      cloud_notify_priority_tag http_libjs privilege \
      groups_internal groups_muc_bookmarks invites_groups http_health log_auth; do \
      ln -s ../prosody-modules-src/mod_$m /usr/local/lib/prosody-modules/mod_$m; \
    done
COPY modules/mod_circles /usr/local/lib/prosody-modules/mod_circles
COPY modules/mod_auth_throttle /usr/local/lib/prosody-modules/mod_auth_throttle
COPY modules/mod_signup_closed /usr/local/lib/prosody-modules/mod_signup_closed
COPY modules/mod_signups /usr/local/lib/prosody-modules/mod_signups

RUN v=$(curl -fsSLo /dev/null -w '%{url_effective}' https://github.com/conversejs/converse.js/releases/latest) \
 && v=${v##*/v} \
 && curl -fsSL -o /tmp/conversejs.tgz \
      https://github.com/conversejs/converse.js/releases/download/v$v/converse.js-$v.tgz \
 && mkdir -p /usr/local/share/conversejs \
 && tar xzf /tmp/conversejs.tgz -C /usr/local/share/conversejs --strip-components=1 \
      package/dist package/LICENSE \
 && rm /tmp/conversejs.tgz

RUN install -d -o prosody -g prosody /run/prosody

COPY --from=lego /lego /usr/local/bin/lego
COPY renew.sh cert-hook.sh /usr/local/bin/

CMD ["prosody", "-F"]
