local render = require("moon_ascii")
local illumination = require("moon_phase").illumination
local starfield = require("starfield")

return function(degrees, time, width)
  local moon, caption = render(degrees), illumination(degrees)
  if width == nil then return moon .. "\n" .. caption end
  assert(type(width) == "number" and width >= 48 and width <= 512 and width % 1 == 0)

  local offset = (width - 48) // 2
  local padding = (" "):rep(offset)
  local lines = {}
  for line in moon:gmatch("[^\n]+") do
    lines[#lines + 1] = padding .. line
  end

  starfield(time, width * 8, function(x, y, glyph)
    -- Snap to the nearest moon baseline, leaving the caption row clear.
    local row = (y - 28 + 8) // 16
    local col = x // 8
    if row < 0 or row >= 24 or col < 0 or col >= width then return end

    -- Reject any cell touching the disc, even on the blank side of a crescent.
    -- Use the actual padded moon center (odd widths round left).
    local dx = math.max(0, math.abs((col - offset) * 8 + 4 - 192) - 4)
    local dy = math.max(0, math.abs(row * 16 + 8 - 192) - 8)
    if dx * dx + dy * dy <= 192^2 then return end

    local line = lines[row + 1]
    lines[row + 1] = line:sub(1, col) .. (" "):rep(math.max(0, col - #line))
      .. glyph .. line:sub(col + 2)
  end)

  lines[25] = (" "):rep((width - #caption) // 2) .. caption
  return table.concat(lines, "\n")
end
