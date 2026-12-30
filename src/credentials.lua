-- Reject recognizable non-GitHub credentials before any request.
-- Prefixes are a guard against mix-ups, not proof that a token is valid.
return function(token)
  if not token or token == "" or token:find("[%s%c]") then return false end
  return not token:match("^xox") and not token:match("^xapp%-")
end
