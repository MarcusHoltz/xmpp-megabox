local usermanager = require "prosody.core.usermanager";
local jid_split = require "prosody.util.jid".split;
local jid_bare = require "prosody.util.jid".bare;

local groups = module:depends("groups_internal");
local host = module.host;
local DEFAULT = "default";

local function make_circle(id, name)
	local made, err = groups.create({ name = name }, false, id);
	if not made then
		return nil, "could not make the circle: " .. tostring(err);
	end
	local chat, chat_err = groups.add_group_chat(id, name);
	if not chat then
		groups.delete(id);
		return nil, "could not make the circle's chat: " .. tostring(chat_err);
	end
	return true;
end

local function default_circle()
	if groups.exists(DEFAULT) then return; end
	local ok, err = make_circle(DEFAULT, host);
	if ok then
		module:log("info", "Made the default circle %q", host);
	else
		module:log("error", "Default circle: %s", err);
	end
end

if prosody.start_time then
	default_circle();
else
	module:hook_global("server-started", default_circle, -10);
end

local function is_admin(address)
	local node, h = jid_split(address);
	if not node or h ~= host or not usermanager.user_exists(node, host) then
		return false;
	end
	local role = usermanager.get_user_role(node, host);
	return role and (role.name == "prosody:admin" or role.name == "prosody:operator");
end

module:hook("invite-created", function (invite)
	local data = invite.additional_data;
	if data and (data.groups ~= nil or data.allow_reset ~= nil) then return; end
	local admin = false;
	if invite.type == "roster" then
		admin = is_admin(invite.jid);
	elseif invite.type == "register" and data and type(data.source) == "string" then
		admin = is_admin(jid_bare(data.source));
	end
	if not admin or not groups.exists(DEFAULT) then return; end
	if not data then
		data = {};
		invite.additional_data = data;
	end
	data.groups = { DEFAULT };
end);

local function count(t)
	local n = 0;
	for _ in pairs(t) do n = n + 1; end
	return n;
end

local function circle(id)
	local info = id and groups.get_info(id);
	if not info then
		return nil, "no circle with id " .. tostring(id);
	end
	return info;
end

local function local_account(address)
	local node, h = jid_split(address);
	if not node or h ~= host then
		return nil, tostring(address) .. " is not an account of " .. host .. " (give user@" .. host .. ")";
	end
	if not usermanager.user_exists(node, host) then
		return nil, "no account " .. address;
	end
	return node;
end

local function command(name, desc, args, handler)
	local list = { { name = "host", type = "string" } };
	for _, a in ipairs(args) do
		list[#list + 1] = { name = a, type = "string" };
	end
	module:add_item("shell-command", {
		section = "circle";
		section_desc = "Circles: groups whose members are each other's contacts and share a chat";
		name = name;
		desc = desc;
		args = list;
		host_selector = "host";
		handler = handler;
	});
end

command("list", "List every circle: id, name, members", {}, function (self, _)
	local n = 0;
	for id in groups.groups() do
		local info = groups.get_info(id) or {};
		self.session.print(("%s\t%s\t%d members"):format(id, tostring(info.name), count(groups.get_members(id))));
		n = n + 1;
	end
	return true, n .. " circles";
end);

command("members", "List the members of a circle, one address per line", { "id" }, function (self, _, id)
	local ok, err = circle(id);
	if not ok then return nil, err; end
	local names = {};
	for user in pairs(groups.get_members(id)) do
		names[#names + 1] = user .. "@" .. host;
	end
	table.sort(names);
	for _, a in ipairs(names) do
		self.session.print(a);
	end
	return true, #names .. " members";
end);

command("create", "Make a circle with one chat; the name is fixed", { "id", "name" }, function (_, _, id, name)
	if type(id) ~= "string" or not id:match("^[a-z0-9-]+$") then
		return nil, "id must be lowercase a-z, 0-9 and -";
	end
	if type(name) ~= "string" or not name:match("%S") then
		return nil, "a name is needed";
	end
	if groups.exists(id) then
		return nil, "circle " .. id .. " already exists";
	end
	local made, err = make_circle(id, name);
	if not made then return nil, err; end
	return true, "created " .. id;
end);

command("delete", "Delete a circle and its chat; members keep their contacts", { "id" }, function (_, _, id)
	local ok, err = circle(id);
	if not ok then return nil, err; end
	for user in pairs(groups.get_members(id)) do
		groups.remove_member(id, user);
	end
	local deleted, del_err = groups.delete(id);
	if not deleted then
		return nil, "could not delete " .. id .. ": " .. tostring(del_err);
	end
	return true, "deleted " .. id;
end);

command("add", "Add a local account to a circle", { "id", "user" }, function (_, _, id, address)
	local ok, err = circle(id);
	if not ok then return nil, err; end
	local user, why = local_account(address);
	if not user then return nil, why; end
	if groups.get_members(id)[user] then
		return nil, address .. " is already in " .. id;
	end
	local added, add_err = groups.add_member(id, user);
	if not added then
		return nil, "could not add " .. address .. ": " .. tostring(add_err);
	end
	return true, "added " .. address .. " to " .. id;
end);

command("add_all", "Add every account of the host to a circle", { "id" }, function (_, _, id)
	local ok, err = circle(id);
	if not ok then return nil, err; end
	local members = groups.get_members(id);
	local n = 0;
	for user in usermanager.users(host) do
		if not members[user] then
			local added, add_err = groups.add_member(id, user, true);
			if not added then
				return nil, "could not add " .. user .. "@" .. host .. ": " .. tostring(add_err);
			end
			n = n + 1;
		end
	end
	groups.sync(id);
	return true, n .. " added";
end);

command("remove", "Remove an account from a circle; contacts stay", { "id", "user" }, function (_, _, id, address)
	local ok, err = circle(id);
	if not ok then return nil, err; end
	local user = jid_split(address);
	if not user or not groups.get_members(id)[user] or select(2, jid_split(address)) ~= host then
		return nil, tostring(address) .. " is not in " .. id;
	end
	local removed, rm_err = groups.remove_member(id, user);
	if not removed then
		return nil, "could not remove " .. address .. ": " .. tostring(rm_err);
	end
	return true, "removed " .. address .. " from " .. id;
end);
