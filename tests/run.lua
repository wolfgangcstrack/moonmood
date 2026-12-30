local root = arg[0]:match("^(.*[/])tests/run%.lua$") or "./"
package.path = root .. "src/?.lua;" .. root .. "vendor/?.lua;" .. root .. "tests/?.lua"
package.cpath = ""
local files = { "moon_phase", "moon_ascii", "moon_svg", "moon_calendar",
  "transport", "github", "slack", "sync", "cli" }
local function run(file)
  local test = assert(loadfile(root .. file))()
  test(root)
  print("ok " .. file)
end
if #arg > 0 then
  for _, file in ipairs(arg) do run(file) end
else
  for _, name in ipairs(files) do run("tests/test_" .. name .. ".lua") end
end
