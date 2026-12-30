local phase = require("moon_phase")
local next_full = require("next_full")

local function test_display()
  local names = {
    "New Moon", "Waxing Crescent", "First Quarter", "Waxing Gibbous",
    "Full Moon", "Waning Gibbous", "Last Quarter", "Waning Crescent",
  }
  local emojis = { "🌑", "🌒", "🌓", "🌔", "🌕", "🌖", "🌗", "🌘" }
  for id = 0, 7 do
    for turn = -1, 1 do
      local boundary = 360 * turn + 45 * id + 22.5
      assert(phase.classify(boundary - 1e-8) == id)
      assert(phase.classify(boundary) == (id + 1) % 8)
      assert(phase.classify(boundary + 1e-8) == (id + 1) % 8)
    end
    -- Sample a lunation starting at the January 2025 new moon.
    local p = phase.at(1738154160 + id * 320000)
    assert(p.id == id and p.name == names[id + 1] and p.emoji == emojis[id + 1])
    assert(p.degrees >= 0 and p.degrees < 360)
  end
  for _, degrees in ipairs({ -360, -0.01, 0, 359.99, 360, 720 }) do
    assert(phase.classify(degrees) == 0)
  end
end

local function crossing(reference, target)
  local function offset(t)
    return (phase.at(t).degrees - target + 180) % 360 - 180
  end
  local lo, hi = reference - 86400, reference + 86400
  assert(offset(lo) < 0 and offset(hi) > 0, "missing crossing near " .. reference)
  while hi - lo > 0.001 do
    local mid = (lo + hi) / 2
    if offset(mid) < 0 then lo = mid else hi = mid end
  end
  return (lo + hi) / 2
end

local function check_fixture(root, first, last, expected)
  local path = ("tests/fixtures/astronomy/usno-%d-%d.txt"):format(first, last)
  local years = {}
  for year = first, last do
    years[year] = { count = 0, total = 0, maximum = 0 }
  end
  local count, total, maximum, previous = 0, 0, 0, 0
  for line in io.lines(root .. path) do
    local seconds, angle = line:match("^(%d+) (%d+)$")
    local reference, target = tonumber(seconds), tonumber(angle)
    count = count + 1
    assert(reference > previous and target == count * 90 % 360, line)
    previous = reference
    assert(phase.at(reference).id == target / 45, line)
    if target == 180 then
      local full = next_full(reference - 86400)
      assert(math.type(full) == "integer" and math.abs(full - reference) < 45 * 60, line)
      assert(phase.at(full - 1).degrees < 180 and phase.at(full).degrees >= 180)
      assert(next_full(full - 1) == full)
      local following = next_full(full)
      assert(following > full + 28 * 86400 and following < full + 31 * 86400)
      assert(next_full(full + 1) == following)
    end
    local minutes = math.abs(crossing(reference, target) - reference) / 60
    local stats = assert(years[os.date("!*t", reference).year], line)
    stats.count = stats.count + 1
    stats.total = stats.total + minutes
    stats.maximum = math.max(stats.maximum, minutes)
    total = total + minutes
    maximum = math.max(maximum, minutes)
  end
  assert(count == expected, "incomplete fixture: " .. path)
  local worst_mean, worst_year = 0, first
  for year = first, last do
    local stats = years[year]
    assert(stats.count >= 49 and stats.count <= 50, "unexpected phase count in " .. year)
    local mean = stats.total / stats.count
    assert(mean < 15 and stats.maximum < 45,
      ("USNO %d: mean %.3f min (limit 15), maximum %.3f min (limit 45)")
        :format(year, mean, stats.maximum))
    if mean > worst_mean then worst_mean, worst_year = mean, year end
  end
  print(("USNO %d–%d: %d events, mean absolute %.3f min, maximum %.3f min, worst annual mean %.3f min (%d)")
    :format(first, last, count, total / count, maximum, worst_mean, worst_year))
end

return function(root)
  test_display()
  assert(not pcall(next_full, math.maxinteger))
  check_fixture(root, 2025, 2027, 148)
  check_fixture(root, 2028, 2100, 3612)
end
