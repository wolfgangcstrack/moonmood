local ascii = require("moon_ascii")
local moon = require("moon_phase")

return function(phase)
  local name = phase.name:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
  local light = moon.illumination(phase.degrees)
  local svg = {
    '<svg xmlns="http://www.w3.org/2000/svg" width="416" height="464" viewBox="0 0 416 464" role="img">',
    ("<title>%s: %s</title>"):format(name, light),
    [[<style>
  text { fill: #24292f; }
  @media (prefers-color-scheme: dark) { text { fill: #f0f6fc; } }
</style>]],
    '<g font-family="monospace" font-size="13" style="white-space:pre;font-variant-ligatures:none" xml:space="preserve">',
  }
  -- Each cell is 8 by 16. The ASCII renderer trims trailing spaces.
  local y = 28
  for row in ascii(phase.degrees):gmatch("[^\n]+") do
    svg[#svg + 1] = ('<text x="16" y="%d" textLength="%d" lengthAdjust="spacingAndGlyphs">%s</text>')
      :format(y, #row * 8, row)
    y = y + 16
  end
  svg[#svg + 1] = "</g>"
  svg[#svg + 1] = '<g text-anchor="middle" font-family="sans-serif">'
  svg[#svg + 1] = ('<text x="208" y="424" font-size="18" font-weight="bold">%s</text>'):format(name)
  svg[#svg + 1] = ('<text x="208" y="447" font-size="15">%s</text>'):format(light)
  svg[#svg + 1] = "</g>\n</svg>"
  return table.concat(svg, "\n")
end
