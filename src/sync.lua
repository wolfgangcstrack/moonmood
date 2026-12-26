local known = {
  missing_user_scope = true, missing_read_org_scope = true,
  blank_text_rejected = true, missing_scope = true, token_revoked = true,
  token_expired = true, invalid_auth = true, rate_limited = true, invalid_emoji = true,
  github_forbidden = true, github_unprocessable = true, github_validation_failed = true,
  graphql_error = true, http_403 = true, http_error = true, throttled = true,
  timeout = true, curl_error = true, curl_version = true, invalid_json = true,
  invalid_response = true, invalid_payload = true,
}

local function observe(adapter, transport)
  local state, code = adapter.read(transport)
  if state == nil and known[code] then return nil, code end
  if type(state) ~= "table" then return nil end
  if state.kind == "protected" or state.kind == "empty" then return state end
  if state.kind == "other" and type(state.emoji) == "string" then return state end
  if state.kind == "moon" and math.type(state.id) == "integer"
      and state.id >= 0 and state.id < 8 then
    return state
  end
end

return function(adapter, transport, phase, apply)
  local before, reason = observe(adapter, transport)
  if before == nil then return nil, reason or "read_failed" end
  if before.kind == "protected" then return true, "protected" end
  if before.id == phase.id then return true, "unchanged" end
  if apply ~= true then return true, "would_update" end

  local current, error_code = observe(adapter, transport)
  if current == nil then return nil, error_code or "read_failed" end
  if current.kind ~= before.kind or current.id ~= before.id
      or current.message ~= before.message or current.emoji ~= before.emoji then
    return true, "changed"
  end
  local written, code = adapter.write(transport, phase, current)
  if written ~= true then return nil, known[code] and code or "write_unverified" end
  return true, "updated"
end
