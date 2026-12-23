--!strict
--!optimize 2
-- [[ env ]]

local Env = {}

-- raw get
local function rawGet(name)
  local ok, value = pcall(function() return rawget(_G, name) end)
  if ok and value ~= nil then return value end
  local ok2, value2 = pcall(function() return _G[name] end)
  if ok2 and value2 ~= nil then return value2 end
  local okGlobal, global = pcall(function() return getgenv end)
  if okGlobal and type(global) == "function" then
    local okEnv, env = pcall(global)
    if okEnv and type(env) == "table" then return rawget(env, name) end
  end
  return nil
end
function Env.get(name) return rawGet(name) end

-- Tabela global gravavel onde a library registra a instancia ativa
local function probeWritable(candidate)
  if type(candidate) ~= "table" then return false end
  local ok = pcall(function() candidate.__ExodusUiProbe = true end)
  if not ok then return false end
  pcall(function() candidate.__ExodusUiProbe = nil end)
  return true
end
function Env.globalEnv()
  local getgenvFn = rawGet("getgenv")
  if type(getgenvFn) ~= "function" then
    local ok, bare = pcall(function() return getgenv end)
    if ok and type(bare) == "function" then getgenvFn = bare end
  end
  if type(getgenvFn) == "function" then
    local ok, env = pcall(getgenvFn)
    if ok and probeWritable(env) then return env end
  end
  local sharedTable = rawGet("shared")
  if type(sharedTable) ~= "table" then
    local ok, bare = pcall(function() return shared end)
    if ok and type(bare) == "table" then sharedTable = bare end
  end
  if probeWritable(sharedTable) then return sharedTable end
  if probeWritable(_G) then return _G end
  return nil
end
function Env.parentGui()
  local gethui = rawGet("gethui")
  if type(gethui) == "function" then
    local ok, gui = pcall(gethui)
    if ok and gui then return gui end
  end
  local okCore, coreGui = pcall(function() return game:GetService("CoreGui") end)
  if okCore and coreGui then return coreGui end
  local okPlayers, players = pcall(function() return game:GetService("Players") end)
  if okPlayers and players then
    local okLocal, localPlayer = pcall(function() return players.LocalPlayer end)
    if okLocal and localPlayer then
      local okGui, playerGui = pcall(function() return localPlayer:WaitForChild("PlayerGui") end)
      if okGui and playerGui then return playerGui end
    end
  end
  return nil
end
function Env.writeFile(path, content)
  local writefile = rawGet("writefile")
  if type(writefile) ~= "function" then return false end
  return pcall(writefile, path, content)
end
function Env.readFile(path)
  local readfile = rawGet("readfile")
  if type(readfile) ~= "function" then return nil end
  local ok, content = pcall(readfile, path)
  if ok and type(content) == "string" then return content end
  return nil
end
function Env.makeFolder(path)
  local makefolder = rawGet("makefolder")
  if type(makefolder) ~= "function" then return false end
  return pcall(makefolder, path)
end

return Env
