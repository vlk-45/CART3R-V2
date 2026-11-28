-- CART3R V2 - Gestionnaire de configurations
-- ModuleScript Roblox Studio pour les experiences que tu possedes
-- ou que tu es autorise a tester.
--
-- Ce module gere les configurations en memoire et leur export/import JSON.
-- Il ne pretend pas ecrire sur le disque du joueur : pour une sauvegarde
-- persistante, fournis un adaptateur Storage cote serveur (DataStore, etc.).
--
-- Exemple :
-- local ConfigManager = require(path.To.ConfigManager)
-- local Config = ConfigManager.new({ Name = "Default" })
-- Config:Set("Theme", "Dark")
-- local json = Config:Export()
-- Config:Import(json, "Backup")

local HttpService = game:GetService("HttpService")

local ConfigManager = {}
ConfigManager.__index = ConfigManager

local function deepCopy(value, seen)
    if type(value) ~= "table" then
        return value
    end

    seen = seen or {}
    if seen[value] then
        error("Une configuration ne peut pas contenir de reference cyclique.", 3)
    end

    seen[value] = true
    local copy = {}
    for key, item in pairs(value) do
        local keyType = type(key)
        if keyType ~= "string" and keyType ~= "number" then
            error("Les cles de configuration doivent etre des chaines ou des nombres.", 3)
        end
        copy[key] = deepCopy(item, seen)
    end
    seen[value] = nil
    return copy
end

local function validateName(name)
    assert(type(name) == "string" and name:match("%S"), "Le nom de configuration doit etre une chaine non vide.")
    assert(#name <= 64, "Le nom de configuration est limite a 64 caracteres.")
    return name
end

function ConfigManager.new(options)
    options = options or {}
    local firstName = validateName(options.Name or "Default")

    local self = setmetatable({
        _configs = { [firstName] = {} },
        _activeName = firstName,
        _storage = options.Storage,
        _version = 1,
        _destroyed = false,
    }, ConfigManager)

    if options.Defaults then
        self._configs[firstName] = deepCopy(options.Defaults)
    end

    return self
end

function ConfigManager:_assertAlive()
    assert(not self._destroyed, "Le gestionnaire de configurations a ete detruit.")
end

function ConfigManager:Create(name, initialData)
    self:_assertAlive()
    name = validateName(name)
    if self._configs[name] then
        return false, "Cette configuration existe deja : " .. name
    end

    self._configs[name] = deepCopy(initialData or {})
    return true
end

function ConfigManager:Delete(name)
    self:_assertAlive()
    name = validateName(name)
    if not self._configs[name] then
        return false, "Configuration introuvable : " .. name
    end

    if name == self._activeName then
        return false, "Impossible de supprimer la configuration active."
    end

    self._configs[name] = nil
    return true
end

function ConfigManager:SetActive(name)
    self:_assertAlive()
    name = validateName(name)
    if not self._configs[name] then
        return false, "Configuration introuvable : " .. name
    end

    self._activeName = name
    return true
end

function ConfigManager:GetActiveName()
    self:_assertAlive()
    return self._activeName
end

function ConfigManager:Get(key, fallback)
    self:_assertAlive()
    local value = self._configs[self._activeName][key]
    if value == nil then
        return deepCopy(fallback)
    end
    return deepCopy(value)
end

function ConfigManager:Set(key, value)
    self:_assertAlive()
    assert(type(key) == "string" and key:match("%S"), "La cle doit etre une chaine non vide.")
    self._configs[self._activeName][key] = deepCopy(value)
    return true
