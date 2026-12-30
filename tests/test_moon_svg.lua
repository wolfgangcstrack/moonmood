return function()
  local moon = require("moon_phase")
  local ascii = require("moon_ascii")
  local render = require("moon_svg")
  local seen = {}
  for day = 0, 30 do
    local time = 1700000000 + day * 86400
    local phase = moon.at(time)
    seen[phase.id] = true
    local svg = render(phase)
    assert(svg:match("^<svg .*</svg>$") and not svg:find("<rect"))
    assert(not svg:find(tostring(time), 1, true))
    assert(svg:find("prefers-color-scheme: dark", 1, true))
    assert(svg:find('font-family="monospace"', 1, true))
    local rows = {}
    for y, width, row in svg:gmatch('<text x="16" y="(%d+)" textLength="(%d+)" lengthAdjust="spacingAndGlyphs">([^<]+)</text>') do
      assert(not row:find(" "))
      row = row:gsub("&#160;", " ")
      assert(tonumber(y) == 28 + #rows * 16 and tonumber(width) == #row * 8)
      rows[#rows + 1] = row
    end
    assert(#rows == 24 and table.concat(rows, "\n") == ascii(phase.degrees))
    local caption = assert(svg:match('<g text%-anchor="middle".-</g>'))
    assert(caption:find(">" .. phase.name .. "</text>", 1, true))
    assert(caption:find(">" .. moon.illumination(phase.degrees) .. "</text>", 1, true))
  end
  for id = 0, 7 do assert(seen[id]) end
  local phase = moon.at(1700000000)
  assert(not render(phase):find("Next full moon"))
  for seconds, expected in pairs({
    [1] = "less than 1h", [3599] = "less than 1h", [3600] = "1h",
    [86399] = "23h", [86400] = "1d 0h", [93599] = "1d 1h",
  }) do
    local svg = render(phase, seconds)
    local text = "Next full moon in " .. expected
    assert(svg:find(text .. "</title>", 1, true))
    assert(svg:find(">" .. text .. "</text>", 1, true))
  end
  assert(render(moon.at(1700000000)):find(">2.7% illuminated (waxing)</text>", 1, true))
  assert(render(moon.at(-1)):find(">49.6% illuminated (waning)</text>", 1, true))

  -- 2026 Mar 03: partial just before U2 and from U3 onward.
  phase = moon.at(1772537400)
  local normal = render(phase)
  local red = render(phase, nil, 1772537400)
  assert(render(phase, nil, 1772535865) == normal)
  assert(render(phase, nil, 1772535866) == red)
  assert(render(phase, nil, 1772539364) == red)
  assert(render(phase, nil, 1772539365) == normal)
  assert(render(phase, nil, 1787890380) == normal) -- 2026 Aug 28 partial eclipse
  assert(normal:find('<g class="moon" fill="#f0f6fc"', 1, true))
  assert(red:find('<g class="moon" fill="#ff906b"', 1, true))
  for _, svg in ipairs({normal, red}) do
    local disc = 'cx="208" cy="208" r="192"'
    assert(svg:find('<clipPath id="disc"><circle ' .. disc .. '/></clipPath>', 1, true))
    local group = assert(svg:match('<g class="moon".-</g>'))
    local backing = assert(group:find('<circle ' .. disc .. ' fill="#161b22" stroke="#57606a"', 1, true))
    assert(backing < group:find("<text"))
    local light, dark = svg:match("<style>(.-)@media %(prefers%-color%-scheme: dark%)(.-)</style>")
    assert(light:find(".moon { clip-path: url(#disc); }", 1, true))
    assert(light:find(".caption { fill: #24292f; }", 1, true))
    assert(dark:find(".moon { clip-path: none; }", 1, true))
    assert(dark:find(".moon circle { display: none; }", 1, true))
    assert(dark:find(".caption { fill: #f0f6fc; }", 1, true))
    assert(svg:find('<g text-anchor="middle" class="caption"', 1, true))
  end
  assert(red:match('<g text%-anchor="middle".*$') == normal:match('<g text%-anchor="middle".*$'))
end
