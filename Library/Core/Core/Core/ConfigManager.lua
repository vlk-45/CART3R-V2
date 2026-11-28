-- CART3R V2
-- Config Manager

local ConfigManager = {}

ConfigManager.Configs = {}
ConfigManager.ActiveConfig = nil

function ConfigManager:Create(name, settings)
    if type(name) ~= "string" then
        return false
    end

    self.Configs[name] = settings or {}
    return true
end

function ConfigManager:Load(name)
    local config = self.Configs[name]

    if not config then
        return nil
    end

    self.ActiveConfig = name
    return config
end

function ConfigManager:Delete(name)
    if not self.Configs[name] then
        return false
    end

    self.Configs[name] = nil

    if self.ActiveConfig == name then
        self.ActiveConfig = nil
    end

    return true
end

function ConfigManager:List()
    return self.Configs
end

return ConfigManager
