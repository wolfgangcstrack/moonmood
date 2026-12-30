-- Fred Espenak, NASA/GSFC, Eclipse Contacts (UT treated as UTC), 2025–2035.
-- https://eclipse.gsfc.nasa.gov/LEplot/LEplot2001/LE2026Mar03T.pdf
-- Substitute the event date in the filename for each map. See docs/accuracy.md.
local intervals = {
  -- U2          U3
  {1741933559, 1741937483}, -- 2025 Mar 14 06:25:59–07:31:23
  {1757266241, 1757271167}, -- 2025 Sep 07 17:30:41–18:52:47
  {1772535866, 1772539365}, -- 2026 Mar 03 11:04:26–12:02:45
  {1861892179, 1861896460}, -- 2028 Dec 31 16:16:19–17:27:40
  {1877135468, 1877141581}, -- 2029 Jun 26 02:31:08–04:13:01
  {1892499305, 1892502525}, -- 2029 Dec 20 22:15:05–23:08:45
  {1966516847, 1966520779}, -- 2032 Apr 25 14:40:47–15:46:19
  {1981737526, 1981740353}, -- 2032 Oct 18 18:38:46–19:25:53
  {1997117276, 1997120229}, -- 2033 Apr 14 18:47:56–19:37:09
  {2012379338, 2012384067}, -- 2033 Oct 08 10:15:38–11:34:27
}

return function(time)
  for _, interval in ipairs(intervals) do
    if time >= interval[1] and time < interval[2] then return true end
  end
  return false
end
