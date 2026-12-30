return function()
  local calendar = require("moon_calendar")
  local moon = require("moon_phase")
  local function check(first, month, days)
    local output = calendar(first)
    assert(output:sub(1, 11) == month .. " UTC")
    assert(calendar(first + days * 86400 - 1) == output)
    local count = 0
    for day, emoji in output:gmatch("%s(%d+) (%S+)") do
      count = count + 1
      assert(tonumber(day) == count)
      assert(emoji == moon.at(first + (count - 1) * 86400 + 43200).emoji)
    end
    assert(count == days)
    return output
  end

  local feb = check(1706745600, "2024-02", 29)
  assert(feb:find("\n Sun   Mon   Tue   Wed   Thu   Fri   Sat\n" ..
    (" "):rep(25) .. "1 🌗  2 🌗  3 🌗\n", 1, true))
  check(949363200, "2000-02", 29)
  check(4105123200, "2100-02", 28)
  check(-2678400, "1969-12", 31)
  local april = check(1648771200, "2022-04", 30)
  assert(april:match("30 %S+$"))
end
