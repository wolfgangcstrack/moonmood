local clouds = require("clouds")

-- Give every row a soft backing so stars and moon glyphs fade behind it.
local function artwork(svg, key, y, rows, theme)
  svg[#svg + 1] = ('<g id="%s-haze" filter="url(#%s-blur)">'):format(key, theme)
  for j, row in ipairs(rows) do
    local start = row:find("%S") - 1
    svg[#svg + 1] = ('<rect x="%d" y="%d" width="%d" height="17" rx="8"/>')
      :format(start * 8, 15 + 16 * (y + j - 1), (#row - start) * 8)
  end
  svg[#svg + 1] = ('</g><g id="%s-ink">'):format(key)
  for j, row in ipairs(rows) do
    svg[#svg + 1] = ('<text x="0" y="%d" textLength="%d" lengthAdjust="spacingAndGlyphs">%s</text>')
      :format(28 + 16 * (y + j - 1), #row * 8, row:gsub(" ", "&#160;"))
  end
  svg[#svg + 1] = "</g>"
end

local function layer(svg, mode, light, time, width, angle, panel)
  local theme = light and "light" or "dark"
  if panel then svg[#svg + 1] = ('<g transform="translate(0 %d)">'):format(panel.y) end
  local haze, ink, previous = {}, {}, nil
  svg[#svg + 1] = ('<g class="%s" aria-hidden="true"><defs>'):format(theme)
  svg[#svg + 1] = ('<filter id="%s-blur" x="-25%%" y="-50%%" width="150%%" height="200%%">' ..
    '<feGaussianBlur stdDeviation="%s"/></filter>'):format(theme, light and "10 6" or "6 4")
  clouds(mode, light, time, width, 0, function(x, y, rows, period, faint, id)
    local key = theme .. "-bank" .. id
    if previous ~= id then
      artwork(svg, key, y, rows, theme)
      previous = id
    end
    local copy = ('<use class="wind" style="animation-duration:%ds" opacity="%s" x="%.2f" href="#%s-')
      :format(panel and panel.periods[id] or period, faint and ".72" or "1", x, key)
    haze[#haze + 1] = copy .. 'haze"/>'
    ink[#ink + 1] = copy .. 'ink"/>'
  end, true)

  -- Keep the light fixed on the illuminated side as the glyphs drift past.
  local brightness = (1 - math.cos(angle)) / 2
  local center = width / 2 + 126 * math.sin(angle)
  svg[#svg + 1] = ([[
<radialGradient id="%s-silver" gradientUnits="userSpaceOnUse" cx="%.2f" cy="208" r="375">
  <stop stop-color="%s" stop-opacity="%.2f"/>
  <stop offset=".49" stop-color="%s" stop-opacity="%.2f"/>
  <stop offset="1" stop-color="%s" stop-opacity="%.2f"/>
</radialGradient>
<g id="%s-clouds" font-size="15" font-weight="%s">%s</g>
<mask id="%s-mask"><use href="#%s-clouds" fill="white"/></mask>
</defs>]]):format(theme, center, light and "#6a89a8" or "#edfaff", .48 + .52 * brightness,
    light and "#6485a5" or "#bedfff", .44 + .56 * brightness,
    light and "#6586a5" or "#89add1", .52 + .32 * brightness,
    theme, light and "normal" or "bold", table.concat(ink), theme, theme)
  local sky = panel and panel.sky or (light and "#ffffff" or "#0d1117")
  svg[#svg + 1] = ('<g fill="%s" opacity=".85">%s</g>'):format(light and "#e0ecf7" or sky, table.concat(haze))
  svg[#svg + 1] = ('<use href="#%s-clouds" fill="%s" stroke="%s" stroke-width="%d" stroke-linejoin="round" opacity=".9"/>')
    :format(theme, sky, sky, light and 2 or 5)
  if panel then
    -- Move the light inside the glyph mask, with room for its 126px travel.
    svg[#svg + 1] = ('<g mask="url(#%s-mask)"><rect class="glint" x="-126" width="%d" height="404" fill="url(#%s-silver)"/></g></g></g>')
      :format(theme, width + 252, theme)
  else
    svg[#svg + 1] = ('<rect width="%d" height="404" mask="url(#%s-mask)" fill="url(#%s-silver)"/></g>')
      :format(width, theme, theme)
  end
end

return function(svg, mode, time, width, degrees, panels)
  svg[#svg + 1] = [[<style>
  @keyframes drift { to { transform: translateX(-1280px); } }
  @media (prefers-reduced-motion: no-preference) {
    .wind { animation: drift linear infinite; }
  }
</style>]]
  layer(svg, mode, true, time, width, math.rad(degrees), panels and panels.light)
  layer(svg, mode, false, time, width, math.rad(degrees), panels and panels.dark)
end
