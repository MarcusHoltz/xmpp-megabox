# Your computer: deploy, oracle, backup, restore, pack, unpack.
# Server: doctor, certs, up (deploy runs these over SSH), invite, *-tar.
SHELL := /bin/bash
.SHELLFLAGS := -euo pipefail -c

env = $(shell sed -n 's/^$(1)=//p' .env 2>/dev/null | tail -n 1)
SERVER_IP := $(call env,SERVER_IP)
DOMAIN := $(call env,DOMAIN)
GATED := $(filter gated,$(call env,SIGNUP))
comma := ,
PROFILES := $(if $(shell grep -q '^PROFILES=' .env 2>/dev/null && echo set),$(call env,PROFILES),calls$(comma)web$(comma)social)
CALLS := $(filter calls,$(subst $(comma), ,$(PROFILES)))
SOCIAL := $(filter social,$(subst $(comma), ,$(PROFILES)))
TOR := $(filter tor,$(subst $(comma), ,$(PROFILES)))
I2P := $(filter i2p,$(subst $(comma), ,$(PROFILES)))
BRIDGES := $(if $(filter bridges,$(subst $(comma), ,$(PROFILES))),$(subst $(comma), ,$(call env,BRIDGES)))
PAGE_SIGNUP := $(or $(call env,SIGNUP),open)
PAGE_FEDERATION := $(or $(call env,FEDERATION),on)
PAGE_USER_INVITES := $(or $(call env,USER_INVITES),off)
PAGE_RETENTION := $(or $(call env,RETENTION),2w)
PAGE_OBSERVABILITY := $(or $(call env,OBSERVABILITY),off)
FULL := $(filter full,$(PAGE_OBSERVABILITY))
PAGE_UPLOAD_MAX_MB := $(or $(call env,UPLOAD_MAX_MB),100)
PAGE_UPLOAD_TOTAL_GB := $(or $(call env,UPLOAD_TOTAL_GB),50)
PAGE_GEO_COUNTRIES := $(call env,GEO_COUNTRIES)
ALL_BRIDGES := signal whatsapp telegram discord matrix mattermost steam irc matterbridge
NAMES := $(DOMAIN) conference.$(DOMAIN) upload.$(DOMAIN) $(if $(GATED),join.$(DOMAIN)) \
  $(if $(CALLS),turns.$(DOMAIN)) $(if $(SOCIAL),pubsub.$(DOMAIN) comments.$(DOMAIN) social.$(DOMAIN))
IPHOST := $(shell echo '$(DOMAIN)' | grep -Ex '[0-9]{1,3}(\.[0-9]{1,3}){3}')
CERTS := $(call env,CERTS)
DNS_PROVIDER := $(patsubst dns:%,%,$(filter dns:%,$(CERTS)))

export DEPLOY_UID := $(shell id -u)
export DEPLOY_GID := $(shell id -g)
DEPLOY := docker compose --progress quiet --env-file .env -f deploy/compose.yaml
SSH_OPTS := -i /repo/deploy/.cache/ssh/id_ed25519 -o IdentitiesOnly=yes -o BatchMode=yes \
  -o UserKnownHostsFile=/repo/deploy/.cache/ssh/known_hosts -o ConnectTimeout=10 -o ConnectionAttempts=6
SERVER_SSH := $(or $(call env,SERVER_SSH),debian@$(SERVER_IP))
SSH_USER := $(firstword $(subst @, ,$(SERVER_SSH)))
SSH_HOST := $(lastword $(subst @, ,$(SERVER_SSH)))
REMOTE := $(DEPLOY) run --rm -T ansible ssh $(SSH_OPTS) $(SERVER_SSH)
RELAY := $(call env,RELAY)
INVENTORY := deploy/.cache/inventory
STACK_KEYS := DOMAIN|ADMIN_EMAIL|ADMINS|SIGNUP|USER_INVITES|FEDERATION|RETENTION|OBSERVABILITY|UPLOAD_MAX_MB|UPLOAD_TOTAL_GB|SERVER_IP|SERVER_SSH|PROFILES|CERTS|ONION_NET|BRIDGES|WELCOME_MESSAGE
ifneq ($(GATED),)
STACK_KEYS := $(STACK_KEYS)|SMTP_HOST|SMTP_PORT|SMTP_USERNAME|SMTP_PASSWORD|TURNSTILE_SITEKEY|TURNSTILE_SECRET
endif
DC := docker compose --progress quiet
I2P_ADDR = $(DC) --profile i2p exec -T i2pd wget -qO- 'http://127.0.0.1:7070/?page=i2p_tunnels' 2>/dev/null | \
  grep -o 'b32=[a-z2-7]*' | head -n 1 | cut -d= -f2

.PHONY: deploy oracle doctor prepare-data certs up geoip report report-html page invite backup backup-tar restore restore-tar pack pack-tar unpack

oracle:
	@$(DEPLOY) run --rm runner tofu apply -input=true

deploy:
	@for k in SERVER_IP DOMAIN ADMIN_EMAIL; do grep -q "^$$k=." .env || \
	  { echo "$$k missing in .env: run ./admin.sh setup"; exit 1; }; done
	@for k in $(if $(GATED),SMTP_HOST SMTP_PORT SMTP_USERNAME SMTP_PASSWORD TURNSTILE_SITEKEY TURNSTILE_SECRET); do \
	  grep -q "^$$k=." .env || { echo "$$k missing in .env: SIGNUP=gated needs it (guide chapter 11)"; exit 1; }; done
	@[ -z "$(CERTS)" ] || [ -n "$(DNS_PROVIDER)" ] || \
	  { echo "CERTS=$(CERTS) in .env: only dns:<provider>"; exit 1; }
	@[ ! -f deploy/terraform.tfstate ] || { echo "==> Checking Oracle matches the saved state (read-only)"; \
	  rc=0; $(DEPLOY) run --rm -T runner tofu plan -input=false -detailed-exitcode \
	  -lock=false >/dev/null </dev/null || rc=$$?; \
	  [ $$rc = 0 ] || { echo "tofu plan: changes pending or error ($$rc). Stopped."; exit 1; }; }
	@echo "==> Host layer (Ansible)"
	@mkdir -p deploy/.cache && { echo '[server]'; echo '$(SSH_HOST) ansible_user=$(SSH_USER)'; \
	  $(if $(RELAY),echo '[relay]'; echo '$(lastword $(subst @, ,$(RELAY))) ansible_user=$(firstword $(subst @, ,$(RELAY)))';) \
	  } > $(INVENTORY)
	@$(DEPLOY) run --rm -T ansible ansible-playbook -i /repo/$(INVENTORY) \
	  -e 'geo_countries=$(call env,GEO_COUNTRIES)' \
	  -e 'blocklist=$(call env,BLOCKLIST)' \
	  -e 'page_domain=$(DOMAIN)' \
	  -e 'page_signup=$(PAGE_SIGNUP)' \
	  -e 'page_user_invites=$(PAGE_USER_INVITES)' \
	  -e 'page_federation=$(PAGE_FEDERATION)' \
	  -e 'page_profiles=$(PROFILES)' \
	  -e 'page_bridges=$(call env,BRIDGES)' \
	  -e 'page_upload_max_mb=$(PAGE_UPLOAD_MAX_MB)' \
	  -e 'page_upload_total_gb=$(PAGE_UPLOAD_TOTAL_GB)' \
	  -e 'page_retention=$(PAGE_RETENTION)' \
	  -e 'page_observability=$(PAGE_OBSERVABILITY)' \
	  -e 'stack_dir=$(STACK_DIR)' \
	  -e 'page_geo_countries=$(PAGE_GEO_COUNTRIES)' \
	  -e 'page_onion=' -e 'page_i2p_addr=' site.yml </dev/null
	@echo "==> Copying the repo to the server"
	@$(DEPLOY) run --rm -T ansible rsync -a --delete -e "ssh $(SSH_OPTS)" \
	  --exclude .git --exclude .env --exclude deploy/.cache --exclude 'deploy/*.tfstate*' \
	  --exclude deploy/.terraform --exclude site \
	  --exclude certs.env --exclude backups --exclude compose.yaml.back --exclude /data \
	  /repo/ $(SERVER_SSH):$(STACK_DIR)/ </dev/null
	@grep -E '^($(STACK_KEYS))=' .env | $(REMOTE) 'umask 077; cat > $(STACK_DIR)/.env'
ifneq ($(DNS_PROVIDER),)
	@keys=$$($(DEPLOY) run --rm -T lego dnshelp --code '$(DNS_PROVIDER)' </dev/null \
	  | sed -n 's/^  - "\([A-Z0-9_]*\)":.*/\1/p' | paste -sd '|') || true; \
	  [ -n "$$keys" ] || { echo "CERTS=$(CERTS): lego has no DNS provider '$(DNS_PROVIDER)'"; exit 1; }; \
	  lines=$$(grep -E "^($$keys)=." .env) || \
	  { echo "CERTS=$(CERTS): none of its keys in .env (lego dnshelp)"; exit 1; }; \
	  echo "$$lines" | $(REMOTE) 'umask 077; cat > $(STACK_DIR)/certs.env'
else
	@$(REMOTE) ': > $(STACK_DIR)/certs.env' </dev/null
endif
	@$(REMOTE) 'cd $(STACK_DIR) && make doctor certs up page' </dev/null

doctor:
	@for k in DOMAIN ADMIN_EMAIL SERVER_IP; do grep -q "^$$k=." .env || \
	  { echo "doctor: $$k missing in .env"; exit 1; }; done
	@v=$$(sed -n 's/^OBSERVABILITY=//p' .env | tail -n 1); case "$$v" in ''|off|slim|full) ;; *) \
	  echo "doctor: OBSERVABILITY=$$v: use off, slim or full (no quotes, spaces or comments)"; exit 1;; esac
	@v=$$(sed -n 's/^RETENTION=//p' .env | tail -n 1); [ -z "$$v" ] || [ "$$v" = never ] || \
	  { [[ $$v =~ ^[1-9][0-9]{0,4}[dwy]$$ ]] && n=$${v%?} && case $$v in \
	  *d) [ $$n -le 36500 ];; *w) [ $$n -le 5214 ];; *y) [ $$n -le 100 ];; esac; } || \
	  { echo "doctor: RETENTION=$$v: use <n>d, <n>w or <n>y from 1d to 100y, or never" \
	  "(no quotes, spaces or comments)"; exit 1; }
	@[ -z "$(FULL)" ] || [ '$(PAGE_RETENTION)' != never ] || \
	  { echo "doctor: RETENTION=never with OBSERVABILITY=full: the log and metrics stores need a period"; exit 1; }
ifneq ($(IPHOST),)
	@[ "$(DOMAIN)" = "$(SERVER_IP)" ] || { echo "doctor: DOMAIN $(DOMAIN) is an address but not \
	  SERVER_IP $(SERVER_IP) (no domain, guide chapter 3)"; exit 1; }
	@[ -z "$(SOCIAL)$(GATED)" ] || { echo "doctor: $(if $(SOCIAL),PROFILES has social)$(if \
	  $(GATED), SIGNUP=gated): it needs a domain name (no domain, guide chapter 3)"; exit 1; }
	@echo "doctor: DOMAIN is this server's address (no domain), no DNS records"
else
	@for n in $(NAMES); do for t in 1 2 3; do a=$$(getent ahostsv4 $$n | awk '{print $$1; exit}') || true; \
	  [ "$$a" = "$(SERVER_IP)" ] && break; [ $$t = 3 ] || sleep 2; done; \
	  [ "$$a" = "$(SERVER_IP)" ] || { echo "doctor: $$n resolves to '$${a:-nothing}', \
	  not $(SERVER_IP). Add the record (guide chapter 7)."; exit 1; }; \
	  echo "doctor: $$n -> $$a"; done
endif

SLIDGE := signal whatsapp telegram discord matrix mattermost steam
# UID:GID:mode:folder under data/
DATA_DIRS := 100:102:750:prosody-data 0:102:750:prosody-certs 0:0:755:lego \
  0:0:755:turn-secret 0:0:755:turn-certs 65534:65534:755:coturn 0:0:755:bridge-secrets \
  $(foreach b,$(SLIDGE) irc,0:0:755:bridge-secrets/$(b)) $(foreach b,$(SLIDGE),10000:10000:755:bridge-$(b)) \
  100:101:750:bridge-irc 70:70:700:signup-db 0:0:755:signup-secrets 999:999:1777:movim-db \
  0:0:755:movim-secret $(foreach m,cache public images emojis log,33:33:755:movim-$(m)) \
  33:0:755:movim-picture-cache 100:101:2700:tor-data \
  100:65534:755:i2pd-data 0:0:755:wud-store 0:0:755:anubis-secret 0:0:755:geoip \
  0:0:755:victorialogs 0:0:755:victoriametrics 0:0:700:fluent-bit 472:0:750:grafana 0:0:755:grafana-secret
DATA_IMAGE := debian:trixie-slim
UP_T0 := $(shell date +%s)
SETTLE_S := 30
prepare-data:
	@mkdir -p data
	@docker run --rm --user 0 -v "$$PWD/data:/data" $(DATA_IMAGE) sh -c 'set -e; for e in $(DATA_DIRS); do \
	  n=$${e##*:}; r=$${e%:*}; m=$${r##*:}; r=$${r%:*}; install -d -o $${r%:*} -g $${r##*:} -m $$m /data/$$n; done'

EDGE_SHA256 = $$(cat services/edge/nginx.conf.template services/edge/15-upload.envsh services/edge/16-obs.envsh \
  services/edge/40-cert-watch.sh | sha256sum | cut -c1-64)
certs: prepare-data
	@ip=$(TURN_IP); [ -n "$$ip" ] || { echo "certs: no private address found (ip route get)"; exit 1; }; \
	  TURN_PRIVATE_IP=$$ip EDGE_SHA256=$(EDGE_SHA256) $(DC) up -d --build certs edge
	@$(DC) exec -T certs renew.sh once
	@for i in $$(seq 1 45); do $(DC) exec -T edge sh -c \
	  'cmp -s /lego/certificates/$$DOMAIN.crt /run/edge/cert.pem' && exit 0; sleep 2; done; \
	  echo "certs: the edge did not load the new cert within 90 s"; $(DC) logs --tail 10 edge; exit 1

SIGNUP_SVCS := authentik-db authentik-server authentik-worker
SECRETS := $(DC) run --rm --no-deps -T --entrypoint sh authentik-db -c
TURN_SHA256 = $$(cat services/coturn/* | sha256sum | cut -c1-64)
TURN_IP = $$(ip -4 -o addr show dev xmpp-relay 2>/dev/null | sed -n 's/.* inet \([0-9.]*\).*/\1/p' | grep . || \
  ip -4 route get 1.1.1.1 | sed -n 's/.* src \([0-9.]*\).*/\1/p')
MOVIM_SVCS := movim-db movim
FULL_SVCS := victorialogs fluent-bit victoriametrics grafana
FLB_SHA256 = $$(cat services/fluent-bit/* | sha256sum | cut -c1-64)
GRAFANA_SHA256 = $$(find services/grafana -type f | sort | xargs cat | sha256sum | cut -c1-64)
WUD ?= 1
up: prepare-data
	@[ -z "$(CALLS)" ] || $(DC) run --rm --no-deps -T --entrypoint sh certs -c 'cd /turn-secret && \
	  { [ -s secret ] || head -c 48 /dev/urandom | base64 | tr -d "/+=\n" > secret; }; chmod 444 secret'
	@[ -z "$(filter-out matterbridge,$(BRIDGES))" ] || $(DC) run --rm --no-deps -T --entrypoint sh certs -c 'cd /bridge-secrets && \
	  for b in $(filter-out matterbridge,$(BRIDGES)); do mkdir -p $$b; [ -s $$b/secret ] || head -c 48 /dev/urandom | base64 | \
	  tr -d "/+=\n" > $$b/secret; chmod 444 $$b/secret; done'
	@[ -z "$(GATED)" ] || $(SECRETS) 'cd /signup-secrets && for f in secret_key pg_pass; do \
	  [ -s $$f ] || head -c 60 /dev/urandom | base64 | tr -d "/+=\n" > $$f; done; chmod 444 secret_key pg_pass'
	@docker run --rm --user 0 -v "$$PWD/data/anubis-secret:/s" $(DATA_IMAGE) sh -c 'cd /s && \
	  { [ -s key ] || head -c 32 /dev/urandom | od -An -tx1 | tr -d " \n" > key; }; chmod 444 key'
	@ip=$(TURN_IP); [ -n "$$ip" ] || { echo "up: no private address found (ip route get)"; exit 1; }; \
	  CONFIG_SHA256=$$(sha256sum services/prosody/prosody.cfg.lua | cut -c1-64) EDGE_SHA256=$(EDGE_SHA256) \
	  ANUBIS_SHA256=$$(sha256sum services/anubis/botPolicy.yaml | cut -c1-64) \
	  TURN_PRIVATE_IP=$$ip $(DC) up -d --build prosody certs edge anubis
	@for i in $$(seq 1 30); do $(DC) exec -T prosody prosodyctl status >/dev/null 2>&1 && \
	  { echo "up: prosody running"; exit 0; }; sleep 2; done; \
	  $(DC) logs --tail 20 prosody; exit 1
ifeq ($(CALLS),)
	@$(DC) stop coturn 2>/dev/null
else
	@ip=$(TURN_IP); [ -n "$$ip" ] || { echo "up: no private address found (ip route get)"; exit 1; }; \
	  TURN_PRIVATE_IP=$$ip TURN_SHA256=$(TURN_SHA256) $(DC) up -d coturn
	@sleep 3; [ "$$($(DC) ps -q --status running coturn)" ] || { $(DC) logs --tail 20 coturn; exit 1; }; \
	  echo "up: coturn running"
endif
ifneq ($(filter-out $(BRIDGES),$(ALL_BRIDGES)),)
	@$(DC) stop $(addprefix bridge-,$(filter-out $(BRIDGES),$(ALL_BRIDGES))) 2>/dev/null
endif
ifneq ($(filter matterbridge,$(BRIDGES)),)
	@[ -s matterbridge.toml ] || { echo "up: BRIDGES has matterbridge, matterbridge.toml" \
	  "next to .env is missing (guide chapter 21)"; exit 1; }
endif
ifneq ($(BRIDGES),)
	@export BRIDGE_ARCH=$$(case $$(uname -m) in aarch64) echo arm64;; x86_64) echo amd64;; *) uname -m;; esac); \
	  $(DC) up -d --build $(addprefix bridge-,$(BRIDGES))
	@for b in $(BRIDGES); do i=0; until [ "$$($(DC) ps -q --status running bridge-$$b)" ]; do \
	  i=$$((i+1)); [ $$i -le 30 ] || { $(DC) logs --tail 20 bridge-$$b; exit 1; }; sleep 2; done; done; \
	  echo "up: bridges running: $(BRIDGES)"
endif
ifeq ($(GATED),)
	@$(DC) stop $(SIGNUP_SVCS) 2>/dev/null
else
	@k=$$($(SECRETS) 'cat /signup-secrets/invites_api_key 2>/dev/null' || true); \
	  if [ -z "$$k" ] || ! $(DC) exec -T prosody prosodyctl mod_invites_api list $(DOMAIN) | \
	    grep -q "^$${k%%/*}[[:space:]]"; then \
	    k=$$($(DC) exec -T prosody prosodyctl mod_invites_api create $(DOMAIN) authentik | tail -n 1); \
	    case "$$k" in ?*/?*) ;; *) echo "up: invites_api key not made: $$k"; exit 1;; esac; \
	    printf '%s\n' "$$k" | $(SECRETS) 'umask 022; cat > /signup-secrets/invites_api_key'; \
	    echo "up: new invites_api key for Authentik"; fi
	@$(DC) up -d $(SIGNUP_SVCS)
	@for i in $$(seq 1 90); do $(DC) exec -T authentik-server ak healthcheck >/dev/null 2>&1 && \
	  { echo "up: authentik running"; exit 0; }; sleep 2; done; \
	  $(DC) logs --tail 20 authentik-server; exit 1
	@out=$$($(DC) exec -T authentik-worker ak apply_blueprint custom/signup.yaml 2>&1) || \
	  { echo "$$out" | tail -20; exit 1; }; echo "up: signup flow applied"
endif
ifeq ($(SOCIAL),)
	@$(DC) stop $(MOVIM_SVCS) 2>/dev/null
else
	@$(DC) run --rm --no-deps -T --entrypoint sh movim-db -c 'cd /movim-secret && \
	  { [ -s db_pass ] || head -c 48 /dev/urandom | base64 | tr -d "/+=\n" > db_pass; }; chmod 444 db_pass'
	@$(DC) up -d $(MOVIM_SVCS)
	@for i in $$(seq 1 60); do \
	  w=$$($(DC) exec -T movim-db psql -U movim -d movim -tAc 'select xmppwhitelist from configuration' \
	    2>/dev/null) || { sleep 2; continue; }; \
	  [ "$$w" = "$(DOMAIN)" ] || $(DC) exec -T -u www-data movim php daemon.php config \
	    --xmppwhitelist=$(DOMAIN) >/dev/null 2>&1 || { sleep 2; continue; }; \
	  echo "up: movim running, login only for $(DOMAIN)"; exit 0; done; \
	  $(DC) logs --tail 20 movim; exit 1
endif
ifeq ($(WUD),)
	@$(DC) stop wud 2>/dev/null
else
	@$(DC) run --rm --no-deps -T --entrypoint sh wud -c 'cd /store && \
	  { [ -s admin_pass ] || head -c 48 /dev/urandom | base64 | tr -d "/+=\n" > admin_pass; }; chmod 400 admin_pass'
	@$(DC) up -d wud
	@sleep 3; [ "$$($(DC) ps -q --status running wud)" ] || { $(DC) logs --tail 20 wud; exit 1; }; \
	  echo "up: wud running"
endif
ifeq ($(FULL),)
	@$(DC) stop $(FULL_SVCS) 2>/dev/null
else
	@[ -s data/geoip/dbip-city-lite.mmdb ] && [ -s data/geoip/dbip-asn-lite.mmdb ] || $(MAKE) -s geoip
	@docker run --rm --user 0 -v "$$PWD/data/grafana-secret:/s" $(DATA_IMAGE) sh -c 'cd /s && \
	  { [ -s admin_pass ] || head -c 48 /dev/urandom | base64 | tr -d "/+=\n" > admin_pass; }; chmod 444 admin_pass'
	@FLB_SHA256=$(FLB_SHA256) GRAFANA_SHA256=$(GRAFANA_SHA256) \
	  SCRAPE_SHA256=$$(sha256sum services/victoriametrics/scrape.yml | cut -c1-64) $(DC) up -d $(FULL_SVCS)
	@for i in $$(seq 1 60); do $(DC) exec -T grafana wget -qO- localhost:3000/api/health 2>/dev/null | \
	  grep -q '"database": *"ok"' && { echo "up: grafana running (127.0.0.1:3000, SSH tunnel)"; exit 0; }; sleep 2; done; \
	  $(DC) logs --tail 20 grafana; exit 1
endif
ifeq ($(TOR),)
	@$(DC) stop tor 2>/dev/null
else
	@$(DC) --profile tor up -d --build tor
	@for i in $$(seq 1 30); do h=$$($(DC) --profile tor exec -T tor cat /var/lib/tor/xmpp/hostname 2>/dev/null) && \
	  { echo "up: onion $$h"; exit 0; }; sleep 2; done; $(DC) --profile tor logs --tail 20 tor; exit 1
endif
ifeq ($(I2P),)
	@$(DC) stop i2pd 2>/dev/null
else
	@$(DC) --profile i2p up -d i2pd
	@for i in $$(seq 1 30); do h=$$($(I2P_ADDR)) && [ -n "$$h" ] && \
	  { echo "up: i2p $$h.b32.i2p"; exit 0; }; sleep 2; done; $(DC) --profile i2p logs --tail 20 i2pd; exit 1
endif
	@ins() { for c in "$$@"; do docker inspect -f '{{.Name}} {{.State.Status}} {{.RestartCount}} {{.State.StartedAt}} {{.State.OOMKilled}} {{if .State.Health}}{{.State.Health.Status}}{{else}}-{{end}} {{.State.ExitCode}} {{.Created}}' "$$c" 2>/dev/null || echo "$$c gone"; done; }; \
	  ids=$$(docker ps -aq --filter label=com.docker.compose.project.working_dir=$(CURDIR)); \
	  a=$$(ins $$ids); sleep $(SETTLE_S); \
	  for i in $$(seq 1 60); do b=$$(ins $$ids); grep -q ' starting ' <<< "$$b" || break; sleep 2; done; \
	  bad=0; n=0; add() { why="$${why:+$$why; }$$1"; }; \
	  while read -r name st rc sa oom h ec cr; do [ -n "$$name" ] || continue; \
	    new=0; [ "$$st" = gone ] || [ $$(date -d "$$cr" +%s) -lt $(UP_T0) ] || new=1; \
	    why=; \
	    case $$st in running) ;; gone) add "removed during the check";; \
	      exited) [ $$new = 1 ] || continue; add "exited with code $$ec";; *) add "$$st, last exit code $$ec";; esac; \
	    [ "$$st" = running ] || [ "$$ec" != 137 ] || add "137 means killed, most often for lack of memory"; \
	    [ "$$oom" != true ] || add "killed for lack of memory"; \
	    [ "$$h" != unhealthy ] || add "health check unhealthy"; \
	    [ "$$h" != starting ] || add "health check still starting after 2 minutes"; \
	    [ "$$st" = gone ] || [ "$$(awk -v n=$$name '$$1==n {print $$3, $$4}' <<< "$$a")" = "$$rc $$sa" ] || \
	      add "restarted during the $(SETTLE_S) s check"; \
	    [ $$new = 0 ] || [ "$$rc" = 0 ] || add "restarted $$rc times since this deploy started it"; \
	    n=$$((n+1)); [ -n "$$why" ] || continue; bad=$$((bad+1)); \
	    echo "up: $${name#/}: $$why"; [ "$$st" = gone ] || docker logs --tail 20 "$${name#/}" 2>&1 | sed 's/^/    /'; \
	  done <<< "$$b"; \
	  [ $$bad = 0 ] || { echo "up: $$bad of $$n containers not stable (above). Stopped."; exit 1; }; \
	  echo "up: $$n containers stable for $(SETTLE_S) s"

# DB-IP Lite City and ASN (CC BY 4.0, no account), this month's or last month's.
# Read by GoAccess and, at OBSERVABILITY=full, Fluent Bit (restarted to load them).
geoip: prepare-data
	@docker run --rm --user 0 -v "$$PWD/data/geoip:/geoip" --entrypoint sh $(TAR_IMAGE) -c 'set -e; cd /geoip; \
	  for f in city asn; do ok=; for m in $$(date -u +%Y-%m) $$(date -u -d "$$(date -u +%Y-%m-15) -1 month" +%Y-%m); do \
	    curl -fsS --connect-timeout 30 --speed-limit 1024 --speed-time 60 https://download.db-ip.com/free/dbip-$$f-lite-$$m.mmdb.gz | gunzip > .dbip-$$f.tmp && \
	    [ -s .dbip-$$f.tmp ] && { chmod 644 .dbip-$$f.tmp; mv .dbip-$$f.tmp dbip-$$f-lite.mmdb; \
	    echo "geoip: dbip-$$f-lite $$m"; ok=1; break; }; done; [ -n "$$ok" ] || \
	    { echo "geoip: dbip-$$f-lite not downloaded" >&2; exit 1; }; done'
	@[ -z "$$($(DC) ps -q --status running fluent-bit 2>/dev/null)" ] || $(DC) restart fluent-bit

# Traffic report (GoAccess) of the edge's web lines, last 7 days, OBSERVABILITY slim or full.
# On your computer: make report fetches it into goaccess.html. On the server: make -s report-html > FILE.
report:
	@f=goaccess.html; rc=0; $(REMOTE) 'cd $(STACK_DIR) && make -s report-html' </dev/null > "$$f.part" || rc=$$?; \
	  [ $$rc = 0 ] && [ -s "$$f.part" ] || { rm -f "$$f.part"; \
	  echo "report: failed ($$rc), no $$f written. \"No rule to make target 'report-html'\" above: make deploy first"; exit 1; }; \
	  mv "$$f.part" "$$f"; echo "report: $$f, open file://$$PWD/$$f"
report-html:
	@case "$(call env,OBSERVABILITY)" in slim|full) ;; *) echo "report-html: OBSERVABILITY is off: the edge writes no web lines" >&2; exit 1;; esac
	@[ -s data/geoip/dbip-city-lite.mmdb ] && [ -s data/geoip/dbip-asn-lite.mmdb ] || $(MAKE) -s geoip >&2
	@j=(journalctl); [ "$$(id -u)" = 0 ] || case " $$(id -nG) " in *" adm "*|*" systemd-journal "*|*" wheel "*) ;; \
	  *) j=(sudo -n journalctl) ;; esac; \
	  p=$$($(DC) config 2>/dev/null | sed -n '1s/^name: //p'); [ -n "$$p" ] || { echo "report-html: docker compose config failed" >&2; exit 1; }; \
	  e=$$p-edge-1; \
	  [ -n "$$("$${j[@]}" CONTAINER_NAME=$$e -o cat --since -7d -n 1 -q </dev/null)" ] || \
	    { echo "report-html: no lines from $$e in the last 7 days" >&2; exit 1; }; \
	  "$${j[@]}" CONTAINER_NAME=$$e -o cat --since -7d </dev/null | \
	    docker run --rm -i -v "$$PWD/data/geoip:/geoip:ro" allinurl/goaccess - -o html --no-progress --num-tests=0 \
	    --log-format='%v %h %^[%d:%t %^] "%r" %s %b "%R" "%u"' --date-format=%d/%b/%Y --time-format=%T \
	    --geoip-database=/geoip/dbip-city-lite.mmdb --geoip-database=/geoip/dbip-asn-lite.mmdb

page:
	@f=services/edge/www/index.html; [ -f $$f ] || { echo "page: $$f missing (run make deploy)"; exit 1; }; \
	  h=; if [ -n "$(TOR)" ]; then h=$$($(DC) --profile tor exec -T tor cat /var/lib/tor/xmpp/hostname 2>/dev/null || true); fi; \
	  i=; if [ -n "$(I2P)" ]; then i=$$($(I2P_ADDR) || true); fi; \
	  [ -z "$$i" ] || i=$$i.b32.i2p; \
	  sed -i -e "s|data-onion=\"[^\"]*\"|data-onion=\"$$h\"|" \
	    -e "s|data-i2p-addr=\"[^\"]*\"|data-i2p-addr=\"$$i\"|" $$f; \
	  echo "page: Tor=$${h:-none} I2P=$${i:-none}"

invite:
	@[ "$(call env,SIGNUP)" != closed ] || { echo "make invite: SIGNUP=closed: no new accounts (guide chapter 11)"; exit 1; }
	@$(DC) exec -T prosody prosodyctl shell circle members $(DOMAIN) default >/dev/null || { echo "make invite: no circle default; restart Prosody to make it again"; exit 1; }
	@$(DC) exec -T prosody prosodyctl shell invite create_account $(DOMAIN) --group default | sed -n 's/^OK: //p'

STACK_DIR ?= xmpp-megabox
backup:
	@grep -q '^BACKUP_KEY=AGE-SECRET-KEY-' .env || { \
	  k=$$($(DEPLOY) run --rm --build -T age age-keygen 2>/dev/null </dev/null | grep '^AGE-SECRET-KEY-') && \
	  printf 'BACKUP_KEY=%s\n' "$$k" >> .env && \
	  echo "backup: new BACKUP_KEY in .env. Keep a copy of .env off this computer (guide chapter 18)."; }
	@key=$$(sed -n 's/^BACKUP_KEY=//p' .env | tail -n 1); \
	  rcpt=$$(printf '%s\n' "$$key" | $(DEPLOY) run --rm --build -T age age-keygen -y); \
	  mkdir -p backups; f=backups/$(DOMAIN)-$$(date -u +%Y%m%dT%H%M%SZ).tar.age; \
	  $(REMOTE) 'cd $(STACK_DIR) && make -s backup-tar' </dev/null | \
	    $(DEPLOY) run --rm -T age age -r "$$rcpt" > "$$f.part"; \
	  mv "$$f.part" "$$f"; echo "backup: $$f ($$(du -h "$$f" | cut -f1))"
restore:
	@[ -f "$(BACKUP)" ] || { echo "restore: name the file: make restore BACKUP=backups/<file>.tar.age"; exit 1; }
	@grep -q '^BACKUP_KEY=AGE-SECRET-KEY-' .env || { echo "restore: BACKUP_KEY missing in .env"; exit 1; }
	@export BACKUP_KEY=$$(sed -n 's/^BACKUP_KEY=//p' .env | tail -n 1); \
	  dec() { $(DEPLOY) run --rm --build -T -e BACKUP_KEY age bash -c 'set -o pipefail; age -d -i <(printf "%s\n" "$$BACKUP_KEY") '"$$1"; }; \
	  sum=$$(dec '| sha256sum' < "$(BACKUP)" | cut -c1-64) && [ $${#sum} = 64 ] || \
	    { echo "restore: $(BACKUP) does not decrypt in full with BACKUP_KEY; nothing sent"; exit 1; }; \
	  echo "restore: $(BACKUP) decrypts in full, sha256 $$sum"; \
	  dec '' < "$(BACKUP)" | $(REMOTE) "cd $(STACK_DIR) && make -s restore-tar SHA256=$$sum"
	@$(REMOTE) 'cd $(STACK_DIR) && make certs up' </dev/null

BACKUP_DIRS := prosody-data lego turn-secret tor-data i2pd-data movim-db movim-secret movim-cache signup-db signup-secrets
BACKUP_DIRS += bridge-secrets $(addprefix bridge-,$(filter-out matterbridge,$(ALL_BRIDGES)))
BACKUP_DIRS += victoriametrics grafana grafana-secret
# grafana/plugins is left out of the tar: Grafana downloads the pinned plugins at start.
TAR_IMAGE := xmpp-megabox/prosody:local
# --log-driver none: the archive goes to stdout; the journald driver would copy it, secrets and all, into the journal.
backup-tar:
	@run=$$($(DC) ps -q); \
	  trap 'trap "" HUP INT TERM; [ -z "$$run" ] || { docker stop $$run; docker start $$run; } >/dev/null; echo "backup-tar: started again" >&2' EXIT; \
	  trap 'exit 129' HUP; trap 'exit 130' INT; trap 'exit 143' TERM; \
	  echo "backup-tar: stopping $$(echo $$run | wc -w) containers for the copy" >&2; \
	  [ -z "$$run" ] || docker stop $$run >/dev/null; \
	  rc=0; docker run --rm --log-driver none --user 0 -v "$$PWD/data:/data:ro" --entrypoint sh $(TAR_IMAGE) -c 'set -e; cd /data; \
	    set --; for v in $(BACKUP_DIRS); do [ -n "$$(ls -A $$v 2>/dev/null)" ] && set -- "$$@" ./$$v; done; \
	    [ $$# -gt 0 ] || { echo "backup-tar: every data folder is empty" >&2; exit 1; }; \
	    echo "backup-tar: $$*" >&2; tar -c --exclude=./grafana/plugins "$$@"' || rc=$$?; \
	  echo "backup-tar: tar exit $$rc" >&2; exit $$rc
restore-tar: prepare-data
	@[ "$$(printf %s '$(SHA256)' | grep -Ex '[0-9a-f]{64}')" ] || { echo "restore-tar: SHA256=<the archive's sum> missing (make restore sets it)" >&2; exit 1; }
	@run=$$($(DC) ps -q); [ -z "$$run" ] || docker stop $$run >/dev/null; \
	  docker run --rm -i --user 0 -v "$$PWD/data:/data" --entrypoint sh $(TAR_IMAGE) -c 'set -e; \
	    r=.restore-$$(date -u +%Y%m%dT%H%M%SZ); s=/data/$$r; mkdir $$s $$s/in $$s/before; \
	    no() { echo "restore-tar: $$*; nothing replaced ($$r/in has what came out)" >&2; exit 1; }; \
	    mkfifo $$s/sum.in; sha256sum < $$s/sum.in > $$s/sum & \
	    tee $$s/sum.in | { tar -x -C $$s/in; t=$$?; cat >/dev/null; exit $$t; } || no "the archive is broken"; \
	    wait $$!; rm $$s/sum.in; [ "$$(cut -c1-64 $$s/sum)" = "$(SHA256)" ] || no "the archive came in incomplete (sum $$(cut -c1-64 $$s/sum))"; \
	    [ -n "$$(ls -A $$s/in)" ] || no "the archive is empty"; \
	    for d in $$s/in/*; do v=$${d##*/}; case " $(BACKUP_DIRS) " in *" $$v "*) ;; *) \
	      no "$$v in the archive is no data folder of this stack";; esac; done; \
	    for d in $$s/in/*; do v=$${d##*/}; mv /data/$$v $$s/before/$$v; mv $$d /data/$$v; \
	      echo "restore-tar: $$v restored" >&2; done; rmdir $$s/in; \
	    echo "restore-tar: the data it replaced is in data/$$r/before (guide chapter 18)" >&2' || \
	  { rc=$$?; [ -z "$$run" ] || docker start $$run >/dev/null; echo "restore-tar: failed ($$rc), containers started again" >&2; exit $$rc; }

pack:
	@mkdir -p backups; f=backups/$(DOMAIN)-stack-$$(date -u +%Y%m%dT%H%M%SZ).tar; \
	  rc=0; $(REMOTE) 'cd $(STACK_DIR) && make -s pack-tar' </dev/null > "$$f.part" 2> "$$f.log" || rc=$$?; \
	  cat "$$f.log" >&2; [ $$rc = 0 ] || { echo "pack: failed ($$rc); $$f.part is not a whole archive"; exit 1; }; \
	  sent=$$(sed -n 's/^pack-tar: sha256 //p' "$$f.log"); got=$$(sha256sum "$$f.part" | cut -c1-64); \
	  [ -n "$$sent" ] && [ "$$sent" = "$$got" ] || { echo "pack: sum $$got, the server sent $${sent:-none}: $$f.part is not a whole archive"; exit 1; }; \
	  mv "$$f.part" "$$f"; rm -f "$$f.log"; (cd backups && sha256sum "$${f#backups/}" > "$${f#backups/}.sha256"); \
	  echo "pack: $$f ($$(du -h "$$f" | cut -f1)), sha256 $$got; it holds every secret: keep it like .env"
# --log-driver none: as backup-tar.
pack-tar:
	@run=$$($(DC) ps -q); \
	  trap 'trap "" HUP INT TERM; [ -z "$$run" ] || { docker stop $$run; docker start $$run; } >/dev/null; echo "pack-tar: started again" >&2' EXIT; \
	  trap 'exit 129' HUP; trap 'exit 130' INT; trap 'exit 143' TERM; \
	  echo "pack-tar: stopping $$(echo $$run | wc -w) containers for the copy" >&2; \
	  [ -z "$$run" ] || docker stop $$run >/dev/null; \
	  f=$$(mktemp -u); mkfifo $$f; sha256sum < $$f | sed 's/^\([0-9a-f]*\).*/pack-tar: sha256 \1/' >&2 & p=$$!; \
	  rc=0; docker run --rm --log-driver none --user 0 -v "$$PWD:/stack:ro" --entrypoint tar $(TAR_IMAGE) -c -C /stack . | tee $$f || rc=$$?; \
	  wait $$p || rc=1; rm -f $$f; echo "pack-tar: tar exit $$rc" >&2; exit $$rc
unpack:
	@[ -f "$(PACK)" ] || { echo "unpack: name the file: make unpack PACK=backups/<file>.tar"; exit 1; }
	@[ -f "$(PACK).sha256" ] || { echo "unpack: $(PACK).sha256 missing (make pack writes it)"; exit 1; }
	@(cd "$$(dirname "$(PACK)")" && sha256sum --quiet -c "$$(basename "$(PACK)").sha256") || { echo "unpack: $(PACK) is not the file make pack wrote; nothing sent"; exit 1; }
	@tar -tf "$(PACK)" ./data/ >/dev/null 2>&1 || { echo "unpack: $(PACK) has no data/ folder"; exit 1; }
	@sum=$$(sha256sum "$(PACK)" | cut -c1-64); $(REMOTE) "bash -c 'set -o pipefail; \
	  mkdir $(STACK_DIR) 2>/dev/null || { echo \"unpack: $(STACK_DIR) exists on the server; nothing written\"; exit 1; }; \
	  t=\$$(mktemp -d); mkfifo \$$t/in; sha256sum < \$$t/in > \$$t/sum & \
	  tee \$$t/in | sudo tar -xp -C $(STACK_DIR) || { echo \"unpack: tar failed; move $(STACK_DIR) away on the server and run again\"; exit 1; }; \
	  wait \$$!; [ \"\$$(cut -c1-64 \$$t/sum)\" = $$sum ] || { echo \"unpack: the file came in incomplete; move $(STACK_DIR) away on the server and run again\"; exit 1; }; \
	  echo \"unpack: $(STACK_DIR) on the server, sha256 $$sum; next: make deploy\"'" < "$(PACK)"
