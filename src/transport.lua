local json = require("dkjson")
local valid_token = require("credentials")
local transport = { null = json.null }

local endpoints = {
  github_read = "https://api.github.com/graphql",
  github_write = "https://api.github.com/graphql",
  slack_read = "https://slack.com/api/users.profile.get",
  slack_write = "https://slack.com/api/users.profile.set",
}

-- dkjson accepts comments, missing separators, duplicate keys and non-JSON
-- escapes. Enforce the wire grammar here and use dkjson for scalar decoding.
local function decode(body)
  local pos = 1
  local function take(pattern)
    local after = body:match("^" .. pattern .. "()", pos)
    if after then pos = after end
    return after
  end
  local function space() take("[ \r\n\t]*") end
  local function scalar()
    local start = pos
    if take('"') then
      while true do
        pos = assert(body:find('["\\%z\1-\31]', pos))
        if take('"') then break end
        assert(take('\\["\\/bfnrt]') or take("\\u%x%x%x%x"))
      end
    elseif not (take("true") or take("false") or take("null")) then
      take("%-")
      assert(take("0") or take("[1-9]%d*"))
      if take("%.") then assert(take("%d+")) end
      if take("[eE]") then assert(take("[+-]?%d+")) end
    end
    local value, after, err = json.decode(body, start, json.null)
    assert(not err and after == pos)
    if type(value) == "string" then assert(utf8.len(value)) end
    if type(value) == "number" then assert(value > -math.huge and value < math.huge) end
    return value
  end
  local function parse(depth)
    assert(depth <= 64)
    space()
    local object = take("{")
    if not object and not take("%[") then return scalar() end
    local close = object and "}" or "%]"
    local result = setmetatable({}, { __jsontype = object and "object" or "array" })
    space()
    if take(close) then return result end
    repeat
      local key = #result + 1
      if object then
        space()
        assert(body:sub(pos, pos) == '"')
        key = scalar()
        space()
        assert(take(":") and result[key] == nil)
      end
      result[key] = parse(depth + 1)
      space()
      if take(close) then return result end
    until not take(",")
    error("invalid_json")
  end
  space()
  assert(body:sub(pos, pos) == "{")
  local result = parse(1)
  space()
  assert(pos == #body + 1)
  return result
end

local function capture(command)
  local pipe = io.popen(command .. " 2>/dev/null", "r")
  if not pipe then return nil end
  local output = pipe:read("a")
  local ok, _, exit = pipe:close()
  if not ok then return nil, exit end
  return output
end

local function supported()
  local version = capture("curl --disable --version") or ""
  local major, minor = version:match("^curl (%d+)%.(%d+)%.")
  return major and (tonumber(major) > 8 or tonumber(major) == 8 and tonumber(minor) >= 3)
end

local curl = [[curl --disable --silent --proto '=https' --max-redirs 0 --connect-timeout 5 --max-time 20 ]]
  .. [[--user-agent moon-phase-status/1 --variable %MOON_TOKEN --expand-header 'Authorization: Bearer {{MOON_TOKEN}}' ]]
  .. [[--write-out '\n%{http_code}' ]]

local function send(directory, payload, url)
  local quoted = "'" .. directory:gsub("'", "'\\''") .. "'"
  -- io.open inherits the caller's umask, so create the file privately first.
  assert(os.execute("(umask 077 && : > " .. quoted .. "/request.json) 2>/dev/null"))
  local file = assert(io.open(directory .. "/request.json", "wb"))
  local written = file:write(payload)
  local closed = file:close()
  assert(written and closed)
  return capture("cd " .. quoted .. " 2>/dev/null && " .. curl
    .. [[--request POST --header 'Content-Type: application/json' --data-binary @request.json ]] .. url)
end

local function post(payload, url)
  local path = capture([[umask 077 && mktemp -d "${TMPDIR:-/tmp}/moon.XXXXXXXXXX"]])
  if not path then return nil end
  local directory = path:gsub("\n$", "")
  local ok, response, exit = pcall(send, directory, payload, url)
  os.remove(directory .. "/request.json")
  if not os.remove(directory) or not ok then return nil end
  return response, exit
end

function transport.request(operation, payload)
  local url = endpoints[operation]
  if not url then return nil, "invalid_operation" end
  local token = os.getenv("MOON_TOKEN")
  if not valid_token(operation:match("^(%a+)_"), token) then return nil, "invalid_token" end
  local encoded
  if operation == "slack_read" then
    if payload ~= nil then return nil, "invalid_payload" end
  else
    local ok, body = pcall(json.encode, payload)
    if not ok or body:sub(1, 1) ~= "{" or not utf8.len(body) then return nil, "invalid_payload" end
    encoded = body
  end
  if not supported() then return nil, "curl_version" end
  local output, exit
  if encoded then
    output, exit = post(encoded, url)
  else
    output, exit = capture(curl .. "--request GET " .. url)
  end
  if not output then return nil, exit == 28 and "timeout" or "curl_error" end
  local status = output:match("\n(%d%d%d)$")
  if status == "401" then return nil, "invalid_auth" end
  if status == "403" then return nil, "http_403" end
  if status == "429" then return nil, "throttled" end
  if not status or not status:match("^2") then return nil, "http_error" end
  local ok, response = pcall(decode, output:sub(1, -5))
  if not ok then return nil, "invalid_json" end
  return response
end

return transport
