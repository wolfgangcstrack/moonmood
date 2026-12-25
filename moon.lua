local root = arg[0]:match("^(.*[/])") or "./"
if root:find("[;?]") then
  io.stderr:write("invalid_script_path\n")
  os.exit(2)
end
package.path = root .. "src/?.lua;" .. root .. "vendor/?.lua"
package.cpath = ""

local function usage()
  io.stderr:write("Usage: moon.lua [--at UNIX_SECONDS | sync (github|slack) [--apply]]\n")
  return 2
end

local function main()
  local moon = require("moon_phase")
  if #arg == 0 or (#arg == 2 and arg[1] == "--at") then
    local time = os.time()
    if arg[2] then
      time = arg[2]:match("^%-?%d+$") and tonumber(arg[2])
      if math.type(time) ~= "integer" then return usage() end
    end
    local phase = moon.at(time)
    print(phase.emoji .. " " .. phase.name)
    return 0
  end

  local platform = arg[2]
  if arg[1] ~= "sync" or (platform ~= "github" and platform ~= "slack")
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
