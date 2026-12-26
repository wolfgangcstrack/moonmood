local root, mode = ...
package.path = root .. "src/?.lua;" .. root .. "vendor/?.lua"
package.cpath = ""
local transport = require("transport")
local json = require("dkjson")
local request = transport.request
local function fails(expected, ...)
  local value, code = request(...)
  assert(value == nil and code == expected, expected)
end
if mode == "wrong_service" then
  fails("invalid_token", "github_read", {query = "unused"})
  return
elseif mode ~= "normal" then
  fails(mode, "slack_read", nil)
  return
end

local dir = assert(os.getenv("FAKE_CURL_DIR"))
local function write(path, text)
  local f = assert(io.open(path, "wb"))
  assert(f:write(text))
  assert(f:close())
end
local function read(path)
  local f = assert(io.open(path, "rb"))
  local data = f:read("a")
  f:close()
  assert(not data:find(os.getenv("MOON_TOKEN"), 1, true))
  return data
end
local n = 0
local private = [[private text 🌕 ' " \ ; $(: > "$FAKE_CURL_DIR/bad") `echo bad` & | ]] .. "\n"
local payload = { text = private, missing = transport.null }
local urls = {
  github_read = "https://api.github.com/graphql",
  github_write = "https://api.github.com/graphql",
  slack_read = "https://slack.com/api/users.profile.get",
  slack_write = "https://slack.com/api/users.profile.set",
}
local function check(op, body, expected, status, exit)
  n = n + 1
  local prefix = dir .. "/" .. n
  write(prefix .. ".body", body)
  if status then write(prefix .. ".status", status .. "\n") end
  if exit then write(prefix .. ".exit", exit .. "\n") end
  local post = op ~= "slack_read"
  local value, code = request(op, post and payload or nil)
  assert(code == expected and (value ~= nil) == (expected == nil), "case " .. n .. ": " .. tostring(code))
  local args = read(prefix .. ".args")
  local common = {
    "--disable", "--silent", "--proto", "=https", "--max-redirs", "0",
    "--connect-timeout", "5", "--max-time", "20", "--user-agent", "moon-phase-status/1",
    "--variable", "%MOON_TOKEN", "--expand-header", "Authorization: Bearer {{MOON_TOKEN}}",
    "--write-out", "\\n%{http_code}", "--request",
  }
  local method = post and "POST\n--header\nContent-Type: application/json\n--data-binary\n@request.json" or "GET"
  assert(args == table.concat(common, "\n") .. "\n" .. method .. "\n" .. urls[op] .. "\n")
  if post then
    local sent = json.decode(read(prefix .. ".payload"), 1, transport.null)
    assert(sent.text == private and sent.missing == transport.null)
    local permissions = read(prefix .. ".permissions")
    assert(permissions:find("drwx------", 1, true) and permissions:find("-rw-------", 1, true))
    local cwd = read(prefix .. ".cwd"):gsub("\n$", "")
    assert(cwd:find("/moon%.%w+$") and not os.rename(cwd, cwd))
  else
    assert(not io.open(prefix .. ".payload"))
  end
  assert(not io.open(dir .. "/" .. (n+1) .. ".args"))
  return value
end

fails("invalid_operation", "slack_read; exit")
fails("invalid_payload", "slack_read", {})
fails("invalid_payload", "github_read", nil)
fails("invalid_payload", "github_write", { bad = function() end })
local obj = check("github_read", [=[{"status":null,"empty":{},"values":[true,false,0,-2.5e+1],"text":"🌕\n\"\\\uD83C\uDF11"} ]=])
assert(obj.status == transport.null and json.encode(obj.empty) == "{}")
assert(obj.values[1] and obj.values[2] == false and obj.values[4] == -25)
assert(obj.text == '🌕\n"\\🌑')
check("github_write", "{}", nil, 201)
check("slack_write", '{"ok":true}')
check("slack_read", " \r\n{}\t")
check("github_write", "{}", "curl_error", 200, 60)
check("slack_write", "{}", "timeout", 200, 28)
check("slack_read", "private text", "throttled", 429)
check("slack_read", "private text", "invalid_auth", 401)
check("github_write", "private text", "http_403", 403)
for _, status in ipairs({ 301, 500, "000", "xyz" }) do
  check("github_write", "private text", "http_error", status)
end
for _, bad in ipairs({
  "", "null", "[]", "true", "{", "{}{}", "{} private text", '{"x":true,}', '{"a":1 "b":2}',
  '{"a":[1 2]}', '{"a":[1,]}', '{"a":0,"\\u0061":1}', '{"a":01}', '{"a":1.}', '{"a":1e}',
  '{"a":"\\q"}', '{"a":"\\uD800"}', '{"a":"\255"}', '{"a":"\n"}', "{/*comment*/}",
}) do check("slack_read", bad, "invalid_json") end
