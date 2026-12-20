--!optimize 2
-- Porta unica de ambiente/executor da ExodusUi (B2).
-- Este e o UNICO modulo que toca globals de executor (gethui, writefile,
-- getcustomasset etc.). Todo o resto da UI usa Env.get / Env.*.
-- Sem executor, tudo cai para fallbacks seguros (CoreGui/PlayerGui, sem
-- escrita em disco). Nada do hub e importado aqui.

local Env = {}

local function rawGet(name)
  local ok, value = pcall(function()
    return rawget(_G, name)
  end)
  if ok and value ~= nil then
    return value
  end
  local ok2, value2 = pcall(function()
    return _G[name]
  end)
  if ok2 and value2 ~= nil then
    return value2
  end
  local okGlobal, global = pcall(function() return getgenv end)
  if okGlobal and type(global) == "function" then
    local okEnv, env = pcall(global)
    if okEnv and type(env) == "table" then return rawget(env, name) end
  end
  return nil
end

-- Devolve o global de executor com esse nome, ou nil.
function Env.get(name)
  return rawGet(name)
end

-- Tabela global gravavel onde a library registra a instancia ativa
-- (guarda anti-dupla-execucao). Ordem, igual as UIs famosas:
-- 1. getgenv() do executor; 2. shared; 3. _G.
-- Cada candidato passa por um probe de escrita: em alguns ambientes
-- (ex.: o CLI do Luau) _G e readonly e getgenv/shared nao existem —
-- nesse caso devolve nil e a guarda usa so a varredura de orfaos.
-- A referencia direta (getgenv/shared sem _G) e necessaria porque o
-- chunk que carrega a library pode definir esses globals no ambiente
-- dele, sem eles estarem em _G.
local function probeWritable(candidate)
  if type(candidate) ~= "table" then
    return false
  end
  local ok = pcall(function()
    candidate.__ExodusUiProbe = true
  end)
  if not ok then
    return false
  end
  pcall(function()
    candidate.__ExodusUiProbe = nil
  end)
  return true
end

function Env.globalEnv()
  local getgenvFn = rawGet("getgenv")
  if type(getgenvFn) ~= "function" then
    local ok, bare = pcall(function()
      return getgenv
    end)
    if ok and type(bare) == "function" then
      getgenvFn = bare
    end
  end
  if type(getgenvFn) == "function" then
    local ok, env = pcall(getgenvFn)
    if ok and probeWritable(env) then
      return env
    end
  end
  local sharedTable = rawGet("shared")
  if type(sharedTable) ~= "table" then
    local ok, bare = pcall(function()
      return shared
    end)
    if ok and type(bare) == "table" then
      sharedTable = bare
    end
  end
  if probeWritable(sharedTable) then
    return sharedTable
  end
  if probeWritable(_G) then
    return _G
  end
  return nil
end

function Env.has(name)
  return rawGet(name) ~= nil
end

-- Gui pai da UI: gethui() quando existe, senao CoreGui, senao PlayerGui.
function Env.parentGui()
  local gethui = rawGet("gethui")
  if type(gethui) == "function" then
    local ok, gui = pcall(gethui)
    if ok and gui then
      return gui
    end
  end
  local okCore, coreGui = pcall(function()
    return game:GetService("CoreGui")
  end)
  if okCore and coreGui then
    return coreGui
  end
  local okPlayers, players = pcall(function()
    return game:GetService("Players")
  end)
  if okPlayers and players then
    local okLocal, localPlayer = pcall(function()
      return players.LocalPlayer
    end)
    if okLocal and localPlayer then
      local okGui, playerGui = pcall(function()
        return localPlayer:WaitForChild("PlayerGui")
      end)
      if okGui and playerGui then
        return playerGui
      end
    end
  end
  return nil
end

-- Escreve texto em disco (writefile), com pcall. Sem executor, nao faz nada.
function Env.writeFile(path, content)
  local writefile = rawGet("writefile")
  if type(writefile) ~= "function" then
    return false
  end
  return pcall(writefile, path, content)
end

function Env.readFile(path)
  local readfile = rawGet("readfile")
  if type(readfile) ~= "function" then
    return nil
  end
  local ok, content = pcall(readfile, path)
  if ok and type(content) == "string" then
    return content
  end
  return nil
end

function Env.isFile(path)
  local isfile = rawGet("isfile")
  if type(isfile) ~= "function" then
    return false
  end
  local ok, result = pcall(isfile, path)
  return ok and result == true
end

function Env.makeFolder(path)
  local makefolder = rawGet("makefolder")
  if type(makefolder) ~= "function" then
    return false
  end
  return pcall(makefolder, path)
end

-- Blur (acrylic): true quando o executor/Roblox expoe UIBlur.
function Env.supportsBlur()
  local ok = pcall(function()
    local blur = Instance.new("UIBlur")
    blur:Destroy()
    return true
  end)
  return ok == true
end

return Env
