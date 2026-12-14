-- SIGNUP=closed: refuse every new account, from an app or the browser, with
-- or without an invite. mod_invites_register stays loaded, so contact invites
-- between existing accounts keep working.
module:hook("user-registering", function (event)
	event.allowed = false;
	event.reason = "Registration on this server is closed";
end, 1000);
