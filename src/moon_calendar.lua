local moon = require("moon_phase")

return function(time)
  local date = os.date("!*t", time)
  -- Stay in Unix seconds so local clock changes cannot shift noon.
  local noon = (time // 86400 - date.day + 1) * 86400 + 43200
  local day = os.date("!*t", noon)
  local lines = {
    ("%04d-%02d UTC"):format(date.year, date.month),
    " Sun   Mon   Tue   Wed   Thu   Fri   Sat",
  }
  -- Each cell occupies six columns including the two-column moon and gap.
  local row = {}
  for i = 1, day.wday - 1 do row[i] = "     " end
  while day.month == date.month do
    row[day.wday] = ("%2d %s"):format(day.day, moon.at(noon).emoji)
    if day.wday == 7 then
      lines[#lines + 1] = table.concat(row, " ")
      row = {}
    end
    noon = noon + 86400
    day = os.date("!*t", noon)
  end
  if #row > 0 then lines[#lines + 1] = table.concat(row, " ") end
  return table.concat(lines, "\n")
end
