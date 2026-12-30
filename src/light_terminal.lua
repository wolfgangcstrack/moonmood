return function()
  local theme = os.getenv("MOONMOOD_THEME")
  if theme == "light" or theme == "dark" then return theme == "light" end
  -- COLORFGBG ends in the background index, sometimes after a middle field.
  local background = (os.getenv("COLORFGBG") or ""):match(";(%d+)$")
  return background == "7" or background == "15"
end
