-- From the repository root: lua -E tools/readme.lua > moonmood.svg
package.path = "src/?.lua;" .. package.path
local moon, ascii, full = require("moon_phase"), require("moon_ascii"), require("next_full")
local stars = require("stars")
local start, finish = 1799353481, 1801929180 -- January and February 2027 new moons
local frames, seconds = 1000, 40
local month = 27.321661 * 86400
local travel = 640 * (finish - start) / month
-- Both wisp banks complete whole passes within the 40-second cycle.
local periods = { 10, 8 }
local panels = {
  dark = { y = 46, sky = "#0a1019", periods = periods },
  light = { y = 606, sky = "#ffffff", periods = periods },
}
local function put(fmt, ...) io.write(fmt:format(...)) end

print([=[<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1014" height="1120" viewBox="0 0 1014 1120" font-family="monospace">
<title>A lunar month with wispy clouds in dark and light mode</title>
<style>
.frame { display:none }
.still { display:inline }
.disc { font-size:13.29px; font-variant-ligatures:none; white-space:pre }
.name { font-size:22px; text-anchor:end }
.values { font-size:22px }
.glint { opacity:.6; transform:translateX(90px) }
@media (prefers-reduced-motion:no-preference) {
  @supports (transition-behavior:allow-discrete) {
    .frame { display:inline; animation:phase 40s steps(1,end) infinite }
    .glint { animation:moonlight 40s linear infinite }
  }
  .drift { animation:starDrift 40s linear infinite }
  .out { animation:fade 40s linear infinite }
  .in { animation:appear 40s linear infinite }
  .star { animation:pulse ease-in-out infinite }
  .weather { animation:cover 40s ease-in-out infinite }
}
@keyframes cover {
  0%, 9%, 30%, 49%, 60%, 79%, 100% { opacity:1 }
  15%, 22.5%, 65%, 72.5% { opacity:0 }
  41%, 92% { opacity:.65 }
}
@keyframes phase { 0% {display:inline} 0.1%,100% {display:none} }
@keyframes pulse { 0%,100% {opacity:.12} 40% {opacity:1} 72% {opacity:.38} }
@keyframes fade { 0%,94% {opacity:1} 100% {opacity:0} }
@keyframes appear { 0%,94% {opacity:0} 100% {opacity:1} }
]=])
put("@keyframes starDrift { to { transform:translateX(-%.4fpx) } }\n", travel)
-- Sample the light once a second. The clouds drift independently of the cycle.
print("@keyframes moonlight {")
for i = 0, seconds do
  local angle = math.rad(moon.at(start + math.floor((finish-start)*i/seconds)).degrees)
  put("  %g%% {transform:translateX(%.2fpx);opacity:%.3f}\n",
    100*i/seconds, 126*math.sin(angle), .74-.26*math.cos(angle))
end
print("}")
print([=[</style>
<defs>
<g id="strip" text-anchor="middle" font-size="17">]=])
-- Center the original 416-unit scene, using the same epoch as starfield.lua.
local shift = (1014-416)/2 - ((start - 1800619879) % month) / month * 640
local function star(x, y, glyph, opacity, period, delay)
  if y > 410 then return end
  put('<text x="%.2f" y="%.2f" opacity="%.2f"', x % 640, y, opacity)
  if period then
    local duration = seconds / math.floor(seconds / period + 0.5)
    put(' class="star" style="animation-duration:%.6fs;animation-delay:%.2fs"', duration, delay)
  end
  put(">%s</text>\n", glyph)
end
for _, s in ipairs(stars) do
  star(s[1]+shift, table.unpack(s, 2))
  if s[2] < 119 then star(s[1]+shift+237, 278-s[2], table.unpack(s, 3)) end
end
print([=[</g>
<g id="sky"><use xlink:href="#strip" x="-640"/><use xlink:href="#strip"/><use xlink:href="#strip" x="640"/><use xlink:href="#strip" x="1280"/></g>
<g id="labels" font-size="17">
<text x="32" y="503">CYCLE</text><text x="286" y="503">ANGLE</text>
<text x="538" y="503">ILLUMINATED</text><text x="810" y="503">NEXT FULL</text>
</g>
</defs>]=])
for i, color in ipairs({panels.dark.sky, panels.light.sky}) do
  put('<g transform="translate(0 %d)">\n', (i-1)*560)
  put('<rect width="1014" height="560" fill="%s"/>\n', color)
  put('<g fill="%s" transform="translate(0 46)"><g class="drift">', i==1 and "#b7dbff" or "#436381")
  -- Crossfade to the starting sky because the two lunar periods differ.
  put('<use class="out" xlink:href="#sky"/><use class="in" opacity="0" x="%.4f" xlink:href="#sky"/></g></g>\n', travel)
  put('<circle cx="507" cy="254" r="199" fill="%s"/>\n', color)
  if i==2 then print('<circle cx="507" cy="254" r="192" fill="none" stroke="#8794a5" stroke-dasharray="1 5" stroke-width="1.7" stroke-linecap="round"/>') end
  put('<g fill="%s"><text x="32" y="35" font-size="18">%s MODE</text><use xlink:href="#labels"/>\n',
    i==1 and "#c1c9d5" or "#475569", i==1 and "DARK" or "LIGHT")
  print('<path d="M32 473h950" stroke="#8794a5" opacity=".4" stroke-width="2"/></g></g>')
end

local next_full = full(start)
for i=0,frames-1 do
  local t = start + math.floor((finish-start)*i/frames)
  if t>=next_full then next_full=full(t) end
  local p = moon.at(t)
  local hours = (next_full-t)//3600
  local countdown = hours>=24 and ("%dd %dh"):format(hours//24,hours%24)
    or (hours>0 and hours.."h" or "&lt;1h")
  local lit = moon.illumination(p.degrees):match("^[%d.]+%%")
  local progress = p.degrees/360
  put('<g class="frame%s" style="animation-delay:%.2fs">\n', i==130 and " still" or "", (i-frames)*seconds/frames)
  for side=0,1 do
    local light = side==1
    put('<g transform="translate(0 %d)" fill="%s">',side*560,light and "#344155" or "#f0f6fc")
    put('<text class="name" x="982" y="36">%s</text>',p.name:upper())
    put('<text class="disc" xml:space="preserve">')
    local y=74
    for row in ascii(p.degrees,light):gmatch("[^\n]+") do
      put('<tspan x="315" y="%d">%s</tspan>',y,row)
      y=y+16
    end
    put('</text><path d="M32 473h%.2f" stroke="%s" stroke-width="3"/>',950*progress,light and "#007e78" or "#3dd5c6")
    put('<text class="values" y="537"><tspan x="32">%.1f%%</tspan><tspan x="286">%.2f°</tspan><tspan x="538">%s</tspan><tspan x="810">%s</tspan></text></g>\n',
      progress*100,p.degrees,lit,countdown)
  end
  print("</g>")
end
-- One foreground per theme, shared by all 1,000 frames. Start with the
-- full-brightness gradient; the glint animation sets its position and opacity.
local overlay = { '<g class="weather">' }
require("cloud_svg")(overlay, "wisps", nil, 1014, 180, panels)
print(table.concat(overlay, "\n"))
print("</g></svg>")
