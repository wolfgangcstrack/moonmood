-- Reject recognizable credentials for the other service before any request.
-- Prefixes are a guard against mix-ups, not proof that a token is valid.
return function(platform, token)
  if not token or token == "" or token:find("[%s%c]") then return false end
  if platform == "github" then
    return not token:match("^xox") and not token:match("^xapp%-")
  end
  if platform == "slack" then
    return not token:match("^gh%a_") and not token:match("^github_pat_")
  end
  return false
end
