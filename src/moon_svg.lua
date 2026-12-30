local ascii = require("moon_ascii")
local moon = require("moon_phase")
local totality = require("totality")

local function countdown(seconds)
  local hours = seconds // 3600
  if hours == 0 then return "Next full moon in less than 1h" end
  if hours < 24 then return ("Next full moon in %dh"):format(hours) end
  return ("Next full moon in %dd %dh"):format(hours // 24, hours % 24)
end

local function add_moon(svg, degrees, inverted, eclipse)
  local theme = inverted and "light" or "dark"
  local color = inverted and "#424d5b" or "#f0f6fc"
  if eclipse then color = inverted and "#ad4024" or "#ff906b" end
  svg[#svg + 1] = ('<g class="%s" fill="%s">'):format(theme, color)
  if inverted then
    svg[#svg + 1] = '<circle cx="208" cy="208" r="192" fill="none" stroke="currentColor" stroke-width="1.7" stroke-dasharray="1 5" stroke-linecap="round"/>'
  end
  local y = 28
  for row in ascii(degrees, inverted):gmatch("[^\n]+") do
    local text = row:gsub(" ", "&#160;")
    if inverted and not eclipse then
      text = text:gsub("([.:+]+)", '<tspan fill="#69788a">%1</tspan>')
    end
    svg[#svg + 1] = ('<text x="16" y="%d" textLength="%d" lengthAdjust="spacingAndGlyphs">%s</text>')
      :format(y, #row * 8, text)
    y = y + 16
  end
  svg[#svg + 1] = "</g>"
end

return function(phase, seconds_until_full, time)
  local eclipse = time and totality(time)
  local name = phase.name:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
  local light = moon.illumination(phase.degrees)
  local remaining = seconds_until_full and countdown(seconds_until_full)
  local height = remaining and 484 or 464
  local svg = {
    ('<svg xmlns="http://www.w3.org/2000/svg" width="416" height="%d" viewBox="0 0 416 %d" role="img">')
      :format(height, height),
    ("<title>%s: %s%s</title>"):format(name, light, remaining and ". " .. remaining or ""),
    [[<style>
  .dark { display: none; }
  .light { color: #8794a5; }
  .caption { fill: #24292f; }
  @media (prefers-color-scheme: dark) {
    .light { display: none; }
    .dark { display: inline; }
    .caption { fill: #f0f6fc; }
  }
</style>]],
    '<g font-family="monospace" font-size="13" style="font-variant-ligatures:none">',
  }
  add_moon(svg, phase.degrees, true, eclipse)
  add_moon(svg, phase.degrees, false, eclipse)
  svg[#svg + 1] = "</g>"
  svg[#svg + 1] = '<g text-anchor="middle" class="caption" font-family="sans-serif">'
  svg[#svg + 1] = ('<text x="208" y="424" font-size="18" font-weight="bold">%s</text>'):format(name)
  svg[#svg + 1] = ('<text x="208" y="447" font-size="15">%s</text>'):format(light)
  if remaining then
    svg[#svg + 1] = ('<text x="208" y="467" font-size="13">%s</text>'):format(remaining)
  end
  svg[#svg + 1] = "</g>\n</svg>"
  return table.concat(svg, "\n")
end
