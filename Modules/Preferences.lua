-- CART3R V2 - Module des preferences
-- ModuleScript a placer dans Modules/Preferences.lua.
-- Utilise SettingsManager et l'interface CART3R dans une experience autorisee.
-- Les preferences gerees ici sont les notifications et la touche d'affichage.

local Preferences = {
    Name = "Preferences",
    Description = "Gere les preferences locales de CART3R.",
}

local TOGGLE_KEYS = { "RightShift", "F4", "F6", "F8" }

local function validKeyName(value)
    for _, name in ipairs(TOGGLE_KEYS) do
        if name == value then
            return name
        end
    end
    return "RightShift"
end

function Preferences:Init(context)
    assert(type(context) == "table", "Preferences attend un contexte CART3R.")
    assert(context.Interface, "Le contexte CART3R doit fournir Interface.")
    assert(context.Settings, "Le contexte CART3R doit fournir SettingsManager.")

    self._context = context
    self._settings = context.Settings
    self._interface = context.Interface
    self._syncing = false
    self._unsubscribers = {}

    local page = self._interface:Page("Preferences")
    local general = page:Section("Preferences generales")

    self._notifications = general:Toggle(
        "Activer les notifications",
        self._settings:Get("Notifications", true),
        function(enabled)
            if self._syncing then return end
            local ok, err = self._settings:Set("Notifications", enabled)
            if not ok then
                self._interface:Notify("Erreur de preference : " .. tostring(err))
            end
        end
    )

    local currentKey = validKeyName(self._settings:Get("ToggleKey", "RightShift"))
    self._keybind = general:Dropdown(
        "Touche afficher/masquer",
        TOGGLE_KEYS,
        currentKey,
        function(keyName)
            if self._syncing then return end
            local ok, err = self._settings:Set("ToggleKey", keyName)
            if not ok then
                self._interface:Notify("Erreur de touche : " .. tostring(err))
            else
                self._interface.ToggleKey = Enum.KeyCode[keyName]
                self._interface:Notify("Touche CART3R : " .. keyName)
            end
        end
    )

    local info = page:Section("Information")
    info:Label("Les preferences sont conservees pendant cette session.")
    info:Label("La sauvegarde persistante sera raccordee au stockage plus tard.")

    page:Section("Actions"):Button("Restaurer les preferences par defaut", function()
        local ok, err = self._settings:ResetAll()
        if not ok then
            self._interface:Notify("Reinitialisation impossible : " .. tostring(err))
            return
        end
        self:_SyncControls()
        self._interface:Notify("Preferences restaurees.")
    end)

    self._page = page
end

function Preferences:_SyncControls()
    if not self._settings then return end
    self._syncing = true

    local notifications = self._settings:Get("Notifications", true)
    local keyName = validKeyName(self._settings:Get("ToggleKey", "RightShift"))

    if self._notifications then
        self._notifications:Set(notifications)
    end
    if self._keybind then
        self._keybind:Set(keyName)
    end
    if self._interface then
        self._interface.ToggleKey = Enum.KeyCode[keyName]
    end

    self._syncing = false
end

function Preferences:Start()
    if self._started then return end
    self._started = true
    self:_SyncControls()

    table.insert(self._unsubscribers, self._settings:OnChanged("Notifications", function()
        self:_SyncControls()
    end))
    table.insert(self._unsubscribers, self._settings:OnChanged("ToggleKey", function()
        self:_SyncControls()
    end))
end

function Preferences:Stop()
    self._started = false
    for _, unsubscribe in ipairs(self._unsubscribers or {}) do
        pcall(unsubscribe)
    end
    table.clear(self._unsubscribers or {})
end

function Preferences:Destroy()
    self:Stop()
    self._notifications = nil
    self._keybind = nil
    self._page = nil
    self._settings = nil
    self._interface = nil
    self._context = nil
end

return Preferences
