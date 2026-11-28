-- CART3R V2
-- Settings Manager

local SettingsManager = {}

SettingsManager.Data = {}

function SettingsManager:Set(moduleName, settingName, value)
    if type(moduleName) ~= "string" then
        return false
    end

    if type(settingName) ~= "string" then
        return false
    end

    self.Data[moduleName] = self.Data[moduleName] or {}
    self.Data[moduleName][settingName] = value

    return true
end

function SettingsManager:Get(moduleName, settingName, defaultValue)
    local module = self.Data[moduleName]

    if not module or module[settingName] == nil then
        return defaultValue
    end

    return module[settingName]
end

function SettingsManager:GetModule(moduleName)
    self.Data[moduleName] = self.Data[moduleName] or {}

    return self.Data[moduleName]
end

function SettingsManager:Reset(moduleName)
    self.Data[moduleName] = {}
end

function SettingsManager:ResetAll()
    self.Data = {}
end

return SettingsManager
