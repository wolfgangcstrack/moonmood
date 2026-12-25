local slack = require("slack")
local fake = require("fake")
local null = {}

local function reply(emoji, text, expiration)
  return {ok = true, profile = {
    status_emoji = emoji, status_text = text, status_expiration = expiration,
  }}
end

local function read(response, kind, id)
  local t = fake({response}, null)
  local result, err = slack.read(t)
  assert(#t.calls == 1 and t.calls[1].operation == "slack_read" and t.calls[1].payload == nil)
  assert(result and result.kind == kind and result.id == id and err == nil)
end

local function write(response, id, shortcode, expected_error)
  local t = fake({response}, null)
  local ok, err = slack.write(t, {id = id})
  assert(#t.calls == 1 and t.calls[1].operation == "slack_write")
  local body = t.calls[1].payload
  for key in pairs(body) do assert(key == "profile") end
  local p = body.profile
  for key in pairs(p) do
    assert(key == "status_emoji" or key == "status_text" or key == "status_expiration")
  end
  assert(p.status_emoji == shortcode and p.status_text == "" and p.status_expiration == 0)
  if expected_error then
    assert(ok == nil and err == expected_error)
  else
    assert(ok == true and err == nil)
  end
end

local function failure(response, code)
  local result, err = slack.read(fake({response}, null))
  assert(result == nil and err == code)
  write(response, 4, ":full_moon:", code)
end

return function()
  local names = {
    ":new_moon:", ":waxing_crescent_moon:", ":first_quarter_moon:", ":waxing_gibbous_moon:",
    ":full_moon:", ":waning_gibbous_moon:", ":last_quarter_moon:", ":waning_crescent_moon:",
  }
  for i, name in ipairs(names) do
    read(reply(name, "", 0), "moon", i - 1)
    write(reply(name, "", 0), i - 1, name)
  end
  read(reply(":moon:", "", 0), "moon", 3)
  write(reply(":moon:", "", 0), 3, names[4])
  read(reply("", "", 0), "empty")
  for _, response in ipairs({
    reply(":calendar:", "", 0), reply(":spiral_calendar_pad:", "In a meeting", 1900000000),
    reply(":custom:", "", 0), reply("🌕", "", 0), reply("full_moon", "", 0),
    reply("", "busy", 0), reply(names[5], " ", 0), reply(names[5], "", 1),
    reply("", "", 1900000000), reply(names[5], "", -1),
  }) do
    read(response, "protected")
    write(response, 4, names[5], "status_mismatch")
  end
  write(reply("", "", 0), 4, names[5], "status_mismatch")
  write(reply(names[1], "", 0), 4, names[5], "status_mismatch")
  for _, response in ipairs({
    {}, {ok = true}, {ok = true, profile = null}, {ok = true, profile = "bad"},
    {ok = "true", profile = reply("", "", 0).profile},
    {ok = true, error = "unexpected", profile = reply("", "", 0).profile},
    reply(nil, "", 0), reply("", nil, 0), reply("", "", nil),
    reply(null, "", 0), reply("", null, 0), reply("", "", null),
    reply(false, "", 0), reply("", 0, 0), reply("", "", "0"), reply("", "", 0.5),
  }) do failure(response, "invalid_response") end
  for raw, code in pairs({
    missing_scope = "missing_scope", token_revoked = "token_revoked",
    token_expired = "token_expired", invalid_auth = "invalid_auth",
    ratelimited = "rate_limited", invalid_emoji_not_allowed = "invalid_emoji",
    invalid_emoji = "invalid_emoji", must_clear_both_status_text_and_status_emoji = "blank_text_rejected",
    ["private profile text"] = "slack_error",
  }) do
    failure({ok = false, error = raw, profile = reply(names[5], "", 0).profile}, code)
  end
  failure({ok = false}, "slack_error")
  failure("http_429", "http_429")
  failure("timeout", "timeout")
  for _, id in ipairs({-1, 8, 0.5, "4"}) do
    local ok, code = slack.write(fake({}, null), {id = id})
    assert(ok == nil and code == "invalid_phase")
  end
end
