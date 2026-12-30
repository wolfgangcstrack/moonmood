local render = require("terminal_frame")

-- Read the size from stdout's terminal even when stdin is redirected.
local terminal = [[
  [ -t 1 ] && [ "$TERM" != dumb ] || exit 1
  (
    set -- $(stty size 2>/dev/null)
    [ "${1:-0}" -ge 25 ] && [ "${2:-0}" -ge %d ]
  ) <&1
]]

return function(start, time, width, clouds)
  local first = render(start, time, width, clouds, 0)
  if not os.execute(terminal:format(width or 48)) then
    print(first)
    return 0
  end

  -- Stay on the caption row between frames. No terminal modes to restore.
  local steps = 120
  for i = 0, steps do
    local frame = first
    if i > 0 and (i < steps or clouds) then
      local degrees = i == steps and start or (start + i * 360 / steps) % 360
      frame = render(degrees, time, width, clouds, i * 6 / steps)
    end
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
