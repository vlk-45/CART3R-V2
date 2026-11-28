-- CART3R V2 - Lanceur principal (LocalScript)
-- A utiliser uniquement dans une experience Roblox que tu possedes
-- ou pour laquelle tu as une autorisation de test.
--
-- Arborescence attendue sous le meme dossier que ce LocalScript :
--   Core/ModuleManager.lua
--   Core/ConfigManager.lua
--   Core/SettingsManager.lua
--   Library/Interface.lua
--   Modules/Diagnostics.lua
--   Modules/SessionInfo.lua
--   Modules/Preferences.lua
--
-- Place le dossier CART3R_V2 dans StarterPlayer > StarterPlayerScripts,
-- avec les sous-dossiers ci-dessus et ce LocalScript a sa racine.

local root = script.Parent

local function requireModule(folderName, moduleName)
    local folder = root:WaitForChild(folderName, 10)
    assert(folder, "Dossier introuvable : " .. folderName)

    local moduleScript = folder:WaitForChild(moduleName, 10)
    assert(moduleScript and moduleScript:IsA("ModuleScript"),
        "ModuleScript introuvable : " .. folderName .. "/" .. moduleName)

    return require(moduleScript)
end

local function safeDestroy(object, methodName)
    if object and type(object[methodName]) == "function" then
        local ok, err = pcall(function()
            object[methodName](object)
        end)
        if not ok then
            warn("[CART3R] Nettoyage impossible (" .. methodName .. ") : " .. tostring(err))
        end
    end
end

local interface
local moduleManager
local configManager
local settingsManager
local shuttingDown = false

local function shutdown()
    if shuttingDown then return end
    shuttingDown = true

    safeDestroy(moduleManager, "DestroyAll")
    safeDestroy(settingsManager, "Destroy")
    safeDestroy(configManager, "Destroy")
    safeDestroy(interface, "Destroy")
end

local ok, err = xpcall(function()
    -- Bibliotheque graphique et gestionnaires centraux.
    local Interface = requireModule("Library", "Interface")
    local ModuleManager = requireModule("Core", "ModuleManager")
    local ConfigManager = requireModule("Core", "ConfigManager")
    local SettingsManager = requireModule("Core", "SettingsManager")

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

    interface = Interface.new({
        Title = "CART3R V2",
        ToggleKey = Enum.KeyCode[settingsManager:Get("ToggleKey", "RightShift")],
    })

    local context = {
        Interface = interface,
        Config = configManager,
        Settings = settingsManager,
        Player = game:GetService("Players").LocalPlayer,
        Root = root,
    }

    moduleManager = ModuleManager.new(context)

    -- Enregistrement des modules locaux.
    moduleManager:Register("Diagnostics", requireModule("Modules", "Diagnostics"))
    moduleManager:Register("SessionInfo", requireModule("Modules", "SessionInfo"))
    moduleManager:Register("Preferences", requireModule("Modules", "Preferences"))

    -- Chaque module construit ses pages pendant Init().
    local loadResults = moduleManager:LoadAll()
    for moduleName, result in pairs(loadResults) do
        if not result.Success then
            warn("[CART3R] " .. moduleName .. " non initialise : " .. tostring(result.Error))
        end
    end

    -- Activation des modules de base.
    for _, moduleName in ipairs({ "Diagnostics", "SessionInfo", "Preferences" }) do
        local enabled, enableError = moduleManager:Enable(moduleName)
        if not enabled then
            warn("[CART3R] " .. moduleName .. " non active : " .. tostring(enableError))
        end
    end

    -- Page de controle avec un interrupteur par module.
    moduleManager:CreateInterfacePage(interface, "Modules")

    interface:Notify("CART3R V2 est initialise.", 4)
    print("[CART3R] Initialisation terminee. Touche d'affichage : " .. settingsManager:Get("ToggleKey", "RightShift"))
end, debug.traceback)

if not ok then
    warn("[CART3R] Erreur au demarrage :\n" .. tostring(err))
    shutdown()
    return
end

-- Nettoyage si le LocalScript est retire de l'experience.
script.Destroying:Connect(shutdown)
