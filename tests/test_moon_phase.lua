local phase = require("moon_phase")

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

return function(root)
  test_display()
  local count, total, maximum, previous = 0, 0, 0, 0
  for line in io.lines(root .. "tests/fixtures/astronomy/usno-2025-2027.txt") do
    local seconds, angle = line:match("^(%d+) (%d+)$")
    local reference, target = tonumber(seconds), tonumber(angle)
    count = count + 1
    assert(reference > previous and target == count * 90 % 360, line)
    previous = reference
    assert(phase.at(reference).id == target / 45, line)
    local minutes = math.abs(crossing(reference, target) - reference) / 60
    total = total + minutes
    maximum = math.max(maximum, minutes)
  end
  assert(count == 148)
  local mean = total / count
  print(("USNO: %d events, mean absolute %.3f min, maximum %.3f min"):format(count, mean, maximum))
  assert(mean < 15 and maximum < 45, "lunar timing error exceeds tolerance")
end
