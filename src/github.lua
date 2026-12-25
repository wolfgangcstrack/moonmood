local github = {}

local read_query = [[
  query {
    viewer {
      status {
        emoji
        message
        expiresAt
        indicatesLimitedAvailability
        organization { id }
      }
    }
  }
]]

local mutation = [[
  mutation($input: ChangeUserStatusInput!) {
    changeUserStatus(input: $input) {
      status { emoji message }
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

local function request_status(transport, operation, payload, field)
  local reply, code = transport.request(operation, payload)
  if reply == nil then return nil, code end
  if type(reply) ~= "table" then return nil, "invalid_response" end
  -- GraphQL may return usable-looking partial data alongside errors.
  if reply.errors ~= nil then return nil, "graphql_error" end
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
      or (org ~= null and (type(org) ~= "table" or type(org.id) ~= "string" or org.id == "")) then
    return nil, "invalid_response"
  end

  -- Omitting organizationId on a write would make a restricted status public.
  if org ~= null or status.indicatesLimitedAvailability or status.expiresAt ~= null
      or (status.message ~= null and status.message ~= "") then
    return {kind = "protected"}
  end
  if status.emoji == null or status.emoji == "" then return {kind = "empty"} end
  local id = ids[status.emoji]
  if id == nil then return {kind = "protected"} end
  return {kind = "moon", id = id}
end

function github.write(transport, phase)
  if type(phase.id) ~= "number" or not phase.emoji or moons[phase.id + 1] ~= phase.emoji then
    return nil, "invalid_phase"
  end
  local status, code = request_status(transport, "github_write", {
    query = mutation,
    variables = {input = {emoji = phase.emoji}},
  }, "changeUserStatus")
  if status == nil then return nil, code end
  if type(status) ~= "table" or ids[status.emoji] ~= phase.id
      or (status.message ~= transport.null and status.message ~= "") then
    return nil, "unverified_write"
  end
  return true
end

return github
