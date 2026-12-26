local github = require("github")
local fake = require("fake")

return function(root)
  local null = {}
  local function status(emoji)
    return {
      emoji = emoji, message = null, expiresAt = null,
      indicatesLimitedAvailability = false, organization = null,
    }
  end
  local function viewer(s)
    return {data = {viewer = {status = s}}}
  end
  local function changed(emoji, message)
    local s = status(emoji)
    s.message = message
    return {data = {changeUserStatus = {status = s}}}
  end
  local function read(s, kind, id)
    local transport = fake({viewer(s)}, null)
    local result, code = github.read(transport)
    assert(result and result.kind == kind and result.id == id, code or kind)
    local call = transport.calls[1]
    assert(call.operation == "github_read")
    local query = call.payload.query
    assert(query:match("viewer%s*{%s*status%s*{") and query:match("organization%s*{%s*__typename%s*}"))
    for key in pairs(status(null)) do assert(query:find(key, 1, true)) end
  end
  local function fails(fn, response, expected)
    local transport = fake({response}, null)
    local result, code = fn(transport, {id = 4, emoji = "🌕"}, {kind = "empty"})
    assert(result == nil and code == expected, tostring(code))
    assert(#transport.calls == 1)
  end

  for i, pair in ipairs({
    {"🌑", ":new_moon:"}, {"🌒", ":waxing_crescent_moon:"},
    {"🌓", ":first_quarter_moon:"}, {"🌔", ":waxing_gibbous_moon:"},
    {"🌕", ":full_moon:"}, {"🌖", ":waning_gibbous_moon:"},
    {"🌗", ":last_quarter_moon:"}, {"🌘", ":waning_crescent_moon:"},
  }) do
    local phase = {id = i - 1, emoji = pair[1]}
    for _, emoji in ipairs(pair) do
      read(status(emoji), "moon", phase.id)
      local transport = fake({changed(emoji, "")}, null)
      assert(github.write(transport, phase, {kind = "empty"}))
      local call = transport.calls[1]
      assert(call.operation == "github_write")
      local query = call.payload.query
      assert(query:find("$input: ChangeUserStatusInput!", 1, true))
      assert(query:find("changeUserStatus(input: $input)", 1, true))
      assert(query:match("organization%s*{%s*__typename%s*}"))
      for key in pairs(status(null)) do assert(query:find(key, 1, true)) end
      assert(not query:find(phase.emoji, 1, true))
      local input = call.payload.variables.input
      assert(input.emoji == phase.emoji)
      for key in pairs(input) do assert(key == "emoji") end
    end
  end
  read(status(":moon:"), "moon", 3)
  assert(github.write(fake({changed(":moon:", null)}, null), {id = 3, emoji = "🌔"}, {kind = "empty"}))
  read(null, "empty")
  read(status(null), "empty")
  read(status(""), "empty")
  for key, value in pairs({
    organization = {__typename = "Organization"}, indicatesLimitedAvailability = true,
    expiresAt = "2030-01-01T00:00:00Z",
  }) do
    for _, emoji in ipairs({null, "🌕"}) do
      local s = status(emoji)
      s[key] = value
      read(s, "protected")
    end
  end
  read(status(":calendar:"), "other")
  read(status("🌝"), "other")
  local sync = require("sync")
  local full = {id = 4, emoji = "🌕"}
  local text = '  Working on "Lua" 🌱  '
  for _, emoji in ipairs({null, ":coffee:", "🌗"}) do
    local s = status(emoji)
    s.message = text
    local t = fake({viewer(s), viewer(s), changed("🌕", text)}, null)
    local ok, outcome = sync(github, t, full, true)
    assert(ok and outcome == "updated")
    local payload = t.calls[3].payload
    assert(payload.variables.input.message == text and not payload.query:find(text, 1, true))
    local lost = fake({viewer(s), viewer(s), changed("🌕", "")}, null)
    assert(not sync(github, lost, full, true))
    for _, key in ipairs({"message", "emoji"}) do
      local edited = status(emoji)
      edited.message = text
      edited[key] = "edited"
      local race = fake({viewer(s), viewer(edited)}, null)
      local skipped, reason = sync(github, race, full, true)
      assert(skipped and reason == "changed" and #race.calls == 2)
    end
  end
  for key in pairs(status(null)) do
    local s = status(null)
    s[key] = nil
    fails(github.read, viewer(s), "invalid_response")
    s[key] = 0
    fails(github.read, viewer(s), "invalid_response")
  end
  local restricted = status("🌑")
  restricted.organization = {}
  for _, response in ipairs({{}, {data = null}, {data = {viewer = null}},
      viewer(nil), viewer(false), viewer(restricted)}) do
    fails(github.read, response, "invalid_response")
  end
  for _, fn in ipairs({github.read, github.write}) do
    fails(fn, "http_401", "http_401")
    fails(fn, "timeout", "timeout")
    local partial = fn == github.read and viewer(null) or changed("🌕", "")
    partial.errors = {{message = "private detail"}}
    fails(fn, partial, "graphql_error")
    fails(fn, {errors = partial.errors}, "graphql_error")
  end
  fails(github.write, viewer(null), "invalid_response")
  for _, case in ipairs({
    {{type = "FORBIDDEN"}, "github_forbidden"},
    {{extensions = {code = "INSUFFICIENT_SCOPES"}}, "missing_scope"},
    {{type = "INSUFFICIENT_SCOPES", message = "The 'id' field requires one of the following scopes: ['read:org'], but your token has only been granted the: ['user'] scopes."}, "missing_read_org_scope"},
    {{type = "INSUFFICIENT_SCOPES", message = "The 'changeUserStatus' field requires one of the following scopes: ['user']"}, "missing_user_scope"},
    {{type = "RATE_LIMITED"}, "rate_limited"},
    {{message = "Resource not accessible by personal access token"}, "github_forbidden"},
    {{type = "private detail", message = "private detail"}, "graphql_error"},
  }) do
    fails(github.write, {errors = {case[1]}}, case[2])
  end
  fails(github.write, {data = {changeUserStatus = {status = null}}}, "unverified_write")
  for _, response in ipairs({changed("🌑", ""), changed(nil, ""), changed(null, ""),
      changed("🌕", "busy"), changed("🌕", nil), changed("🌕", false)}) do
    fails(github.write, response, "unverified_write")
  end
  local unused = fake({}, null)
  local result, code = github.write(unused, {id = 4, emoji = "🌑"})
  assert(result == nil and code == "invalid_phase" and #unused.calls == 0)
end
