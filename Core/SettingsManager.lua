-- CART3R V2 - Gestionnaire de parametres
-- ModuleScript Roblox Studio pour les experiences que tu possedes
-- ou que tu es autorise a tester.
--
-- Responsabilites : valeurs par defaut, validation, ecoute des changements
-- et liaison facultative avec ConfigManager.
-- Ce module ne sauvegarde pas tout seul sur disque ou sur le cloud.
--
-- Exemple :
-- local SettingsManager = require(path.To.SettingsManager)
-- local Settings = SettingsManager.new({
--     Defaults = { Theme = "Dark", UIScale = 1, Notifications = true },
-- })
-- Settings:OnChanged("Theme", function(newValue, oldValue)
--     print("Theme modifie :", oldValue, "->", newValue)
-- end)
-- Settings:Set("Theme", "Light")

local SettingsManager = {}
SettingsManager.__index = SettingsManager

local function deepCopy(value, seen)
    if type(value) ~= "table" then
        return value
    end

    seen = seen or {}
    assert(not seen[value], "Un parametre ne peut pas contenir de reference cyclique.")
    seen[value] = true

    local copy = {}
    for key, item in pairs(value) do
        copy[key] = deepCopy(item, seen)
    end

    seen[value] = nil
    return copy
end

local function validateKey(key)
    assert(type(key) == "string" and key:match("%S"), "La cle du parametre doit etre une chaine non vide.")
    return key
end

local function safeValidator(validator, value, key)
    if type(validator) ~= "function" then
        return true, value
    end

    local ok, accepted, result = pcall(validator, deepCopy(value), key)
    if not ok then
        return false, "Erreur du validateur pour '" .. key .. "' : " .. tostring(accepted)
    end
    if accepted ~= true then
        return false, tostring(result or accepted or "Valeur refusee pour '" .. key .. "'.")
    end

    -- Un validateur peut retourner une valeur normalisee en second resultat.
    if result ~= nil then
        return true, result
    end
    return true, value
end

function SettingsManager.new(options)
    options = options or {}
    assert(type(options) == "table", "Les options doivent etre une table.")

    local defaults = deepCopy(options.Defaults or {
        Theme = "Dark",
        UIScale = 1,
        Notifications = true,
        ToggleKey = "RightShift",
    })

    local self = setmetatable({
        _defaults = defaults,
        _values = deepCopy(defaults),
        _validators = options.Validators or {},
        _listeners = {},
        _configManager = options.ConfigManager,
        _configPrefix = options.ConfigPrefix or "Settings.",
        _destroyed = false,
    }, SettingsManager)

    assert(type(self._validators) == "table", "Validators doit etre une table.")
    assert(self._configManager == nil or type(self._configManager.Set) == "function", "ConfigManager doit exposer Set().")

    return self
end

function SettingsManager:_assertAlive()
    assert(not self._destroyed, "Le gestionnaire de parametres a ete detruit.")
end

function SettingsManager:Get(key, fallback)
    self:_assertAlive()
    validateKey(key)

    local value = self._values[key]
    if value == nil then
        return deepCopy(fallback)
    end
    return deepCopy(value)
end

function SettingsManager:GetAll()
    self:_assertAlive()
    return deepCopy(self._values)
end

function SettingsManager:Set(key, value, options)
    self:_assertAlive()
    validateKey(key)
    options = options or {}

    local valid, normalizedOrError = safeValidator(self._validators[key], value, key)
    if not valid then
        return false, normalizedOrError
    end

    local newValue = deepCopy(normalizedOrError)
    local oldValue = self._values[key]
    if oldValue == newValue then
        return true, false
    end

    self._values[key] = newValue
