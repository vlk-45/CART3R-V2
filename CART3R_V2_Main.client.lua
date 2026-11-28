-- CART3R V2 - Chargeur principal distant
-- Ce fichier central recupere les composants du depot GitHub, les compile,
-- puis les initialise dans l'ordre des dependances.
-- Depot : https://github.com/vlk-45/CART3R-V2

local BASE_URL = "https://raw.githubusercontent.com/vlk-45/CART3R-V2/refs/heads/main/"

-- Registre central : toutes les branches de CART3R sont referencees ici.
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
    local ok, source = pcall(function()
        return game:HttpGet(url)
    end)
    assert(ok, "Echec HTTP pour " .. name .. " : " .. tostring(source))
    assert(type(source) == "string" and #source > 0, "Source vide pour " .. name)

    local compiler, compileError = loadstring(source, "@CART3R/" .. name)
    assert(type(compiler) == "function", "Compilation impossible pour " .. name .. " : " .. tostring(compileError))

    local ran, result = pcall(compiler)
    assert(ran, "Erreur pendant le chargement de " .. name .. " : " .. tostring(result))
    assert(type(result) == "table", name .. " doit retourner une table Lua.")

    log(name .. " charge.")
    return result
end

local function safeCall(object, methodName)
    if object and type(object[methodName]) == "function" then
        pcall(function()
            object[methodName](object)
        end)
    end
end

local interface
local moduleManager
local configManager
local settingsManager
local started = false

local function shutdown()
    if not started then return end
    started = false
    safeCall(moduleManager, "DestroyAll")
    safeCall(settingsManager, "Destroy")
    safeCall(configManager, "Destroy")
    safeCall(interface, "Destroy")
    log("Arret effectue.")
end

local ok, err = xpcall(function()
    -- 1. Telecharger les composants dans l'ordre de leurs dependances.
    local Interface = loadRemoteModule("Interface", SOURCES.Interface)
    local ModuleManager = loadRemoteModule("ModuleManager", SOURCES.ModuleManager)
    local ConfigManager = loadRemoteModule("ConfigManager", SOURCES.ConfigManager)
    local SettingsManager = loadRemoteModule("SettingsManager", SOURCES.SettingsManager)
    local Diagnostics = loadRemoteModule("Diagnostics", SOURCES.Diagnostics)
    local SessionInfo = loadRemoteModule("SessionInfo", SOURCES.SessionInfo)
    local Preferences = loadRemoteModule("Preferences", SOURCES.Preferences)

    -- 2. Construire les gestionnaires centraux.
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
                return type(value) == "boolean", "Notifications doit etre un booleen."
            end,
            ToggleKey = function(value)
                local allowed = { RightShift = true, F4 = true, F6 = true, F8 = true }
                return allowed[value] == true, "Touche non autorisee."
            end,
        },
    })

    local Players = game:GetService("Players")
    local player = Players.LocalPlayer
    assert(player, "Joueur local introuvable : lance CART3R depuis un contexte client.")

    interface = Interface.new({
        Title = "CART3R V2",
        ToggleKey = Enum.KeyCode[settingsManager:Get("ToggleKey", "RightShift")],
    })

    local context = {
        Interface = interface,
        Config = configManager,
        Settings = settingsManager,
        Player = player,
        Root = nil,
    }

    moduleManager = ModuleManager.new(context)

    -- 3. Enregistrer, initialiser puis activer les modules fonctionnels.
    moduleManager:Register("Diagnostics", Diagnostics)
    moduleManager:Register("SessionInfo", SessionInfo)
    moduleManager:Register("Preferences", Preferences)
