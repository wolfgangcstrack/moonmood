local slack = {}

local emoji = {
  ":new_moon:", ":waxing_crescent_moon:", ":first_quarter_moon:",
  ":waxing_gibbous_moon:", ":full_moon:", ":waning_gibbous_moon:",
  ":last_quarter_moon:", ":waning_crescent_moon:",
}
local ids = { [":moon:"] = 3 }
for i, name in ipairs(emoji) do ids[name] = i - 1 end

-- Only expose known errors, never arbitrary response text.
local errors = {
  must_clear_both_status_text_and_status_emoji = "blank_text_rejected",
  invalid_emoji_not_allowed = "invalid_emoji",
  invalid_emoji = "invalid_emoji",
  missing_scope = "missing_scope",
  token_revoked = "token_revoked",
  token_expired = "token_expired",
  invalid_auth = "invalid_auth",
  ratelimited = "rate_limited",
}

local function status(response, code)
  if response == nil then return nil, code end
  if type(response) ~= "table" then return nil, "invalid_response" end
  if response.ok == false then return nil, errors[response.error] or "slack_error" end
  local p = response.profile
  if response.ok ~= true or response.error ~= nil or type(p) ~= "table"
      or type(p.status_text) ~= "string" or type(p.status_emoji) ~= "string"
      or type(p.status_expiration) ~= "number" or not math.tointeger(p.status_expiration) then
    return nil, "invalid_response"
  end
  if p.status_text ~= "" or p.status_expiration ~= 0 then return {kind = "protected"} end
  if p.status_emoji == "" then return {kind = "empty"} end
  local id = ids[p.status_emoji]
  if id == nil then return {kind = "protected"} end
  return {kind = "moon", id = id}
end

function slack.read(transport)
  return status(transport.request("slack_read", nil))
end

function slack.write(transport, phase)
  local id = phase.id
  if type(id) ~= "number" or not emoji[id + 1] then return nil, "invalid_phase" end
  local result, code = status(transport.request("slack_write", {
    profile = {status_text = "", status_emoji = emoji[id + 1], status_expiration = 0},
  }))
  if not result then return nil, code end
  if result.kind ~= "moon" or result.id ~= id then return nil, "status_mismatch" end
  return true
end

return slack
