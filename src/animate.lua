local render = require("moon_ascii")
local illumination = require("moon_phase").illumination

-- Read the size from stdout's terminal even when stdin is redirected.
local terminal = [[
  [ -t 1 ] && [ "$TERM" != dumb ] || exit 1
  (
    set -- $(stty size 2>/dev/null)
    [ "${1:-0}" -ge 25 ] && [ "${2:-0}" -ge 48 ]
  ) <&1
]]

return function(start)
  if not os.execute(terminal) then
    print(render(start))
    print(illumination(start))
    return 0
  end

  -- Stay on the caption row between frames. No terminal modes to restore.
  local steps = 120
  for i = 0, steps do
    local degrees = i == steps and start or (start + i * 360 / steps) % 360
    local frame = render(degrees) .. "\n" .. illumination(degrees)
    local rewind = i == 0 and "" or "\r\27[24A"
    assert(io.write(rewind, (frame:gsub("\n", "\27[K\n")), "\27[K"))
    assert(io.flush())
    if i < steps then
      local ok, why, code = os.execute("exec sleep 0.05")
      if not ok then
        print()
        if (why == "signal" and code == 2) or code == 130 then return 130 end
        error("sleep failed")
      end
    end
  end
  print()
  return 0
end
