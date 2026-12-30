local render = require("moon_ascii")

local function lit(degrees)
  local left, right, rows = 0, 0, 0
  for line in render(degrees, false):gmatch("[^\n]+") do
    rows = rows + 1
    assert(#line <= 48 and line:match("^[ -~]+$") and not line:match(" $"))
    for col in line:gmatch("()[^ .]") do
      if col <= 24 then left = left + 1 else right = right + 1 end
    end
  end
  assert(rows == 24)
  return left, right
end

return function()
  local left, right = lit(0)
  assert(left == 0 and right == 0 and render(0, false):find("%."))
  local full_left, full_right = lit(180)
  assert(full_left == full_right and full_left > 440)
  left, right = lit(90)
  assert(left == 0 and right == full_right)
  left, right = lit(270)
  assert(left == full_left and right == 0)
  assert(render(-90) == render(270))

  -- In light mode only the shadow should use the densest glyph.
  for _, degrees in ipairs({0, 90, 180, 270}) do
    local image = render(degrees, true)
    assert(image:sub(1, 1) == " ")
    local row = 0
    for line in image:gmatch("[^\n]+") do
      row = row + 1
      if row == 12 then
        assert((line:sub(12, 12) == "@") == (degrees == 0 or degrees == 90))
        assert((line:sub(36, 36) == "@") == (degrees == 0 or degrees == 270))
      end
    end
    assert(row == 24)
  end

  -- All three angles share the same crescent emoji.
  local previous = 0
  for _, degrees in ipairs({30, 45, 60}) do
    left, right = lit(degrees)
    assert(left == 0 and right > previous and right < full_right)
    previous = right
  end
end
