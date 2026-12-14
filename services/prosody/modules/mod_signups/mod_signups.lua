-- Self-signups: an account made on the signup page (SIGNUP=gated, through
-- Authentik's mod_invites_api token) or by open signup (SIGNUP=open, no
-- invite) gets the secondary role "signup" and joins one members-only group
-- chat, signups@conference.DOMAIN, whose owners are the server's admins.
-- Accounts from an admin's invite, prosodyctl adduser or a circle invite are
-- left alone.
local usermanager = require "prosody.core.usermanager";
local st = require "prosody.util.stanza";

local host = module.host;
local muc_host = "conference." .. host;
local room_jid = "signups@" .. muc_host;
local ROLE = "signup";
local XMLNS_BM2 = "urn:xmpp:bookmarks:1";

local mod_pep = module:depends("pep");

local function get_room()
	local muc = prosody.hosts[muc_host] and prosody.hosts[muc_host].modules.muc;
	if not muc then
		return nil, "no group chat host " .. muc_host;
	end
	local room = muc.get_room_from_jid(room_jid);
	if room then return room; end
	room = muc.create_room(room_jid);
	if not room then
		return nil, "could not make " .. room_jid;
	end
	room:set_public(false);
	room:set_persistent(true);
	room:set_members_only(true);
	room:set_allow_member_invites(false);
	room:set_name("Signups");
	room:save(true);
	module:log("info", "Made the signups chat %s", room_jid);
	return room;
end

-- The same bookmark mod_groups_muc_bookmarks writes for a circle's chat:
-- apps show the chat and join it at login. An existing bookmark is kept.
local function bookmark(username, room)
	local user_jid = username .. "@" .. host;
	local service = mod_pep.get_pep_service(username);
	local ok, items = service:get_items(XMLNS_BM2, user_jid);
	if ok and items and items[room.jid] then return; end
	local item = st.stanza("item", { xmlns = "http://jabber.org/protocol/pubsub"; id = room.jid })
		:tag("conference", { xmlns = XMLNS_BM2; name = room:get_name(); autojoin = "true" });
	local done, err = service:publish(XMLNS_BM2, user_jid, room.jid, item, {
		["persist_items"] = true;
		["max_items"] = "max";
		["send_last_published_item"] = "never";
		["access_model"] = "whitelist";
	});
	if not done then
		module:log("error", "Could not bookmark %s for %s: %s", room.jid, user_jid, err);
	end
end

-- Every admin (prosody:admin or prosody:operator, the ADMINS line) owns the
-- chat. No bookmark: an admin is not in the chat, so members do not see
-- them, until they join it by its address. Run at each start, so a new
-- admin is added; a removed admin stays owner until removed in an app.
local function setup()
	local room, err = get_room();
	if not room then
		module:log("error", "Signups chat: %s", err);
		return;
	end
	local seen = {};
	for _, role in ipairs({ "prosody:operator", "prosody:admin" }) do
		for _, username in ipairs(usermanager.get_users_with_role(role, host) or {}) do
			if not seen[username] and usermanager.user_exists(username, host) then
				seen[username] = true;
				room:set_affiliation(true, username .. "@" .. host, "owner");
			end
		end
	end
end

if prosody.start_time then
	setup();
else
	module:hook_global("server-started", setup, -10);
end

local function self_signup(event)
	local invite = event.validated_invite or (event.session and event.session.validated_invite);
	if not invite then
		return true; -- open signup: no invite at all
	end
	local source = invite.additional_data and invite.additional_data.source;
	return type(source) == "string" and source:match("^api/token/") ~= nil;
end

module:hook("user-registered", function (event)
	if not self_signup(event) then return; end
	local username = event.username;
	local ok, role, err = pcall(usermanager.add_user_secondary_role, username, host, ROLE);
	if not ok or not role then
		module:log("error", "Could not give %s@%s the role %s: %s", username, host, ROLE, tostring(ok and err or role));
	end
	local room, room_err = get_room();
	if not room then
		module:log("error", "Signups chat: %s", room_err);
		return;
	end
	room:set_affiliation(true, username .. "@" .. host, "member");
	bookmark(username, room);
	module:log("info", "Signup %s@%s: role %s, member of %s", username, host, ROLE, room_jid);
end);
