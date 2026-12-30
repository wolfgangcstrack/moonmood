return function(root)
  local function quote(s) return "'" .. s:gsub("'", "'\\''") .. "'" end
  local first = 0
  while arg[first - 1] do first = first - 1 end
  local cmd = quote(arg[first]) .. " -E " .. quote(root .. "tests/cli_driver.lua")
  local function check(scenario, args, exit, expected, token, env)
    local p = assert(io.popen((env or "") .. " MOON_TOKEN=" .. quote(token or "synthetic") .. " " ..
      cmd .. " " .. scenario .. " " .. quote(root .. "moonmood") .. " " .. args .. " 2>&1"))
    local output = p:read("a")
    local _, why, code = p:close()
    assert(why == "exit" and code == exit, scenario .. ": exit " .. code)
    assert(not output:find("synthetic") and not output:find("private detail"))
    assert(output == expected .. "\n", scenario .. ": unexpected CLI output")
  end
  local moon = require("moon_phase")
  local phase = moon.at(1700000000)
  check("offline", "", 0, phase.emoji, "")
  check("offline", "--emoji", 0, phase.emoji, "")
  check("offline", "--text", 0, phase.name, "")
  check("offline", "--next full", 0, "2023-11-27T09:19:44Z", "")
  check("offline", "--next full --at 1700000000", 0, "2023-11-27T09:19:44Z", "")
  check("offline", "--at -1 --next full", 0, "1970-01-22T13:00:43Z", "")
  local calendar = require("moon_calendar")
  check("offline", "--calendar", 0, calendar(1700000000), "")
  check("offline", "--calendar --at 1706745600", 0, calendar(1706745600), "")
  check("offline", "--at -1 --calendar", 0, calendar(-1), "")
  local render = require("moon_ascii")
  local svg = require("moon_svg")
  local next_full = require("next_full")
  local current = svg(phase, next_full(1700000000) - 1700000000, 1700000000)
  check("offline", "--svg", 0, current, "")
  check("offline", "--svg --at 1700000000", 0, current, "")
  check("offline", "--width 416 --svg", 0, current, "")
  check("offline", "--svg --width 960 --at 1700000000", 0,
    svg(phase, next_full(1700000000) - 1700000000, 1700000000, 960), "")
  for _, time in ipairs({1772537400, 1772539365}) do
    check("offline", "--svg --at " .. time, 0, svg(moon.at(time), next_full(time) - time, time), "")
  end
  check("offline", "--ascii", 0, render(phase.degrees) .. "\n2.7% illuminated (waxing)", "")
  local wide = require("terminal_frame")(phase.degrees, 1700000000, 120)
  check("offline", "--ascii --width 120", 0, wide, "")
  check("offline", "--width 120 --animate", 0, wide, "")
  check("interrupt", "--animate --width 120", 130, wide:gsub("\n", "\27[K\n") .. "\27[K")
  local terminal = require("terminal_frame")
  for _, mode in ipairs({"wisps", "passing"}) do
    local options = "--clouds " .. mode .. " --at 1700000000"
    check("offline", options .. " --ascii", 0, terminal(phase.degrees, 1700000000, nil, mode), "")
    local cloudy = terminal(phase.degrees, 1700000000, 120, mode)
    check("offline", "--animate --width 120 " .. options, 0, cloudy, "")
    check("interrupt", "--animate " .. options .. " --width 120", 130, cloudy:gsub("\n", "\27[K\n") .. "\27[K")
    check("offline", "--svg " .. options .. " --width 960", 0,
      svg(phase, next_full(1700000000) - 1700000000, 1700000000, 960, mode), "")
  end
  local function shading(theme, colors, inverted)
    local env = "MOONMOOD_THEME=" .. quote(theme) .. " COLORFGBG=" .. quote(colors)
    check("offline", "--ascii", 0, render(phase.degrees, inverted) .. "\n2.7% illuminated (waxing)", "", env)
  end
  shading("", "0;7", true)
  shading("", "0;default;15", true)
  shading("", "15;0", false)
  shading("", "", false)
  shading("", "0;17", false)
  shading("dark", "0;15", false)
  shading("light", "15;0", true)
  check("offline", "--svg", 0, current, "", "MOONMOOD_THEME=light")
  local past = moon.at(-1)
  check("offline", "--at -1 --svg", 0, svg(past, next_full(-1) + 1, -1), "")
  check("offline", "--at -1", 0, past.emoji, "")
  check("offline", "--emoji --at -1", 0, past.emoji, "")
  check("offline", "--at -1 --text", 0, past.name, "")
  check("offline", "--at -1 --ascii", 0, render(past.degrees) .. "\n49.6% illuminated (waning)", "")
  check("offline", "--animate --at -1", 0, render(past.degrees) .. "\n49.6% illuminated (waning)", "")
  local function frame(degrees)
    local text = render(degrees) .. "\n" .. moon.illumination(degrees)
    return text:gsub("\n", "\27[K\n") .. "\27[K"
  end
  check("interrupt", "--animate", 130, frame(phase.degrees))
  local frames = {}
  for i = 0, 119 do frames[i + 1] = frame((past.degrees + 3 * i) % 360) end
  frames[121] = frames[1]
  check("animate", "--at -1 --animate", 0, table.concat(frames, "\r\27[24A"))
  for i = 0, 120 do
    local degrees = i == 120 and past.degrees or (past.degrees + 3 * i) % 360
    local text = terminal(degrees, -1, 80, "passing", i / 20)
    frames[i + 1] = text:gsub("\n", "\27[K\n") .. "\27[K"
  end
  check("animate", "--at -1 --animate --width 80 --clouds passing", 0, table.concat(frames, "\r\27[24A"))
  for _, args in ipairs({"--at", "--at nan", "--at 1.2", "sync", "sync discord",
      "--ascii --clouds", "--clouds --animate", "--svg --clouds off", "--animate --clouds fog",
      "--clouds passing --ascii --clouds wisps", "--clouds wisps", "--emoji --clouds passing",
      "--text --clouds wisps", "--calendar --clouds passing", "--next full --clouds wisps",
      "sync github --clouds passing",
      "--width 100", "--text --width 100", "--calendar --width 100", "sync github --width 100",
      "--ascii --width", "--animate --width 47", "--ascii --width 513", "--ascii --width 80.5",
      "--svg --width 415", "--svg --width 4097", "--width 800 --svg --width 800", "--svg --width nan",
      "--next", "--next new", "--next full --next full", "--next full --text", "--svg --next full",
      "--next full --at", "sync github --next full",
      "--animate --ascii", "--animate --animate", "sync github --animate",
      "--ascii --emoji", "--both", "sync github --ascii", "--svg --ascii", "--svg --svg", "sync github --svg",
      "--calendar --calendar", "--calendar --svg", "sync github --calendar",
      "--emoji --text", "--text --text", "--at 0 --at 1", "sync github --emoji",
      "sync github --at 0", "sync github --apply extra", "--apply", "sync github --force"}) do
    check("invalid", args, 2, "Usage: moonmood [--emoji | --text | --ascii | --animate | --svg | --calendar | --next full] [--at UNIX_SECONDS]\n" ..
      "       --width N: SVG pixels (416-4096) or ASCII/animation columns (48-512)\n" ..
      "       --clouds wisps|passing: optional for --ascii, --animate, or --svg\n" ..
      "       moonmood sync github [--apply]")
  end
  for _, token in ipairs({"", "synthetic\nheader", " ", "xoxp-synthetic", "xoxe.xoxp-synthetic"}) do
    check("invalid", "sync github", 2, "github invalid_token", token)
  end
  local read = "github_read\n"
  local write = read .. read .. "github_write\n"
  local prefix = "github " .. phase.emoji .. " "
  local apply = "sync github --apply"
  check("empty", "sync github", 0, read .. prefix .. "would_update")
  check("empty", apply, 0, write .. prefix .. "updated")
  check("old", apply, 0, write .. prefix .. "updated")
  check("same", apply, 0, read .. prefix .. "unchanged")
  check("protected", apply, 0, read .. prefix .. "protected")
  check("message", apply, 0, write .. prefix .. "updated")
  check("changed", apply, 0, read .. read .. prefix .. "changed")
  check("failed", apply, 1, read .. prefix .. "read_failed")
  check("exception", apply, 1, read .. "operation_failed")
  check("ambiguous", apply, 1, write .. prefix .. "write_unverified")
  check("denied", apply, 1, write .. prefix .. "github_forbidden")
end
