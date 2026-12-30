local stars = require("stars")
local sidereal_month = 27.321661 * 86400
local epoch = 1800619879 -- anchor the artwork at the January 2027 full moon
local strip_width = 640

local function visibility(x, y, width)
  local dx = math.abs(x - width / 2)
  -- Fade over eight units at the frame and caption, two at the lunar limb.
  -- Glyph centers sit about five units above their text baselines.
  local margin = math.min(width / 2 - 4 - dx, y - 13, 447 - y, math.max(dx - 144, 409 - y))
  local radius = math.sqrt(dx * dx + (y - 213)^2)
  return math.min(1, margin / 8, (radius - 199) / 2)
end

return function(time, width, emit)
  local cycles = ((time or epoch) - epoch) % sidereal_month / sidereal_month
  local drift = math.floor(cycles * strip_width * 100 + 0.5) / 100
  -- Widen the view equally on both sides of the original 416-unit scene.
  local offset = (width - 416) / 2
  for _, star in ipairs(stars) do
    local start, y, glyph, opacity, period, delay = table.unpack(star)
    for x = (start - drift + offset) % strip_width, width, strip_width do
      local fade = visibility(x, y, width)
      if fade > 0 then emit(x, y, glyph, opacity, period, delay, fade) end
    end
    -- The original strip has no stars between y=148 and 280. Fill that
    -- band in the side margins with a reflected slice of the upper sky.
    if width > 416 and y < 119 then
      local row = 278 - y
      for x = (start - drift + offset + 237) % strip_width, width, strip_width do
        local side = (math.abs(x - width / 2) - 204) / 8
        local fade = math.min(side, visibility(x, row, width))
        if fade > 0 then emit(x, row, glyph, opacity, period, delay, fade) end
      end
    end
  end
end
