-- CART3R V2 - Module de diagnostic local
-- ModuleScript a placer dans Modules/Diagnostics.lua.
-- Fonctionne dans une experience Roblox que tu possedes ou es autorise a tester.
-- Affiche des informations locales de session : joueur, personnage, sante,
-- FPS estimes et memoire du client (si la mesure est disponible).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local Diagnostics = {
    Name = "Diagnostics",
    Description = "Affiche des informations locales sur la session et le personnage.",
}

local UPDATE_INTERVAL = 1

function Diagnostics:Init(context)
    assert(type(context) == "table", "Diagnostics attend un contexte CART3R.")
    assert(context.Interface, "Le contexte CART3R doit fournir Interface.")

    self._context = context
    self._player = Players.LocalPlayer
    assert(self._player, "Diagnostics doit etre initialise depuis un LocalScript.")

    local page = context.Interface:Page("Diagnostics")
    local section = page:Section("Session locale")

    self._labels = {
        Player = section:Label("Joueur : ..."),
        Character = section:Label("Personnage : ..."),
        Health = section:Label("Sante : ..."),
        FPS = section:Label("FPS : ..."),
        Memory = section:Label("Memoire client : indisponible"),
        Status = section:Label("Etat : pret"),
    }

    local actions = page:Section("Actions")
    actions:Button("Actualiser maintenant", function()
        self:_Refresh()
    end)

    self._page = page
    self:_Refresh()
end

function Diagnostics:_Refresh(fps)
    if not self._labels or not self._player then
        return
    end

    local player = self._player
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")

    self._labels.Player.Text = "Joueur : " .. player.Name .. " (" .. tostring(player.UserId) .. ")"
    self._labels.Character.Text = "Personnage : " .. (character and character.Name or "non charge")

    if humanoid then
        self._labels.Health.Text = string.format("Sante : %.0f / %.0f", humanoid.Health, humanoid.MaxHealth)
    else
        self._labels.Health.Text = "Sante : personnage ou Humanoid indisponible"
    end

    if fps then
        self._labels.FPS.Text = string.format("FPS estimes : %.0f", fps)
    end

    local memoryOk, memoryMb = pcall(function()
        return Stats:GetTotalMemoryUsageMb()
    end)
    if memoryOk and type(memoryMb) == "number" then
        self._labels.Memory.Text = string.format("Memoire client : %.1f MB", memoryMb)
    else
        self._labels.Memory.Text = "Memoire client : mesure indisponible"
    end

    self._labels.Status.Text = "Etat : actif"
end

function Diagnostics:Start()
    if self._connection then
        return
    end

    self._elapsed = 0
    self._frames = 0
    self._connection = RunService.Heartbeat:Connect(function(deltaTime)
        self._elapsed += deltaTime
        self._frames += 1

        if self._elapsed >= UPDATE_INTERVAL then
            local fps = self._frames / self._elapsed
            self._elapsed = 0
            self._frames = 0
            self:_Refresh(fps)
        end
    end)

    self:_Refresh()
end

function Diagnostics:Stop()
    if self._connection then
        self._connection:Disconnect()
        self._connection = nil
    end

    if self._labels and self._labels.Status then
        self._labels.Status.Text = "Etat : en pause"
    end
end

function Diagnostics:Destroy()
    self:Stop()
    self._labels = nil
    self._page = nil
    self._player = nil
    self._context = nil
end

return Diagnostics
