local home = os.getenv("HOME")
local section = "wallpaper"

Name = "wallpaper"
NamePretty = "Wallpaper"
Description = "Choose a wallpaper and regenerate the Matugen palette"
Icon = "preferences-desktop-wallpaper"
HideFromProviderlist = true
FixedOrder = true

local function shq(s)
  return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

function GetEntries()
  local entries = {}
  local bin = home .. "/.local/bin/system-control"
  local handle = io.popen(bin .. " entries " .. section .. " 2>/dev/null")
  if not handle then return entries end
  for line in handle:lines() do
    local text, sub, action, preview = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t?(.*)$")
    if text and action then
      local entry = {
        Text = text,
        Subtext = sub or "",
        Preview = (preview and preview ~= "") and preview or nil,
        Actions = {
          ["menus:default"] = "SC_REOPEN=" .. section .. " " .. bin .. " action " .. section .. " " .. shq(action),
        },
      }
      if entry.Preview then entry.PreviewType = "file" end
      table.insert(entries, entry)
    end
  end
  handle:close()
  return entries
end
