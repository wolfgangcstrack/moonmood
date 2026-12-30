local render = require("moon_ascii")
local illumination = require("moon_phase").illumination
local starfield = require("starfield")

local function add_stars(lines, time, width, offset)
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
end

return function(degrees, time, width, clouds, elapsed)
  local light = require("light_terminal")()
  local moon = render(degrees, light)
  local caption = illumination(degrees)
  if width == nil and not clouds then return moon .. "\n" .. caption end
  local columns = width == nil and 48 or width
  assert(type(columns) == "number" and columns >= 48 and columns <= 512 and columns % 1 == 0)

  local offset = (columns - 48) // 2
  local padding = (" "):rep(offset)
  local lines = {}
  for line in moon:gmatch("[^\n]+") do
    lines[#lines + 1] = padding .. line
  end
  if width then
    add_stars(lines, time, width, offset)
    caption = (" "):rep((width - #caption) // 2) .. caption
  end

  if clouds then
    require("clouds")(clouds, light, time, columns * 8, elapsed or 0, function(x, y, rows)
      local left = (x + 4) // 8
      for i, cloud in ipairs(rows) do
        local line = lines[y + i]
        -- Leading spaces position the bank; interior spaces obscure the sky.
        local first = cloud:find("%S")
        if line and first then
          local start = math.max(0, left + first - 1)
          local stop = math.min(columns, left + #cloud)
          if start < stop then
            lines[y + i] = (line:sub(1, start) .. (" "):rep(math.max(0, start - #line))
              .. cloud:sub(start - left + 1, stop - left) .. line:sub(stop + 1)):gsub(" +$", "")
          end
        end
      end
    end)
  end

  lines[25] = caption
  return table.concat(lines, "\n")
end
