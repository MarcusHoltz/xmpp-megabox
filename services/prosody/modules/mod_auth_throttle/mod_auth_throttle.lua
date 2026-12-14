local st = require "prosody.util.stanza";
local new_throttle = require "prosody.util.throttle".create;
local now = require "prosody.util.time".now;

local xmlns_sasl = "urn:ietf:params:xml:ns:xmpp-sasl";
local throttles = module:shared("throttles");

local function throttle(ip)
	local t = throttles[ip];
	if not t then
		t = new_throttle(5, 30);
		throttles[ip] = t;
	end
	return t;
end

local function check(xmlns)
	return function (event)
		local origin = event.origin;
		if origin.type ~= "c2s_unauthed" then return end
		if not throttle(origin.ip):peek(1) then
			origin.log("warn", "Too many failed logins from %s", origin.ip);
			origin.send(st.stanza("failure", { xmlns = xmlns })
				:tag("temporary-auth-failure", { xmlns = xmlns_sasl }));
			return true;
		end
	end
end

module:hook("stanza/" .. xmlns_sasl .. ":auth", check(xmlns_sasl), 10);
module:hook("stanza/urn:xmpp:sasl:2:authenticate", check("urn:xmpp:sasl:2"), 10);

module:hook("authentication-failure", function (event)
	local t = throttle(event.session.ip);
	t:update();
	t:poll(1);
end);

module:hourly("forget idle addresses", function ()
	local old = now() - 86400;
	for ip, t in pairs(throttles) do
		if t.t < old then
			throttles[ip] = nil;
		end
	end
end);
