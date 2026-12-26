local github = {}

local read_query = [[
  query {
    viewer {
      status {
        emoji
        message
        expiresAt
        indicatesLimitedAvailability
        organization { __typename }
      }
    }
  }
]]

local mutation = [[
  mutation($input: ChangeUserStatusInput!) {
    changeUserStatus(input: $input) {
      status { emoji message expiresAt indicatesLimitedAvailability organization { __typename } }
    }
  }
]]

local moons = { "🌑", "🌒", "🌓", "🌔", "🌕", "🌖", "🌗", "🌘" }
local ids = { [":moon:"] = 3 }
for i, name in ipairs({
  ":new_moon:", ":waxing_crescent_moon:", ":first_quarter_moon:", ":waxing_gibbous_moon:",
  ":full_moon:", ":waning_gibbous_moon:", ":last_quarter_moon:", ":waning_crescent_moon:",
}) do
  ids[name], ids[moons[i]] = i - 1, i - 1
end

local error_types = {
  FORBIDDEN = "github_forbidden",
  INSUFFICIENT_SCOPES = "missing_scope",
  RATE_LIMITED = "rate_limited",
  UNAUTHORIZED = "invalid_auth",
  UNPROCESSABLE = "github_unprocessable",
  VALIDATION_FAILED = "github_validation_failed",
}

local function graphql_error(errors)
  local first = type(errors) == "table" and errors[1]
  if type(first) ~= "table" then return "graphql_error" end
  local extension = type(first.extensions) == "table" and first.extensions.code
  if first.message == "Resource not accessible by personal access token" then
    return "github_forbidden"
  end
  local code = error_types[first.type] or error_types[extension] or "graphql_error"
  if code == "missing_scope" and type(first.message) == "string" then
    -- Match only the required scopes, never the list of granted scopes.
    local required = first.message:match("requires one of the following scopes: %['([^']+)'%]")
    if required == "user" then return "missing_user_scope" end
    if required == "read:org" then return "missing_read_org_scope" end
  end
  return code
end

local function request_status(transport, operation, payload, field)
  local reply, code = transport.request(operation, payload)
  if reply == nil then return nil, code end
  if type(reply) ~= "table" then return nil, "invalid_response" end
  -- GraphQL may return usable-looking partial data alongside errors.
  if reply.errors ~= nil then return nil, graphql_error(reply.errors) end
  local parent = type(reply.data) == "table" and reply.data[field]
  if type(parent) ~= "table" or parent.status == nil then
    return nil, "invalid_response"
  end
  return parent.status
end

function github.read(transport)
  local status, code = request_status(transport, "github_read", {query = read_query}, "viewer")
  if status == nil then return nil, code end
  local null = transport.null
  if status == null then return {kind = "empty"} end
  if type(status) ~= "table" then return nil, "invalid_response" end

  local org = status.organization
  if (status.emoji ~= null and type(status.emoji) ~= "string")
      or (status.message ~= null and type(status.message) ~= "string")
      or (status.expiresAt ~= null and type(status.expiresAt) ~= "string")
      or type(status.indicatesLimitedAvailability) ~= "boolean"
      or (org ~= null and (type(org) ~= "table" or org.__typename ~= "Organization")) then
    return nil, "invalid_response"
  end

  -- Omitting organizationId on a write would make a restricted status public.
  if org ~= null or status.indicatesLimitedAvailability or status.expiresAt ~= null then
    return {kind = "protected"}
  end
  local state = {kind = "empty", emoji = status.emoji, message = status.message}
  if status.emoji ~= null and status.emoji ~= "" then
    state.id = ids[status.emoji]
    state.kind = state.id and "moon" or "other"
  end
  return state
end

function github.write(transport, phase, state)
  if type(phase.id) ~= "number" or not phase.emoji or moons[phase.id + 1] ~= phase.emoji then
    return nil, "invalid_phase"
  end
  if not state or state.kind == "protected" then return nil, "invalid_status" end
  -- changeUserStatus replaces the status, so explicitly carry forward its text.
  local input = {emoji = phase.emoji}
  if state.message ~= transport.null then input.message = state.message end
  local status, code = request_status(transport, "github_write", {
    query = mutation,
    variables = {input = input},
  }, "changeUserStatus")
  if status == nil then return nil, code end
  if type(status) ~= "table" then return nil, "unverified_write" end
  local returned_message = status.message == transport.null and "" or status.message
  if ids[status.emoji] ~= phase.id
      or status.expiresAt ~= transport.null or status.organization ~= transport.null
      or status.indicatesLimitedAvailability ~= false
      or returned_message ~= (input.message or "") then
    return nil, "unverified_write"
  end
  return true
end

return github
