local function split(s)
	local v = {};
	for p in (s or ""):gmatch("[^%s,]+") do v[#v+1] = p; end
	return v;
end

local DOMAIN = Lua.assert(ENV_DOMAIN, "DOMAIN is not set in .env");
local ADMIN_EMAIL = Lua.assert(ENV_ADMIN_EMAIL, "ADMIN_EMAIL is not set in .env");
local SIGNUP = ENV_SIGNUP or "open";
local RETENTION = ENV_RETENTION or "2w";
local OBSERVABILITY = ENV_OBSERVABILITY or "off";
local UPLOAD_MAX_MB = Lua.tonumber(ENV_UPLOAD_MAX_MB) or 100;
local UPLOAD_TOTAL_GB = Lua.tonumber(ENV_UPLOAD_TOTAL_GB) or 50;
-- DOMAIN is a bare IPv4 address: one cert, no subdomains
local IP_DOMAIN = DOMAIN:match("^%d+%.%d+%.%d+%.%d+$") ~= nil;

-- wait for make certs
if Lua.prosody.process_type == "prosody" and not Lua.prosody.config_loaded then
	local lfs, socket = Lua.require "lfs", Lua.require "socket";
	local cert = "/etc/prosody/certs/"..DOMAIN..".crt";
	local tries = 0;
	while not lfs.attributes(cert, "mode") do
		tries = tries + 1;
		if tries > 60 then
			Lua.print("No certificate after 5 minutes: run make certs");
			Lua.os.exit(1);
		end
		if tries == 1 then Lua.print("Waiting for "..cert); end
		socket.sleep(5);
	end
end

admins = split((ENV_ADMINS ~= "" and ENV_ADMINS) or ("admin@"..DOMAIN))

network_backend = "epoll"
if ENV_SERVER_IP and ENV_SERVER_IP ~= "" then
	external_addresses = { ENV_SERVER_IP }
end
plugin_paths = { "/usr/local/lib/prosody-modules" }
pidfile = "/run/prosody/prosody.pid"

modules_enabled = {
	"disco"; "roster"; "saslauth"; "tls"; "dialback"; "blocklist";
	"bookmarks"; "carbons"; "pep"; "private"; "smacks"; "vcard4";
	"vcard_legacy"; "limits"; "account_activity"; "cloud_notify";
	"csi_simple"; "invites"; "invites_adhoc"; "invites_register";
	"register"; "ping"; "time"; "uptime"; "version"; "mam";
	"admin_adhoc"; "admin_shell"; "bosh"; "websocket"; "http_altconnect";
	"server_contact_info"; "tombstones"; "mimicking";
	"anti_spam"; "spam_reporting"; "report_forward"; "watch_spam_reports";
	"password_policy"; "sasl2"; "sasl2_bind2"; "sasl2_sm"; "sasl2_fast";
	"client_management"; "cloud_notify_extensions";
	"invites_page"; "invites_register_web"; "register_apps"; "http_libjs";
	"groups_internal"; "groups_muc_bookmarks"; "invites_groups"; "circles";
	"auth_throttle"; "http_health";
}

modules_disabled = {}
if ENV_FEDERATION == "off" then
	modules_disabled: append { "s2s" }
end

-- Accounts from the signup page or open signup carry this secondary role
-- (mod_signups). Registered at every SIGNUP value, so the role stays valid
-- after a change to invite or closed.
custom_roles = { { name = "signup" } }

if SIGNUP == "open" then
	allow_registration = true
	registration_invite_only = false
	modules_enabled: append { "dnsbl", "signups" }
elseif SIGNUP == "invite" then
	allow_registration = true
	registration_invite_only = true
elseif SIGNUP == "closed" then
	allow_registration = false
	modules_enabled: append { "signup_closed" }
	modules_disabled: append { "invites_register_web" }
elseif SIGNUP == "gated" then
	allow_registration = true
	registration_invite_only = true
	modules_enabled: append { "invites_api", "signups" }
else
	Lua.error("SIGNUP="..SIGNUP.." is not supported (open, invite, gated, closed)");
end
allow_user_invites = ENV_USER_INVITES == "on"

local CALLS, WEB, SOCIAL, BRIDGES_ON = false, false, false, false
for _, p in Lua.ipairs(split(ENV_PROFILES)) do
	if p == "calls" then CALLS = true end
	if p == "web" then WEB = true end
	if p == "social" then SOCIAL = true end
	if p == "bridges" then BRIDGES_ON = true end
end
if CALLS then
	local TURN_SECRET = FileLine("/turn-secret/secret")
	modules_enabled: append { "turn_external" }
	turn_external_secret = TURN_SECRET
	turn_external_host = DOMAIN
	turn_external_port = 3478
	turn_external_tcp = true
	turn_external_tls_port = 5349
	if not IP_DOMAIN then
		external_services = {
			{ type = "turns"; transport = "tcp"; host = "turns."..DOMAIN; port = 443;
			  secret = TURN_SECRET };
		}
	end
end
if WEB then
	modules_enabled: append { "conversejs" }
	conversejs_resources = "/usr/local/share/conversejs/dist"
	http_paths = { conversejs = "/web" }
	conversejs_tags = {
		'<link rel="stylesheet" type="text/css" href="/web/theme/site.css"/>';
	}
	-- Log in with the username only: mod_conversejs sets default_domain.
	-- Not locked_domain: it rewrites every contact address onto DOMAIN,
	-- so chats with other servers fail.
	local CONVERSE = {
		-- The site theme lives in services/edge/www/theme/site.css.
		theme = "site";
		dark_theme = "site-dark";
		-- Match the front page composer: emoji, location and upload only.
		visible_toolbar_buttons = {
			call = false;
			clear = false;
			emoji = true;
			location = true;
			spoiler = false;
		};
	}
	if SIGNUP == "invite" or SIGNUP == "gated" then
		-- Converse's "Create an account" signs up without an invite,
		-- which these modes refuse.
		CONVERSE.allow_registration = false
	end
	conversejs_options = CONVERSE
end
if SOCIAL then
	pep_max_items = 10000
end
local BRIDGE_NAMES = { signal = true; whatsapp = true; telegram = true;
	discord = true; matrix = true; mattermost = true; steam = true; irc = true;
	matterbridge = true }
local BRIDGES, BRIDGE_HOSTS, PRIVILEGED = {}, {}, {}
if BRIDGES_ON then
	for _, b in Lua.ipairs(split(ENV_BRIDGES)) do
		if not BRIDGE_NAMES[b] then Lua.error("BRIDGES: "..b.." is not a bridge this repo has") end
		if b ~= "matterbridge" then
			BRIDGES[#BRIDGES+1] = b
			BRIDGE_HOSTS[#BRIDGE_HOSTS+1] = b.."."..DOMAIN
			if b ~= "irc" then
				PRIVILEGED[b.."."..DOMAIN] = {
					roster = "both";
					message = "outgoing";
					iq = {
						["http://jabber.org/protocol/pubsub"] = "both";
						["http://jabber.org/protocol/pubsub#owner"] = "set";
						["urn:xmpp:http:upload:0"] = "get";
					};
				}
			end
		end
	end
	Lua.assert(#split(ENV_BRIDGES) > 0, "PROFILES has bridges, BRIDGES names none")
	if #BRIDGES > 0 then
		component_ports = { 5347 }
		component_interfaces = { "*" }
		modules_enabled: append { "privilege" }
	end
end
password_policy = { length = 10 }

c2s_require_encryption = true
s2s_require_encryption = true
s2s_secure_auth = true
c2s_direct_tls_ports = { 5223 }
c2s_ssl = { protocol = "tlsv1_3" }
if IP_DOMAIN then
	c2s_direct_tls_ssl = { protocol = "tlsv1_3"; certificate = "certs/"..DOMAIN..".crt"; key = "certs/"..DOMAIN..".key" }
	s2s_direct_tls_ssl = { certificate = "certs/"..DOMAIN..".crt"; key = "certs/"..DOMAIN..".key" }
else
	c2s_direct_tls_ssl = { protocol = "tlsv1_3" }
end
s2s_direct_tls_ports = { 5270 }
tls_profile = "intermediate"
tls_profile_version = "6.0"
authentication = "internal_hashed"
disable_sasl_mechanisms = { "PLAIN", "OAUTHBEARER" }
certificates = "certs"

storage = "sql"
sql = { driver = "SQLite3"; database = "prosody.sqlite" }

archive_expires_after = RETENTION
muc_log_expires_after = RETENTION
registration_delete_grace_period = RETENTION
send_legacy_offline_messages_to_mam_clients = true

anti_spam_services = { "xmppbl.org" }
report_forward_to = { "submit@reports.xmppbl.org" }
report_forward_to_origin = true

contact_info = {
	admin = { "mailto:"..ADMIN_EMAIL };
	abuse = { "mailto:"..ADMIN_EMAIL };
}

if ENV_WELCOME_MESSAGE and ENV_WELCOME_MESSAGE ~= "" then
	modules_enabled: append { "welcome" }
	welcome_message = ENV_WELCOME_MESSAGE
end

http_ports = { 5280 }
http_interfaces = { "*" }
https_ports = {}
http_default_host = DOMAIN
consider_websocket_secure = true
consider_bosh_secure = true
trusted_proxies = { "127.0.0.1", "::1", "10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16" }

if OBSERVABILITY == "slim" or OBSERVABILITY == "full" then
	log = { info = "*stdout" }
	modules_enabled: append { "log_auth" }
	log_auth_ips = "failure"
else
	log = { error = "*stdout" }
end
-- full: /metrics for VictoriaMetrics, only from the compose metrics network.
if OBSERVABILITY == "full" then
	statistics = "internal"
	statistics_interval = "manual"
	modules_enabled: append { "http_openmetrics" }
	openmetrics_allow_cidr = "10.254.253.0/29"
end

VirtualHost (DOMAIN)
	http_external_url = "https://"..DOMAIN.."/"
	privileged_entities = PRIVILEGED
	groups_muc_host = "conference."..DOMAIN

Component ("conference."..DOMAIN) "muc"
	modules_enabled = {
		"muc_mam"; "muc_moderation"; "muc_rtbl"; "muc_offline_delivery";
		"muc_auto_reserve_nicks";
	}
	restrict_room_creation = "local"
	muc_room_default_persistent = true
	muc_room_default_public = false
	muc_room_default_allow_member_invites = true
	muc_offline_delivery_default = true
	muc_registration_include_form = true
	muc_rtbls = { "xmppbl.org" }

Component ("upload."..DOMAIN) "http_file_share"
	if IP_DOMAIN then
		http_host = DOMAIN
		http_external_url = "https://"..DOMAIN.."/"
	else
		http_external_url = "https://upload."..DOMAIN.."/"
	end
	http_file_share_size_limit = UPLOAD_MAX_MB * 1024 * 1024 + 16
	http_file_share_expires_after = RETENTION
	if UPLOAD_TOTAL_GB > 0 then
		http_file_share_global_quota = UPLOAD_TOTAL_GB * 1024 * 1024 * 1024
	end
	http_file_share_access = BRIDGE_HOSTS

if SOCIAL then
	Component ("pubsub."..DOMAIN) "pubsub"
		pubsub_max_items = 10000
		expose_publisher = true
		add_permissions = { ["prosody:registered"] = { "pubsub:create-node" } }

	Component ("comments."..DOMAIN) "pubsub"
		expose_publisher = true
		add_permissions = { ["prosody:guest"] = { "pubsub:create-node" } }
end

for _, b in Lua.ipairs(BRIDGES) do
	Component (b.."."..DOMAIN)
		component_secret = FileLine("/bridge-secrets/"..b.."/secret")
		if b ~= "irc" then
			modules_enabled = { "privilege" }
		end
end
