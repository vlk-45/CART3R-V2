-- CART3R V2 - Gestionnaire de modules
-- ModuleScript Roblox Studio, pour les experiences que tu possedes
-- ou que tu es autorise a tester.
--
-- Contrat d'un module :
-- {
--     Name = "Nom du module",              -- facultatif
--     Description = "Description",         -- facultatif
--     Init = function(context) end,         -- preparation, appelee une seule fois
--     Start = function(context) end,        -- activation
--     Stop = function(context) end,         -- desactivation
--     Destroy = function(context) end,      -- nettoyage final, facultatif
-- }
--
-- Utilisation :
-- local Manager = require(path.To.ModuleManager).new({})
-- Manager:Register("Exemple", require(path.To.ExempleModule))
-- Manager:LoadAll()
-- Manager:Enable("Exemple")

local ModuleManager = {}
ModuleManager.__index = ModuleManager

local function safeCall(label, callback, ...)
    if type(callback) ~= "function" then
        return true
    end

    local ok, result = pcall(callback, ...)
    if not ok then
        warn("[CART3R] " .. label .. " : " .. tostring(result))
        return false, result
    end

    return true, result
end

local function normalizeName(name)
    assert(type(name) == "string" and name:gsub("%s", "") ~= "", "Le nom du module doit etre une chaine non vide.")
    return name
end

function ModuleManager.new(context)
    return setmetatable({
        _context = context or {},
        _modules = {},
        _order = {},
        _destroyed = false,
    }, ModuleManager)
end

function ModuleManager:Register(name, definition)
    assert(not self._destroyed, "Le gestionnaire a ete detruit.")
    name = normalizeName(name)
    assert(type(definition) == "table", "La definition du module doit etre une table.")
    assert(not self._modules[name], "Un module portant ce nom est deja enregistre : " .. name)

    local entry = {
        Name = name,
        Description = tostring(definition.Description or ""),
        Definition = definition,
        Loaded = false,
        Enabled = false,
        Error = nil,
    }

    self._modules[name] = entry
    table.insert(self._order, name)
    return entry
end

function ModuleManager:Load(name)
    assert(not self._destroyed, "Le gestionnaire a ete detruit.")
    local entry = self._modules[name]
    if not entry then
        return false, "Module introuvable : " .. tostring(name)
    end
    if entry.Loaded then
        return true
    end

    local ok, err = safeCall("Initialisation de " .. name, entry.Definition.Init, entry.Definition, self._context, self)
    if not ok then
        entry.Error = tostring(err)
        return false, entry.Error
    end

    entry.Loaded = true
    entry.Error = nil
    return true
end

function ModuleManager:LoadAll()
    local results = {}
    for _, name in ipairs(self._order) do
        local ok, err = self:Load(name)
        results[name] = { Success = ok, Error = err }
    end
    return results
end

function ModuleManager:Enable(name)
    assert(not self._destroyed, "Le gestionnaire a ete detruit.")
    local entry = self._modules[name]
    if not entry then
        return false, "Module introuvable : " .. tostring(name)
    end
    if entry.Enabled then
        return true
    end

    local loaded, loadError = self:Load(name)
    if not loaded then
        return false, loadError
    end

    local ok, err = safeCall("Activation de " .. name, entry.Definition.Start, entry.Definition, self._context, self)
    if not ok then
        entry.Error = tostring(err)
        return false, entry.Error
    end

    entry.Enabled = true
    entry.Error = nil
    return true
end

function ModuleManager:Disable(name)
