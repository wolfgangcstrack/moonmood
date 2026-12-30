-- Run the actual entry point with a frozen clock and no network transport.
local scenario = table.remove(arg, 1)
arg[0] = table.remove(arg, 1)
os.time = function() return 1700000000 end
if scenario == "animate" or scenario == "interrupt" then
  local first = true
  os.execute = function(command)
    if first then
      first = false
      assert(command:find("-t 1", 1, true))
    else
      assert(command == "exec sleep 0.05")
      if scenario == "interrupt" then return nil, "signal", 2 end
    end
    return true, "exit", 0
  end
end
local null, reads = {}, 0
local function request(operation, payload)
  io.write(operation, "\n")
  io.flush()
  if scenario == "exception" then error("private detail") end
  if scenario == "failed" then return nil, "private detail" end
  local phase = require("moon_phase").at(os.time())
  local writing = operation:match("_write$")
  if writing and scenario == "denied" then
    return {errors = {{type = "FORBIDDEN", message = "private detail"}}}
  end
  if writing and scenario == "ambiguous" then return nil, "private detail" end
  if not writing then reads = reads + 1 end
  local protected = scenario == "protected" or (scenario == "changed" and reads == 2)
  local text = protected and "private detail" or ""
  if scenario == "message" then
    text = "private detail"
    if writing then assert(payload.variables.input.message == text) end
  end
  local emoji = ""
  if writing or scenario == "same" then emoji = phase.emoji end
  if scenario == "old" and not writing then
    emoji = phase.id == 0 and "🌕" or "🌑"
  end
  if operation == "slack_read" or operation == "slack_write" then
    if writing and scenario == "reject" then
      return {ok = false, error = "must_clear_both_status_text_and_status_emoji"}
    end
    return {ok = true, profile = {status_text = text, status_expiration = 0,
      status_emoji = writing and payload.profile.status_emoji or ""}}
  end
  local status = {emoji = emoji, message = text, expiresAt = null,
    organization = null, indicatesLimitedAvailability = scenario == "protected"}
  if writing then return {data = {changeUserStatus = {status = status}}} end
  if emoji == "" and text == "" then status = null end
  return {data = {viewer = {status = status}}}
end
package.preload.transport = function() return {request = request, null = null} end
dofile(arg[0])
