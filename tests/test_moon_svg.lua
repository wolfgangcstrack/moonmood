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
    for _, theme in ipairs({"light", "dark"}) do
      local group = assert(svg:match('<g class="' .. theme .. '".-</g>'))
      local rows = {}
      for y, width, row in group:gmatch('<text x="16" y="(%d+)" textLength="(%d+)" lengthAdjust="spacingAndGlyphs">(.-)</text>') do
        row = row:gsub("<[^>]+>", "")
        assert(not row:find(" "))
        row = row:gsub("&#160;", " ")
        assert(tonumber(y) == 28 + #rows * 16 and tonumber(width) == #row * 8)
        rows[#rows + 1] = row
      end
      assert(#rows == 24 and table.concat(rows, "\n") == ascii(phase.degrees, theme == "light"))
    end
    local caption = assert(svg:match('<g text%-anchor="middle".-</g>'))
    assert(caption:find(">" .. phase.name .. "</text>", 1, true))
    assert(caption:find(">" .. moon.illumination(phase.degrees) .. "</text>", 1, true))
  end
  for id = 0, 7 do assert(seen[id]) end
  local phase = moon.at(1700000000)
  local sample = render(phase)
  local function sky(time)
    return assert(render(phase, nil, time):match('(<g class="sky".-)<g class="light"'))
  end
  assert(sample:match("@media %(prefers%-reduced%-motion: no%-preference%)%s*{%s*%.twinkle"))
  local epoch = 1800619879
  local cycle = 27.321661 * 86400
  assert(sky() == sky(epoch))
  assert(sky(epoch + cycle / 2) == sky(epoch - cycle / 2))
  assert(render(phase, nil, nil, 416) == sample)
  assert(not sample:find("wind"))
  for _, width in ipairs({416, 1014, 4096}) do
    local clear = render(phase, 3600, epoch, width)
    for _, mode in ipairs({"wisps", "passing"}) do
      local svg = render(phase, 3600, epoch, width, mode)
      assert(svg == render(phase, 3600, epoch, width, mode))
      assert(svg:match('(<g text%-anchor="middle" class="caption".*)') ==
        clear:match('(<g text%-anchor="middle" class="caption".*)'))
      assert(svg:match("@media %(prefers%-reduced%-motion: no%-preference%)%s*{%s*%.wind"))
      assert(svg:find("translateX(-1280px)", 1, true))
      local ids = {}
      for id in svg:gmatch('id="(.-)"') do
        assert(not ids[id])
        ids[id] = true
      end
      for id in svg:gmatch('href="#(.-)"') do assert(ids[id]) end
      for _, theme in ipairs({"light", "dark"}) do
        assert(ids[theme .. "-bank1-ink"] and ids[theme .. "-bank2-ink"])
        assert((ids[theme .. "-bank3-ink"] == true) == (mode == "passing"))
        local previous
        for value in svg:gmatch('x="([%d.%-]+)" href="#' .. theme .. '%-bank1%-ink"') do
          local x = tonumber(value)
          if previous then assert(math.abs(x - previous - 1280) < .01) else assert(x <= 0) end
          previous = x
        end
        assert(previous >= width)
      end
    end
  end
  for _, width in ipairs({417, 960, 1921, 4096}) do
    local wide = render(phase, 3600, epoch, width)
    assert(wide:find(('width="%d" height="484" viewBox="0 0 %d 484"'):format(width, width), 1, true))
    local shift = ('transform="translate(%g 0)"'):format((width - 416) / 2)
    assert(wide:find('<g ' .. shift .. '>\n<g class="light"', 1, true))
    assert(wide:find('class="caption" font-family="sans-serif" ' .. shift, 1, true))
    local left, right = width, 0
    local middle_left, middle_right = false, false
    for sx, sy in wide:gmatch('<text x="([%d.]+)" y="([%d.]+)" opacity=') do
      local x, y = tonumber(sx), tonumber(sy)
      assert(x > 0 and x < width and (x - width / 2)^2 + (y - 213)^2 > 198.9^2)
      left, right = math.min(left, x), math.max(right, x)
      if y > 150 and y < 275 then
        if x < width / 2 - 204 then middle_left = true end
        if x > width / 2 + 204 then middle_right = true end
      end
    end
    assert(left < 64 and right > width - 64)
    if width >= 960 then assert(middle_left and middle_right) end
  end
  local previous = {}
  for step = 0, 63 do
    local time = epoch + step * cycle / 64
    local field = sky(time)
    assert(field == sky(time))
    local count, animated, moved = 0, 0, 0
    local positions = {}
    for sx, sy, opacity, attrs in field:gmatch('<text x="([%d.%-]+)" y="([%d.%-]+)" opacity="([%d.]+)"([^>]*)>') do
      local x, y = tonumber(sx), tonumber(sy)
      count = count + 1
      assert(tonumber(opacity) > 0) -- visible without animation
      assert(x >= 0 and x <= 416 and y >= 0 and y <= 464)
      assert((x - 208)^2 + (y - 213)^2 > 198.9^2)
      assert(y < 409 or math.abs(x - 208) >= 144)
      if attrs:find('class="twinkle"', 1, true) then
        animated = animated + 1
        assert(attrs:match("animation%-duration:[%d.]+s;animation%-delay:%-[%d.]+s"))
      end
      -- A 64th of the cycle moves surviving stars 10 units left.
      if previous[y] and math.abs(previous[y] - x - 10) < 0.11 then moved = moved + 1 end
      positions[y] = x
    end
    assert(count >= 24 and count <= 34, count)
    assert(animated / count >= 0.48 and animated / count <= 0.67, animated / count)
    assert(step == 0 or moved >= 10, moved)
    previous = positions
  end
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
  local function without_sky(time)
    return (render(phase, nil, time):gsub('<g class="sky".-<g class="light"', '<g class="light"'))
  end
  local normal = without_sky()
  local red = without_sky(1772537400)
  assert(without_sky(1772535865) == normal)
  assert(without_sky(1772535866) == red)
  assert(without_sky(1772539364) == red)
  assert(without_sky(1772539365) == normal)
  assert(without_sky(1787890380) == normal) -- 2026 Aug 28 partial eclipse
  assert(normal:find('<g class="dark" fill="#f0f6fc"', 1, true))
  assert(normal:find('<g class="light" fill="#424d5b"', 1, true))
  assert(red:find('<g class="dark" fill="#ff906b"', 1, true))
  assert(red:find('<g class="light" fill="#ad4024"', 1, true))
  assert(not red:find("<tspan"))
  for _, svg in ipairs({normal, red}) do
    assert(svg:match('<g class="light"[^>]*>%s*<circle [^>]*fill="none"'))
    assert(not svg:match('<g class="dark".-</g>'):find("<circle"))
    local light, dark = svg:match("<style>(.-)@media %(prefers%-color%-scheme: dark%)(.-)</style>")
    assert(light:find(".dark { display: none; }", 1, true))
    assert(light:find(".caption { fill: #24292f; }", 1, true))
    assert(dark:find(".light { display: none; }", 1, true))
    assert(dark:find(".dark { display: inline; }", 1, true))
    assert(dark:find(".caption { fill: #f0f6fc; }", 1, true))
    assert(svg:find('<g text-anchor="middle" class="caption"', 1, true))
  end
  assert(red:match('<g text%-anchor="middle".*$') == normal:match('<g text%-anchor="middle".*$'))
end
