local ascii = require("moon_ascii")
local moon = require("moon_phase")
local totality = require("totality")

local function countdown(seconds)
  local hours = seconds // 3600
  if hours == 0 then return "Next full moon in less than 1h" end
  if hours < 24 then return ("Next full moon in %dh"):format(hours) end
  return ("Next full moon in %dd %dh"):format(hours // 24, hours % 24)
end

-- The 48 × 24 grid of 8 × 16 cells starts at (16, 16).
local disc = 'cx="208" cy="208" r="192"'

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
  .moon { clip-path: url(#disc); }
  .caption { fill: #24292f; }
  @media (prefers-color-scheme: dark) {
    .moon { clip-path: none; }
    .moon circle { display: none; }
    .caption { fill: #f0f6fc; }
  }
</style>]],
    '<clipPath id="disc"><circle ' .. disc .. '/></clipPath>',
    ('<g class="moon" fill="%s" font-family="monospace" font-size="13" style="font-variant-ligatures:none">')
      :format(eclipse and "#ff906b" or "#f0f6fc"),
    '<circle ' .. disc .. ' fill="#161b22" stroke="#57606a" stroke-width="2"/>',
  }
  -- Each cell is 8 by 16. The ASCII renderer trims trailing spaces.
  local y = 28
  for row in ascii(phase.degrees):gmatch("[^\n]+") do
    svg[#svg + 1] = ('<text x="16" y="%d" textLength="%d" lengthAdjust="spacingAndGlyphs">%s</text>')
      :format(y, #row * 8, (row:gsub(" ", "&#160;")))
    y = y + 16
  end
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
