-- CART3R V2 - Module d'informations de session
-- ModuleScript a placer dans Modules/SessionInfo.lua.
-- Destine a une experience Roblox que tu possedes ou que tu es autorise a tester.
-- Affiche des informations generales sur le joueur et la session locale.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local SessionInfo = {
    Name = "SessionInfo",
    Description = "Affiche les informations du joueur et de la session Roblox en cours.",
}

local UPDATE_INTERVAL = 1

local function safeText(value)
    if value == nil or value == "" then
        return "indisponible"
    end
    return tostring(value)
end

function SessionInfo:Init(context)
    assert(type(context) == "table", "SessionInfo attend un contexte CART3R.")
    assert(context.Interface, "Le contexte CART3R doit fournir Interface.")

    self._context = context
    self._player = Players.LocalPlayer
    assert(self._player, "SessionInfo doit etre initialise depuis un LocalScript.")

    local page = context.Interface:Page("Session")
    local identity = page:Section("Joueur")
    local environment = page:Section("Experience")
    local state = page:Section("Etat local")

    self._labels = {
        DisplayName = identity:Label("Nom affiche : ..."),
        Username = identity:Label("Identifiant : ..."),
        UserId = identity:Label("UserId : ..."),
        AccountAge = identity:Label("Age du compte : ..."),
        Membership = identity:Label("Abonnement : ..."),
        PlaceId = environment:Label("PlaceId : ..."),
        JobId = environment:Label("Serveur : ..."),
        Character = state:Label("Personnage : ..."),
        Clock = state:Label("Heure locale : ..."),
        Status = state:Label("Actualisation : en attente"),
    }

    page:Section("Actions"):Button("Actualiser maintenant", function()
        self:_Refresh()
    end)

    self._page = page
    self:_Refresh()
end

function SessionInfo:_Refresh()
    if not self._labels or not self._player then
        return
    end

    local player = self._player
    local labels = self._labels
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")

    labels.DisplayName.Text = "Nom affiche : " .. safeText(player.DisplayName)
    labels.Username.Text = "Identifiant : @" .. safeText(player.Name)
    labels.UserId.Text = "UserId : " .. safeText(player.UserId)
    labels.AccountAge.Text = "Age du compte : " .. safeText(player.AccountAge) .. " jours"
    labels.Membership.Text = "Abonnement : " .. safeText(player.MembershipType.Name)
    labels.PlaceId.Text = "PlaceId : " .. safeText(game.PlaceId)
    labels.JobId.Text = "Serveur : " .. (game.JobId ~= "" and game.JobId or "session de test locale")

    if character then
        labels.Character.Text = "Personnage : " .. character.Name .. (humanoid and " (Humanoid present)" or " (Humanoid absent)")
    else
        labels.Character.Text = "Personnage : non charge"
    end

    labels.Clock.Text = "Heure locale : " .. os.date("%H:%M:%S")
    labels.Status.Text = "Actualisation : " .. (self._running and "active" or "manuelle")
end

function SessionInfo:Start()
    if self._connection then
        return
    end

    self._running = true
    self._elapsed = 0
    self._connection = RunService.Heartbeat:Connect(function(deltaTime)
        self._elapsed += deltaTime
        if self._elapsed >= UPDATE_INTERVAL then
            self._elapsed = 0
            self:_Refresh()
        end
    end)
    self:_Refresh()
end

function SessionInfo:Stop()
    self._running = false
    if self._connection then
        self._connection:Disconnect()
        self._connection = nil
    end
    if self._labels and self._labels.Status then
        self._labels.Status.Text = "Actualisation : en pause"
    end
end

function SessionInfo:Destroy()
    self:Stop()
    self._labels = nil
    self._page = nil
    self._player = nil
    self._context = nil
end

return SessionInfo
