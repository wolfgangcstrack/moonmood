local moon_phase = {}

local names = {
  "New Moon", "Waxing Crescent", "First Quarter", "Waxing Gibbous",
  "Full Moon", "Waning Gibbous", "Last Quarter", "Waning Crescent",
}
local emojis = { "🌑", "🌒", "🌓", "🌔", "🌕", "🌖", "🌗", "🌘" }

function moon_phase.classify(degrees)
  return math.floor((degrees + 22.5) / 45) % 8
end

local function sin(degrees)
  return math.sin(math.rad(degrees))
end

function moon_phase.illumination(degrees)
  local lit = 50 * (1 - math.cos(math.rad(degrees)))
  return ("%.1f%% illuminated (%s)"):format(lit, degrees < 180 and "waxing" or "waning")
end

-- Truncated longitude series; see docs/accuracy.md for scope and sources.
function moon_phase.at(unix_seconds)
  local d = unix_seconds / 86400 - 10957.5
  local L = 218.31645 + 13.17639648 * d -- lunar mean longitude
  local S = 280.46646 + 0.98564736 * d -- solar mean longitude
  local M = 357.52911 + 0.98560028 * d -- solar mean anomaly
  local P = 134.96340 + 13.06499295 * d -- lunar mean anomaly
  local D = 297.85019 + 12.19074912 * d -- mean elongation
  local F = 93.27210 + 13.22935024 * d -- lunar argument of latitude
  local moon = L + 6.289 * sin(P) + 1.274 * sin(2*D - P) + 0.658 * sin(2*D)
    + 0.214 * sin(2*P) - 0.186 * sin(M) - 0.114 * sin(2*F)
  local sun = S + 1.915 * sin(M) + 0.020 * sin(2*M)
  local degrees = (moon - sun) % 360
  local id = moon_phase.classify(degrees)
  return { id = id, degrees = degrees, name = names[id + 1], emoji = emojis[id + 1] }
end

return moon_phase
