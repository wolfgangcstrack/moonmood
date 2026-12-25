return function(responses, null)
  local calls = {}
  return {
    null = null or {},
    calls = calls,
    request = function(operation, payload)
      calls[#calls + 1] = {operation = operation, payload = payload}
      local reply = assert(responses[#calls], "unexpected request")
      if type(reply) == "string" then return nil, reply end
      return reply
    end,
  }
end
