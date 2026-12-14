-- Called by fluent-bit.conf. Return 2: record changed, time kept.
local prefix = (os.getenv("PROJECT") or "") .. "-"

-- xmpp-megabox-edge-1 -> edge; host lines: the program name.
-- One-off containers get a new name each run; a fixed name keeps the
-- service list short: xmpp-megabox-authentik-db-run-0d2638beef9d ->
-- authentik-db-run; docker run's angry_chatelet (allinurl/goaccess) ->
-- run-goaccess.
function classify(tag, ts, r)
  local c = r["CONTAINER_NAME"]
  local s
  if c and c:sub(1, #prefix) == prefix then
    s = (c:sub(#prefix + 1):gsub("%-run%-%x+$", "-run"):gsub("%-%d+$", ""))
  elseif c then
    local i = (r["IMAGE_NAME"] or ""):match("([^/]+)$")
    s = "run-" .. (i and i:gsub("[:@].*$", "") or "unknown")
  end
  r["service"] = s or c or r["SYSLOG_IDENTIFIER"] or r["_COMM"] or "unknown"
  r["area"] = "journal"
  return 2, ts, r
end

local routes = {
  { ":5223$", "xmpp-client" },
  { ":5270$", "xmpp-server" },
  { ":8443$", "web" },
  { ":5349$", "turns" },
  { "%.certs:443$", "acme" },
}

function kinds(tag, ts, r)
  if r["route"] then
    r["kind"] = "stream"
    r["route_kind"] = "other"
    for _, x in ipairs(routes) do
      if r["route"]:find(x[1]) then r["route_kind"] = x[2]; break end
    end
  elseif r["rule"] then
    r["kind"] = "anubis"
  elseif r["referer"] then
    r["kind"] = "http"
  elseif r["auth_error"] then
    r["kind"] = "auth_failed"
  else
    return 0, ts, r
  end
  return 2, ts, r
end
