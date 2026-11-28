-- CART3R V2
-- Module Manager

local ModuleManager = {}

ModuleManager.Modules = {}

function ModuleManager:Register(name, module)
    if type(name) ~= "string" or type(module) ~= "table" then
        return false
    end

    self.Modules[name] = module
    print("[CART3R] Module enregistré : " .. name)

    return true
end

function ModuleManager:Get(name)
    return self.Modules[name]
end

function ModuleManager:List()
    return self.Modules
end

return ModuleManager
