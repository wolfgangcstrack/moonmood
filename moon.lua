local root = arg[0]:match("^(.*[/])") or "./"
if root:find("[;?]") then
  io.stderr:write("invalid_script_path\n")
  os.exit(2)
end
package.path = root .. "src/?.lua;" .. root .. "vendor/?.lua"
package.cpath = ""

local function usage()
  io.stderr:write("Usage: moon.lua [--emoji | --text | --both] [--at UNIX_SECONDS]\n",
    "       moon.lua sync (github|slack) [--apply]\n")
  return 2
end

local function main()
  local moon = require("moon_phase")
  if arg[1] ~= "sync" then
    local time, format
    local i = 1
    while i <= #arg do
      local option = arg[i]
      if option == "--at" and not time then
        i = i + 1
        local value = arg[i] or ""
        time = value:match("^%-?%d+$") and tonumber(value)
        if math.type(time) ~= "integer" then return usage() end
      elseif (option == "--emoji" or option == "--text" or option == "--both") and not format then
        format = option
      else
        return usage()
      end
      i = i + 1
    end
    local phase = moon.at(time or os.time())
    if format == "--both" then print(phase.emoji .. " " .. phase.name)
    elseif format == "--text" then print(phase.name)
    else print(phase.emoji) end
    return 0
  end

  local platform = arg[2]
  if (platform ~= "github" and platform ~= "slack")
      or not (#arg == 2 or (#arg == 3 and arg[3] == "--apply")) then
    return usage()
  end
  local token = os.getenv("MOON_TOKEN")
  if not require("credentials")(platform, token) then
    io.stderr:write(platform .. " invalid_token\n")
    return 2
  end
  local phase = moon.at(os.time())
  local sync = require("sync")
  local ok, outcome = sync(require(platform), require("transport"), phase, arg[3] == "--apply")
  local stream = ok and io.stdout or io.stderr
  stream:write(platform, " ", phase.emoji, " ", outcome, "\n")
  return ok and 0 or 1
end

local ok, code = pcall(main)
if not ok then
  io.stderr:write("operation_failed\n")
  os.exit(1)
end
os.exit(code)
