-- CART3R V2 - Chargeur principal distant
-- Charge les composants publies dans le depot GitHub CART3R-V2.
-- Les modules actuellement references sont : interface, gestionnaires,
-- diagnostics, informations de session et preferences.

local BASE_URL = "https://raw.githubusercontent.com/vlk-45/CART3R-V2/refs/heads/main/"

local SOURCES = {
    Interface       = BASE_URL .. "Library/Interface.lua",
    ModuleManager   = BASE_URL .. "Core/ModuleManager.lua",
    ConfigManager   = BASE_URL .. "Core/ConfigManager.lua",
    SettingsManager = BASE_URL .. "Core/SettingsManager.lua",
    Diagnostics     = BASE_URL .. "Modules/Diagnostics.lua",
    SessionInfo     = BASE_URL .. "Modules/SessionInfo.lua",
    Preferences     = BASE_URL .. "Modules/Preferences.lua",
}

local function log(message)
    print("[CART3R V2] " .. tostring(message))
end

local function loadRemoteModule(name, url)
    assert(type(game.HttpGet) == "function", "game:HttpGet n'est pas disponible dans cet environnement.")
    assert(type(loadstring) == "function", "loadstring n'est pas disponible dans cet environnement.")

    log("Telechargement de " .. name .. "...")
    local requestOk, source = pcall(function()
        return game:HttpGet(url)
    end)
    assert(requestOk, "Echec HTTP pour " .. name .. " : " .. tostring(source))
    assert(type(source) == "string" and #source > 0, "Source vide pour " .. name)

    local compiler, compileError = loadstring(source, "@CART3R/" .. name)
    assert(type(compiler) == "function", "Compilation impossible pour " .. name .. " : " .. tostring(compileError))

    local runOk, result = pcall(compiler)
    assert(runOk, "Erreur d'execution pendant le chargement de " .. name .. " : " .. tostring(result))
    assert(type(result) == "table", name .. " doit retourner une table Lua.")

    log(name .. " charge.")
    return result
end

local function assertMethod(object, methodName, label)
    assert(type(object) == "table", label .. " n'a pas retourne une table.")
    assert(type(object[methodName]) == "function", label .. " ne fournit pas la methode " .. methodName .. "().")
end

local interface
local moduleManager
local configManager
local settingsManager
local started = false

local function safeDestroy(object, methodName)
    if object and type(object[methodName]) == "function" then
        local ok, err = pcall(function()
            object[methodName](object)
        end)
        if not ok then
            warn("[CART3R V2] Nettoyage " .. methodName .. " : " .. tostring(err))
        end
    end
end

local function shutdown()
    if not started then
        return
    end
    started = false
    safeDestroy(moduleManager, "DestroyAll")
    safeDestroy(settingsManager, "Destroy")
    safeDestroy(configManager, "Destroy")
    safeDestroy(interface, "Destroy")
    log("Arret effectue.")
end

local ok, err = xpcall(function()
    -- 1. Charger tous les fichiers distants.
    local Interface = loadRemoteModule("Interface", SOURCES.Interface)
    local ModuleManager = loadRemoteModule("ModuleManager", SOURCES.ModuleManager)
    local ConfigManager = loadRemoteModule("ConfigManager", SOURCES.ConfigManager)
    local SettingsManager = loadRemoteModule("SettingsManager", SOURCES.SettingsManager)
    local Diagnostics = loadRemoteModule("Diagnostics", SOURCES.Diagnostics)
    local SessionInfo = loadRemoteModule("SessionInfo", SOURCES.SessionInfo)
    local Preferences = loadRemoteModule("Preferences", SOURCES.Preferences)

    -- 2. Verifier les points d'entree attendus.
    assertMethod(Interface, "new", "Interface")
    assertMethod(ModuleManager, "new", "ModuleManager")
    assertMethod(ConfigManager, "new", "ConfigManager")
    assertMethod(SettingsManager, "new", "SettingsManager")

    -- 3. Construire la configuration et les parametres.
    configManager = ConfigManager.new({
        Name = "Default",
        Defaults = {},
    })

    settingsManager = SettingsManager.new({
        ConfigManager = configManager,
        ConfigPrefix = "Settings.",
        Defaults = {
            Theme = "Dark",
            UIScale = 1,
            Notifications = true,
            ToggleKey = "RightShift",
        },
        Validators = {
            Notifications = function(value)
                if type(value) == "boolean" then
                    return true, value
                end
                return false, "Notifications doit etre un booleen."
            end,
            ToggleKey = function(value)
                local allowed = { RightShift = true, F4 = true, F6 = true, F8 = true }
                if allowed[value] then
                    return true, value
                end
                return false, "Touche non autorisee."
            end,
        },
    })

    local Players = game:GetService("Players")
    local player = Players.LocalPlayer
    assert(player, "Joueur local introuvable : le chargeur doit etre lance dans un contexte client.")
