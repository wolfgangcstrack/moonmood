local moon = require("moon_phase")
local day = 86400

return function(unix_seconds)
  local lo = assert(math.tointeger(unix_seconds), "expected integer Unix seconds")
  local before = moon.at(lo).degrees < 180
  -- A day is much shorter than either half of a lunation. Only the
  -- waxing-to-waning transition crosses 180; the reverse wraps at 360.
  for _ = 1, 32 do
    assert(lo <= math.maxinteger - day, "timestamp overflow")
    local hi = lo + day
    local waxing = moon.at(hi).degrees < 180
    if before and not waxing then
      while hi - lo > 1 do
        local mid = lo + (hi - lo) // 2
        if moon.at(mid).degrees < 180 then lo = mid else hi = mid end
      end
      return hi
    end
    lo, before = hi, waxing
  end
  error("no full moon within 32 days")
end
