return function(root)
  local function quote(s) return "'" .. s:gsub("'", "'\\''") .. "'" end
  local first = 0
  while arg[first - 1] do first = first - 1 end
  local cmd = quote(arg[first]) .. " -E " .. quote(root .. "tests/cli_driver.lua")
  local function check(scenario, args, exit, expected, token)
    local p = assert(io.popen("MOON_TOKEN=" .. quote(token or "synthetic") .. " " ..
      cmd .. " " .. scenario .. " " .. quote(root .. "moon.lua") .. " " .. args .. " 2>&1"))
    local output = p:read("a")
    local _, why, code = p:close()
    assert(why == "exit" and code == exit, scenario .. ": exit " .. code)
    assert(not output:find("synthetic") and not output:find("private detail"))
    assert(output == expected .. "\n", scenario .. ": unexpected CLI output")
  end
  local moon = require("moon_phase")
  local phase = moon.at(1700000000)
  check("offline", "", 0, phase.emoji, "")
  check("offline", "--both", 0, phase.emoji .. " " .. phase.name, "")
  check("offline", "--emoji", 0, phase.emoji, "")
  check("offline", "--text", 0, phase.name, "")
  local past = moon.at(-1)
  check("offline", "--at -1", 0, past.emoji, "")
  check("offline", "--at -1 --both", 0, past.emoji .. " " .. past.name, "")
  check("offline", "--emoji --at -1", 0, past.emoji, "")
  check("offline", "--at -1 --text", 0, past.name, "")
  for _, args in ipairs({"--at", "--at nan", "--at 1.2", "sync", "sync discord",
      "--emoji --text", "--text --text", "--at 0 --at 1", "sync github --emoji",
      "sync github --at 0", "sync slack --apply extra", "--apply", "sync github --force"}) do
    check("invalid", args, 2, "Usage: moon.lua [--emoji | --text | --both] [--at UNIX_SECONDS]\n" ..
      "       moon.lua sync (github|slack) [--apply]")
  end
  for _, token in ipairs({"", "synthetic\nheader", " ", "xoxp-synthetic", "xoxe.xoxp-synthetic"}) do
    check("invalid", "sync github", 2, "github invalid_token", token)
  end
  for _, token in ipairs({"ghp_synthetic", "github_pat_synthetic"}) do
    check("invalid", "sync slack", 2, "slack invalid_token", token)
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
  check("empty", "sync slack", 0, "slack_read\nslack " .. phase.emoji .. " would_update")
  local slack = "slack_read\nslack_read\nslack_write\nslack " .. phase.emoji .. " "
  check("empty", "sync slack --apply", 0, slack .. "updated")
  check("reject", "sync slack --apply", 1, slack .. "blank_text_rejected")
end
