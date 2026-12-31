--!strict
--!optimize 2
-- [[ icons ]]

local Env = require(script.Parent.Parent.core.env)
local Icons = {}
local BASE = "https://raw.githubusercontent.com/Repp35/ExodusUi/main/assets/"
local cache, retries = {}, {}
local SIGNATURE = "\137PNG\r\n\26\n"

-- load png
local function complete(bytes) return type(bytes) == "string" and bytes:sub(1, 8) == SIGNATURE and bytes:sub(-8, -5) == "IEND" end
local function loadPng(source, file)
  if cache[file] then return cache[file] end
  if retries[file] and os.clock() < retries[file] then return nil end
  local ok, image = pcall(function()
    local custom = Env.get("getcustomasset") or Env.get("getsynasset")
    if not custom then return nil end
    local path = "ExodusUi/" .. file
    local exists = Env.get("isfile")
    if exists and exists(path) then
      local read = Env.get("readfile")
      local valid = true
      if read then
        local success, bytes = pcall(read, path)
        valid = success and complete(bytes)
      end
      if valid then
        local success, uri = pcall(custom, path)
        if success and type(uri) == "string" and uri ~= "" then return uri end
      end
    end
    do
      local write = Env.get("writefile")
      if not write then return nil end
      local url = BASE .. source
      local fetched, png = pcall(function() return game:HttpGet(url) end)
      if not fetched or not complete(png) then
        png = game:HttpGet(url, true)
        if not complete(png) then return nil end
      end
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
local recovered = {}
function Icons.themeImage(file, alternate)
  local selected = recovered[file] or file
  if alternate then selected = alternate end
  local image = loadPng("themes/" .. selected .. ".png", "ui_theme_2_" .. selected .. ".png")
  if not image and selected ~= file then return loadPng("themes/" .. file .. ".png", "ui_theme_2_" .. file .. ".png") end
  return image
end
function Icons.confirmThemeImage(file, alternate)
  recovered[file] = alternate
end
function Icons.resolveLogo() return loadPng("ghost-logo.png", "ui_logo_ghost_2.png") end
function Icons.resolveBuiltin(file) return loadPng(file, "ui_builtin_1_" .. file) end
function Icons.resolveCatalog(file) return loadPng("catalog/" .. file, "ui_catalog_1_" .. file) end

return Icons
