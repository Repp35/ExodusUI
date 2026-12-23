--!strict
--!optimize 2
-- [[ icons ]]

local Env = require(script.Parent.Parent.core.env)
local Icons = {}
local BASE = "https://raw.githubusercontent.com/Repp35/ExodusUi/main/assets/"
local cache, retries = {}, {}
local SIGNATURE = "\137PNG\r\n\26\n"

-- load png
local function loadPng(source, file)
  if cache[file] then return cache[file] end
  if retries[file] and os.clock() < retries[file] then return nil end
  local ok, image = pcall(function()
    local custom = Env.get("getcustomasset") or Env.get("getsynasset")
    if not custom then return nil end
    local path = "ExodusUi/" .. file
    local exists = Env.get("isfile")
    if not exists or not exists(path) then
      local write = Env.get("writefile")
      if not write then return nil end
      local png = game:HttpGet(BASE .. source)
      if type(png) ~= "string" or png:sub(1, 8) ~= SIGNATURE then return nil end
      local isfolder = Env.get("isfolder")
      if isfolder and not isfolder("ExodusUi") then Env.get("makefolder")("ExodusUi") end
      write(path, png)
    end
    return custom(path)
  end)
  if not ok or type(image) ~= "string" or image == "" then
    retries[file] = os.clock() + 5
    return nil
  end
  retries[file] = nil
  cache[file] = image
  return image
end

-- asset resolvers
function Icons.themeImage(file)
  return loadPng("themes/" .. file .. ".png", "ui_theme_1_" .. file .. ".png")
end
function Icons.resolveLogo() return loadPng("ghost-logo.png", "ui_logo_ghost_2.png") end
function Icons.resolveBuiltin(file) return loadPng(file, "ui_builtin_1_" .. file) end
function Icons.resolveCatalog(file) return loadPng("catalog/" .. file, "ui_catalog_1_" .. file) end

return Icons
