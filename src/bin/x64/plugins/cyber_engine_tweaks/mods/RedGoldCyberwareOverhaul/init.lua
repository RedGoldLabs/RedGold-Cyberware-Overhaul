-- RedGold Cyberware Overhaul - CET part
--  * Settings page (Native Settings UI): Settings > Mods > RedGold Cyberware
--  * Saves settings to settings.txt in this folder
--  * Pushes settings to the redscript RedGoldSystem
--  * #3 "bigger pool": every random-roll tier draws from the full 36-stat pool
--    (TweakDB edit at runtime; nothing on disk is changed, vanilla is restored when off)

local MOD = "RedGold Cyberware Overhaul"
local VERSION = "1.2.0"
local SETTINGS_VERSION = 2 -- 2 = v1.1 defaults (x3 rolls, debug off)
local SETTINGS_FILE = "settings.txt"

local defaults = {
  enabled = true,
  rollMultiplier = 3.0,      -- #1  x1 .. x5 (random shards)
  attunementPercent = 2.0,   -- #2  0 .. 5 % per attribute point
  factoryStrength = 100,     -- v1.1: 0 .. 200 % strength of factory (fixed) shard bonuses
  expandPool = true,         -- #3  full 36-stat pool for every tier
  buildWeighting = true,     -- #3  options favour your top attributes
  seedOnOpen = true,         -- #5  fresh rolls each time the upgrade screen opens
  paidReroll = true,         -- #5  reroll button in the upgrade popup
  rerollCost = 5000,         -- #5  eddies
  rerollKey = 1,             -- v1.2: index into REROLL_KEYS (1 = R)
  padKey = 1,                -- v1.2: index into PAD_KEYS (1 = Y / Triangle)
  rollsKeepGrowing = true,   -- #6
  fixedCanSwitch = true,     -- #4 (partial) fixed-stat implants can switch to random stats
  debug = false,             -- print RedGold diagnostics to the CET console and RedGoldCyberwareOverhaul.log
}

-- Default reroll keys (needs Codeware). The CET hotkey "Reroll upgrade choices" always works too.
local REROLL_KEYS = { "R", "T", "G", "F", "Z", "Off (CET hotkey only)" }
local REROLL_KEY_CODES = { 82, 84, 71, 70, 90, 0 }
-- Controller buttons the upgrade popup itself does not use (it uses A/Cross, B/Circle, D-pad left/right).
local PAD_KEYS = { "Y / Triangle", "R3 (right stick click)", "D-pad Up", "D-pad Down", "Off" }
local PAD_KEY_CODES = { 139, 147, 142, 143, 0 }

local settings = {}
for k, v in pairs(defaults) do settings[k] = v end

local POOL_SIMPLE = "ModifierGroups.SimpleCyberwareModifiers.statModifiers"
local POOL_ADVANCED = "ModifierGroups.AdvancedCyberwareModifiers.statModifiers"
local POOL_FULL = "ModifierGroups.SpecializedCyberwareModifiers.statModifiers"
local vanillaPools = nil
local poolsExpanded = false

local function log(msg)
  print("[RedGold] " .. msg)
  pcall(function() spdlog.info(msg) end)
end

-- ---- settings file (simple key=value lines) ------------------------------

local function loadSettings()
  local f = io.open(SETTINGS_FILE, "r")
  if not f then return end
  local fileVersion = 1
  for line in f:lines() do
    local key, value = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
    if key == "settingsVersion" then fileVersion = tonumber(value) or 1 end
    if key and defaults[key] ~= nil then
      if type(defaults[key]) == "boolean" then
        settings[key] = (value == "true")
      elseif type(defaults[key]) == "number" then
        settings[key] = tonumber(value) or defaults[key]
      end
    end
  end
  f:close()
  return fileVersion
end

local function migrateSettings(fileVersion)
  if fileVersion < 2 then
    -- v1.1 recalibrated every value: start from the new roll multiplier default and quiet logging.
    settings.rollMultiplier = defaults.rollMultiplier
    settings.debug = defaults.debug
    log("settings migrated to v1.1 defaults (roll multiplier x3, debug logging off)")
  end
end

local function saveSettings()
  local f = io.open(SETTINGS_FILE, "w")
  if not f then log("could not write " .. SETTINGS_FILE) return end
  local keys = {}
  for k in pairs(defaults) do keys[#keys + 1] = k end
  table.sort(keys)
  f:write("settingsVersion=" .. SETTINGS_VERSION .. string.char(10))
  for _, k in ipairs(keys) do f:write(k .. "=" .. tostring(settings[k]) .. "\n") end
  f:close()
end

-- ---- #3 pool expansion ------------------------------------------------------

local function applyPools()
  local want = settings.enabled and settings.expandPool
  if want == poolsExpanded then return end
  local ok, err = pcall(function()
    if not vanillaPools then
      vanillaPools = { simple = TweakDB:GetFlat(POOL_SIMPLE), advanced = TweakDB:GetFlat(POOL_ADVANCED) }
    end
    if want then
      local full = TweakDB:GetFlat(POOL_FULL)
      TweakDB:SetFlat(POOL_SIMPLE, full)
      TweakDB:SetFlat(POOL_ADVANCED, full)
    else
      TweakDB:SetFlat(POOL_SIMPLE, vanillaPools.simple)
      TweakDB:SetFlat(POOL_ADVANCED, vanillaPools.advanced)
    end
    TweakDB:Update("ModifierGroups.SimpleCyberwareModifiers")
    TweakDB:Update("ModifierGroups.AdvancedCyberwareModifiers")
  end)
  if ok then
    poolsExpanded = want
    log("stat pools " .. (want and "expanded to 36 stats" or "restored to vanilla"))
  else
    log("pool update failed: " .. tostring(err))
  end
end

-- ---- push settings to redscript ----------------------------------------------

local function getSystem()
  local container = Game.GetScriptableSystemsContainer()
  if not container then return nil end
  return container:Get("RedGoldSystem")
end

local function pushToScripts()
  local ok, err = pcall(function()
    local system = getSystem()
    if not system then
      if settings.debug then log("settings not pushed yet: RedGoldSystem not available (normal before a save is loaded)") end
      return
    end
    system:ApplySettings(
      settings.enabled,
      settings.rollMultiplier,
      settings.attunementPercent,
      settings.factoryStrength + 0.0,
      settings.buildWeighting,
      settings.seedOnOpen,
      settings.paidReroll,
      math.floor(settings.rerollCost),
      REROLL_KEY_CODES[settings.rerollKey] or 82,
      PAD_KEY_CODES[settings.padKey] or 139,
      settings.rollsKeepGrowing,
      settings.fixedCanSwitch,
      settings.debug
    )
    if settings.debug then
      log(string.format("settings pushed: rollMult x%.2f, attunement %.2f%%, enabled %s", settings.rollMultiplier, settings.attunementPercent, tostring(settings.enabled)))
    end
  end)
  if not ok then log("could not reach RedGoldSystem (is redscript installed?): " .. tostring(err)) end
end

local function changed(key, value)
  settings[key] = value
  saveSettings()
  applyPools()
  pushToScripts()
end

-- ---- Native Settings UI page --------------------------------------------------

local function buildSettingsPage()
  local ns = GetMod("nativeSettings")
  if not ns then
    log("Native Settings UI not found - using saved/default settings without a settings page")
    return
  end
  local root = "/redgold"
  ns.addTab(root, "RedGold Cyberware")

  ns.addSubcategory(root .. "/general", "General")
  ns.addSwitch(root .. "/general", "Enable RedGold", "Master switch for every RedGold feature.",
    settings.enabled, defaults.enabled, function(v) changed("enabled", v) end)

  ns.addSwitch(root .. "/general", "Debug logging",
    "Prints what RedGold applies to the CET console and to RedGoldCyberwareOverhaul.log.",
    settings.debug, defaults.debug, function(v) changed("debug", v) end)

  ns.addSubcategory(root .. "/rolls", "Stronger rolls & build scaling")
  ns.addRangeFloat(root .. "/rolls", "Random roll multiplier",
    "Strength of random (rolled) cyberware bonus stats. x3 = the RedGold calibration (a good Legendary roll gives about +23 Health, +3% crit chance or +8% damage). Applies live, including to rolls you already have.",
    1.0, 5.0, 0.25, "x%.2f", settings.rollMultiplier, defaults.rollMultiplier,
    function(v) changed("rollMultiplier", v) end)
  ns.addRangeInt(root .. "/rolls", "Factory bonus strength (%)",
    "Strength of the factory (fixed) bonus stats every implant comes with. 100% = the RedGold calibration (about 8x vanilla at Legendary for Health, about 3x for utility stats). Never goes below the vanilla value, so low settings fall back to vanilla. Applies live.",
    0, 200, 10, math.floor(settings.factoryStrength), defaults.factoryStrength,
    function(v) changed("factoryStrength", v) end)
  ns.addRangeFloat(root .. "/rolls", "Attunement scaling (% per point)",
    "Each implant's bonus stats grow by this % per point of the attribute that implant is attuned to (Body, Reflexes, Tech, Intelligence or Cool). 0 = off. Applies live.",
    0.0, 5.0, 0.25, "%.2f%%", settings.attunementPercent, defaults.attunementPercent,
    function(v) changed("attunementPercent", v) end)

  ns.addSubcategory(root .. "/pool", "Bigger stat pool")
  ns.addSwitch(root .. "/pool", "Full stat pool at every tier",
    "Every tier can roll any of the 36 cyberware bonus stats (crit, mitigation, elemental damage...). Affects new rolls only.",
    settings.expandPool, defaults.expandPool, function(v) changed("expandPool", v) end)
  ns.addSwitch(root .. "/pool", "Weight choices toward my build",
    "Upgrade choice 2 favours stats for your highest attribute, choice 3 your second highest.",
    settings.buildWeighting, defaults.buildWeighting, function(v) changed("buildWeighting", v) end)

  ns.addSubcategory(root .. "/rerolls", "Fresh rolls & rerolls")
  ns.addSwitch(root .. "/rerolls", "New choices every time",
    "The upgrade choices are re-rolled each time you open the upgrade screen.",
    settings.seedOnOpen, defaults.seedOnOpen, function(v) changed("seedOnOpen", v) end)
  ns.addSwitch(root .. "/rerolls", "Paid reroll button",
    "Adds a Reroll button to the ripperdoc upgrade popup.",
    settings.paidReroll, defaults.paidReroll, function(v) changed("paidReroll", v) end)
  ns.addRangeInt(root .. "/rerolls", "Reroll cost (eddies)", "Price of one paid reroll.",
    0, 50000, 500, math.floor(settings.rerollCost), defaults.rerollCost,
    function(v) changed("rerollCost", v) end)

  ns.addSelectorString(root .. "/rerolls", "Reroll key",
    "Press this key while a ripperdoc upgrade popup is open to reroll its choices. Needs Codeware. The CET hotkey 'Reroll upgrade choices' (CET overlay > Bindings) works as well, with or without Codeware.",
    REROLL_KEYS, settings.rerollKey, defaults.rerollKey,
    function(v) changed("rerollKey", v) end)
  ns.addSelectorString(root .. "/rerolls", "Controller reroll button",
    "Press this controller button while a ripperdoc upgrade popup is open to reroll its choices. Needs Codeware. The popup hint shows the button when you are using a controller.",
    PAD_KEYS, settings.padKey, defaults.padKey,
    function(v) changed("padKey", v) end)

  ns.addSubcategory(root .. "/growth", "Upgrades")
  ns.addSwitch(root .. "/growth", "Rolls keep growing",
    "When you keep your random stat on upgrade, its value is re-rolled upward (never lower than vanilla).",
    settings.rollsKeepGrowing, defaults.rollsKeepGrowing, function(v) changed("rollsKeepGrowing", v) end)
  ns.addSwitch(root .. "/growth", "Fixed-stat implants can switch to random stats",
    "Implants that still have their factory bonus get upgrade choices without the Chipware Connoisseur perk.",
    settings.fixedCanSwitch, defaults.fixedCanSwitch, function(v) changed("fixedCanSwitch", v) end)
end

-- ---- debug log pump (redscript -> console + log file) -------------------------

local pumpTimer = 0
local playerTimer = 0
local function pumpScriptLog(delta)
  -- Safety net: make sure the script side has found the player (every 2 s).
  playerTimer = playerTimer + delta
  if playerTimer >= 2.0 then
    playerTimer = 0
    pcall(function()
      local system = getSystem()
      if system then system:EnsurePlayer() end
    end)
  end
  pumpTimer = pumpTimer + delta
  if pumpTimer < 1.0 then return end
  pumpTimer = 0
  if not settings.debug then return end
  pcall(function()
    local system = getSystem()
    if not system then return end
    local text = system:TakeLog()
    if text and text ~= "" then
      text = text:gsub("\\n", "\n") -- in case the script side passed a literal backslash-n
      for line in text:gmatch("[^\n]+") do log(line) end
    end
  end)
end

-- ---- hotkey (CET overlay > Bindings) -------------------------------------------
-- Rerolls the choices of the open ripperdoc upgrade popup (same cost as the button).

registerHotkey("RedGoldRerollUpgrade", "Reroll upgrade choices", function()
  local ok, err = pcall(function()
    local system = getSystem()
    if not system then log("reroll hotkey: RedGoldSystem not available") return end
    if not system:TriggerReroll() then log("reroll hotkey: open a ripperdoc upgrade popup first") end
  end)
  if not ok then log("reroll hotkey failed: " .. tostring(err)) end
end)

-- ---- events --------------------------------------------------------------------

registerForEvent("onInit", function()
  local fileVersion = loadSettings()
  if fileVersion then migrateSettings(fileVersion) end
  saveSettings() -- writes a complete file on first run
  applyPools()
  buildSettingsPage()
  Observe("PlayerPuppet", "OnGameAttached", function()
    pushToScripts()
  end)
  pushToScripts() -- covers "Reload all mods" while in a save
  log(MOD .. " " .. VERSION .. " loaded")
end)

registerForEvent("onUpdate", function(delta)
  pumpScriptLog(delta)
end)
