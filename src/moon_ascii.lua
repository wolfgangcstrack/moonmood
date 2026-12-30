local width, height = 48, 24
local shades = ":-=+*#%@"
local inverse = ".::+**#%@"

-- Stylized lunar seas, in disc coordinates (x, y, radius).
local seas = {
  {-0.31, -0.49, 0.28}, {-0.65, -0.24, 0.23}, {-0.73, 0.04, 0.16},
  {-0.38, 0.18, 0.16}, {-0.12, 0.34, 0.11}, {0.21, -0.43, 0.17},
  {0.39, -0.20, 0.19}, {0.62, -0.05, 0.12}, {0.73, -0.32, 0.10},
}

local function surface(x, y)
  for _, sea in ipairs(seas) do
    if (x - sea[1])^2 + (y - sea[2])^2 < sea[3]^2 then return 0.63 end
  end
  return 1
end

-- Sample each character at 4x4 points to preserve thin crescents.
local function pixel(col, row, sx, sz, inverted)
  local light, area, rim = 0, 0, false
  for j = 0, 3 do
    local y = (row + (j + 0.5) / 4) * 2 / height - 1
    for i = 0, 3 do
      local x = (col + (i + 0.5) / 4) * 2 / width - 1
      local z2 = 1 - x*x - y*y
      if z2 >= 0 then
        area = area + 1
        if z2 < 0.06 then rim = true end
        -- The surface normal faces the Sun on the lit side.
        local incidence = x*sx + math.sqrt(z2)*sz
        if incidence > 0 then
          light = light + (0.4 + 0.6 * math.sqrt(incidence)) * surface(x, y)
        end
      end
    end
  end
  if inverted then
    -- Only the shadow inside the disc contributes ink on a light page.
    if area == 0 then return " " end
    if area < 8 then return "." end
    local index = 1 + math.floor((area - light) / 16 * (#inverse - 1) + 0.5)
    return inverse:sub(index, index)
  end
  if light == 0 then return rim and "." or " " end
  local index = 1 + math.floor(light / 16 * (#shades - 1) + 0.5)
  return shades:sub(index, index)
end

local function light_terminal()
  local theme = os.getenv("MOONMOOD_THEME")
  if theme == "light" or theme == "dark" then return theme == "light" end
  -- COLORFGBG ends in the background index, sometimes after a middle field.
  local background = (os.getenv("COLORFGBG") or ""):match(";(%d+)$")
  return background == "7" or background == "15"
end

local function render(degrees, inverted)
  -- SVG supplies both variants explicitly, independent of the terminal.
  if inverted == nil then inverted = light_terminal() end
  local angle = math.rad(degrees % 360)
  local sx, sz = math.sin(angle), -math.cos(angle)
  local lines = {}
  for row = 0, height - 1 do
    local cells = {}
    for col = 0, width - 1 do
      cells[col + 1] = pixel(col, row, sx, sz, inverted)
    end
    lines[row + 1] = table.concat(cells):gsub(" +$", "")
  end
  return table.concat(lines, "\n")
end

return render
