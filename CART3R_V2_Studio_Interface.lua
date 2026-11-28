--[[
    CART3R V2 — interface de diagnostic pour une expérience Roblox que tu possèdes.
    Installation : LocalScript dans StarterPlayer > StarterPlayerScripts.
    Contrôle : RightShift pour afficher/masquer le panneau.

    Cette version fournit l'interface, les interactions et des diagnostics locaux.
    Elle n'inclut ni ESP/aimbot, ni accès à CoreGui, ni exécution de code distant.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local GUI_NAME = "CART3RCommandCenter"
local previous = playerGui:FindFirstChild(GUI_NAME)
if previous then
    previous:Destroy()
end

local Theme = {
    Background = Color3.fromRGB(8, 6, 7),
    Panel = Color3.fromRGB(17, 11, 14),
    Panel2 = Color3.fromRGB(23, 13, 18),
    Surface = Color3.fromRGB(28, 17, 22),
    Accent = Color3.fromRGB(255, 35, 72),
    AccentDark = Color3.fromRGB(168, 13, 44),
    Text = Color3.fromRGB(244, 237, 240),
    Muted = Color3.fromRGB(165, 142, 150),
    Green = Color3.fromRGB(75, 205, 135),
    Border = Color3.fromRGB(75, 30, 43),
}

local State = {
    Visible = true,
    Minimized = false,
    Monitoring = true,
    CompactHud = false,
    RefreshInterval = 0.5,
    ToggleKey = Enum.KeyCode.RightShift,
    WaitingForKey = false,
}

local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 8)
    c.Parent = parent
    return c
end

local function stroke(parent, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color or Theme.Border
    s.Thickness = thickness or 1
    s.Transparency = transparency or 0
    s.Parent = parent
    return s
end

local function make(className, props, parent)
    local obj = Instance.new(className)
    for key, value in pairs(props or {}) do
        obj[key] = value
    end
    obj.Parent = parent
    return obj
end

local connections = {}
local liveConnection = nil

local gui = make("ScreenGui", {
    Name = GUI_NAME,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 20,
}, playerGui)

local main = make("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(660, 440),
    Position = UDim2.new(0.5, -330, 0.5, -220),
    BackgroundColor3 = Theme.Background,
    BorderSizePixel = 0,
}, gui)
corner(main, 14)
stroke(main, Theme.Border, 1, 0.15)

local topGlow = make("Frame", {
    Name = "TopAccent",
    Size = UDim2.new(1, 0, 0, 3),
    BackgroundColor3 = Theme.Accent,
    BorderSizePixel = 0,
}, main)
corner(topGlow, 3)

local header = make("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 58),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
}, main)
corner(header, 14)
make("Frame", {
    Size = UDim2.new(1, 0, 0, 14),
    Position = UDim2.new(0, 0, 1, -14),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
}, header)

local title = make("TextLabel", {
    Name = "Title",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(20, 8),
    Size = UDim2.new(1, -150, 0, 25),
    Font = Enum.Font.GothamBold,
    Text = "CART3R  /  COMMAND CENTER",
    TextColor3 = Theme.Text,
    TextSize = 16,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local subtitle = make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(21, 33),
    Size = UDim2.new(1, -150, 0, 15),
    Font = Enum.Font.Gotham,
    Text = "STUDIO TOOLKIT  •  LOCAL DIAGNOSTICS",
    TextColor3 = Theme.Muted,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local function headerButton(name, text, xOffset, color)
    local b = make("TextButton", {
        Name = name,
        Size = UDim2.fromOffset(30, 30),
        Position = UDim2.new(1, xOffset, 0, 14),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Font = Enum.Font.GothamBold,
        Text = text,
        TextColor3 = Theme.Text,
        TextSize = 17,
    }, header)
    corner(b, 7)
    return b
end

local minimizeButton = headerButton("Minimize", "−", -78, Theme.Surface)
local closeButton = headerButton("Close", "×", -40, Color3.fromRGB(112, 27, 45))

local sidebar = make("Frame", {
    Name = "Sidebar",
    Position = UDim2.fromOffset(12, 70),
    Size = UDim2.new(0, 150, 1, -84),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
}, main)
corner(sidebar, 10)

local sidePad = make("UIPadding", {
    PaddingTop = UDim.new(0, 12),
    PaddingLeft = UDim.new(0, 9),
    PaddingRight = UDim.new(0, 9),
}, sidebar)
local sideLayout = make("UIListLayout", {
    Padding = UDim.new(0, 7),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, sidebar)

local content = make("Frame", {
    Name = "Content",
    Position = UDim2.fromOffset(174, 70),
    Size = UDim2.new(1, -186, 1, -84),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
}, main)
corner(content, 10)

local pages = {}
local tabButtons = {}
local activePage = "Overview"

local function createPage(name)
    local page = make("Frame", {
        Name = name .. "Page",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
    }, content)

    local heading = make("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(18, 13),
        Size = UDim2.new(1, -36, 0, 28),
        Font = Enum.Font.GothamBold,
        Text = string.upper(name),
        TextColor3 = Theme.Text,
        TextSize = 17,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, page)

    local description = make("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(19, 42),
        Size = UDim2.new(1, -38, 0, 28),
        Font = Enum.Font.Gotham,
        Text = "Outils locaux pour ton expérience Roblox Studio.",
        TextColor3 = Theme.Muted,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, page)

    local body = make("ScrollingFrame", {
        Name = "Body",
        Position = UDim2.fromOffset(16, 78),
        Size = UDim2.new(1, -32, 1, -92),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Theme.Accent,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
    }, page)
    make("UIPadding", {
        PaddingRight = UDim.new(0, 5),
        PaddingBottom = UDim.new(0, 8),
    }, body)
    make("UIListLayout", {
        Padding = UDim.new(0, 9),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, body)

    pages[name] = {Frame = page, Body = body, Heading = heading, Description = description}
    return body
end

local function showPage(name)
    if not pages[name] then return end
    activePage = name
    for pageName, page in pairs(pages) do
        page.Frame.Visible = pageName == name
    end
    for tabName, button in pairs(tabButtons) do
        button.BackgroundColor3 = tabName == name and Theme.AccentDark or Theme.Surface
        button.TextColor3 = tabName == name and Theme.Text or Theme.Muted
    end
end

local function addTab(name, order)
    local b = make("TextButton", {
        Name = name .. "Tab",
        LayoutOrder = order,
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Font = Enum.Font.GothamSemibold,
        Text = name,
        TextColor3 = Theme.Muted,
        TextSize = 11,
    }, sidebar)
    corner(b, 7)
    tabButtons[name] = b
    b.Activated:Connect(function() showPage(name) end)
end

local overviewBody = createPage("Overview")
local diagBody = createPage("Diagnostics")
local perfBody = createPage("Performance")
local settingsBody = createPage("Settings")

addTab("Overview", 1)
addTab("Diagnostics", 2)
addTab("Performance", 3)
addTab("Settings", 4)

local function card(parent, height)
    local f = make("Frame", {
        Size = UDim2.new(1, -2, 0, height or 70),
        BackgroundColor3 = Theme.Panel2,
        BorderSizePixel = 0,
    }, parent)
    corner(f, 8)
    stroke(f, Theme.Border, 1, 0.45)
    return f
end

local function label(parent, text, pos, size, color, textSize, bold)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Position = pos,
        Size = size,
        Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        Text = text,
        TextColor3 = color or Theme.Text,
        TextSize = textSize or 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = true,
    }, parent)
end

local function actionButton(parent, text, callback)
    local b = make("TextButton", {
        Size = UDim2.new(1, -2, 0, 36),
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Font = Enum.Font.GothamSemibold,
        Text = text,
        TextColor3 = Theme.Text,
        TextSize = 11,
    }, parent)
    corner(b, 7)
    stroke(b, Theme.Border, 1, 0.35)
    b.Activated:Connect(callback)
    return b
end

local function rowToggle(parent, titleText, detail, initial, callback)
    local f = card(parent, 58)
    label(f, titleText, UDim2.fromOffset(12, 7), UDim2.new(1, -90, 0, 20), Theme.Text, 11, true)
    label(f, detail, UDim2.fromOffset(12, 29), UDim2.new(1, -100, 0, 17), Theme.Muted, 9, false)

    local button = make("TextButton", {
        Size = UDim2.fromOffset(58, 26),
        Position = UDim2.new(1, -70, 0.5, -13),
        BackgroundColor3 = initial and Theme.AccentDark or Theme.Surface,
        BorderSizePixel = 0,
        Font = Enum.Font.GothamBold,
        Text = initial and "ON" or "OFF",
        TextColor3 = Theme.Text,
        TextSize = 10,
    }, f)
    corner(button, 6)

    local value = initial
    button.Activated:Connect(function()
        value = not value
        button.Text = value and "ON" or "OFF"
        button.BackgroundColor3 = value and Theme.AccentDark or Theme.Surface
        callback(value)
    end)
    return button
end

-- OVERVIEW
local statsCard = card(overviewBody, 128)
label(statsCard, "ÉTAT DE LA SESSION", UDim2.fromOffset(13, 10), UDim2.new(1, -26, 0, 18), Theme.Accent, 9, true)
local statusValue = label(statsCard, "INITIALISATION…", UDim2.fromOffset(13, 34), UDim2.new(1, -26, 0, 24), Theme.Text, 16, true)
local statusDetail = label(statsCard, "CART3R est prêt à surveiller les métriques locales.", UDim2.fromOffset(13, 65), UDim2.new(1, -26, 0, 28), Theme.Muted, 10, false)

local fpsCard = card(overviewBody, 68)
label(fpsCard, "FPS ESTIMÉS", UDim2.fromOffset(12, 8), UDim2.new(0.5, -16, 0, 18), Theme.Muted, 9, true)
local fpsValue = label(fpsCard, "--", UDim2.new(0.5, 0, 0, 7), UDim2.new(0.5, -12, 0, 28), Theme.Text, 18, true)

local pingCard = card(overviewBody, 68)
label(pingCard, "PING", UDim2.fromOffset(12, 8), UDim2.new(0.5, -16, 0, 18), Theme.Muted, 9, true)
local pingValue = label(pingCard, "--", UDim2.new(0.5, 0, 0, 7), UDim2.new(0.5, -12, 0, 28), Theme.Text, 18, true)

local cameraCard = card(overviewBody, 68)
label(cameraCard, "CAMÉRA / FOV", UDim2.fromOffset(12, 8), UDim2.new(0.5, -16, 0, 18), Theme.Muted, 9, true)
local cameraValue = label(cameraCard, "--", UDim2.new(0.5, 0, 0, 7), UDim2.new(0.5, -12, 0, 28), Theme.Text, 18, true)

-- DIAGNOSTICS
local playerCard = card(diagBody, 94)
label(playerCard, "JOUEUR LOCAL", UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 18), Theme.Accent, 9, true)
local playerValue = label(playerCard, player.DisplayName .. "  (@" .. player.Name .. ")", UDim2.fromOffset(12, 31), UDim2.new(1, -24, 0, 20), Theme.Text, 12, true)
local healthValue = label(playerCard, "Santé : lecture…", UDim2.fromOffset(12, 57), UDim2.new(1, -24, 0, 18), Theme.Muted, 10, false)

local worldCard = card(diagBody, 94)
label(worldCard, "ENVIRONNEMENT", UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 18), Theme.Accent, 9, true)
local placeValue = label(worldCard, "PlaceId : " .. tostring(game.PlaceId), UDim2.fromOffset(12, 31), UDim2.new(1, -24, 0, 18), Theme.Text, 10, false)
local cameraDiagValue = label(worldCard, "Caméra : lecture…", UDim2.fromOffset(12, 57), UDim2.new(1, -24, 0, 18), Theme.Muted, 10, false)

local diagnosticStatus = label(diagBody, "Les informations affichées proviennent du client local de ton expérience.", UDim2.fromOffset(2, 0), UDim2.new(1, -4, 0, 35), Theme.Muted, 9, false)

actionButton(diagBody, "Actualiser les diagnostics", function()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    healthValue.Text = humanoid and ("Santé : " .. math.floor(humanoid.Health) .. " / " .. math.floor(humanoid.MaxHealth)) or "Santé : personnage absent"
    local camera = workspace.CurrentCamera
    cameraDiagValue.Text = camera and ("Caméra : FOV " .. math.floor(camera.FieldOfView) .. "°") or "Caméra : indisponible"
    diagnosticStatus.Text = "Diagnostic actualisé à " .. os.date("%H:%M:%S")
end)

-- PERFORMANCE
local hud
rowToggle(perfBody, "Surveillance en direct", "Actualise les métriques locales du tableau de bord.", State.Monitoring, function(v)
    State.Monitoring = v
    if not v then statusValue.Text = "SURVEILLANCE EN PAUSE" end
end)
rowToggle(perfBody, "Mini HUD", "Affiche un petit indicateur FPS / ping dans ton expérience.", State.CompactHud, function(v)
    State.CompactHud = v
    if hud then hud.Visible = v end
end)

local intervalCard = card(perfBody, 78)
label(intervalCard, "INTERVALLE D'ACTUALISATION", UDim2.fromOffset(12, 7), UDim2.new(1, -24, 0, 18), Theme.Text, 10, true)
local intervalValue = label(intervalCard, "0,5 s", UDim2.fromOffset(12, 29), UDim2.new(0, 65, 0, 20), Theme.Accent, 11, true)
local slower = make("TextButton", {
    Size = UDim2.fromOffset(34, 28),
    Position = UDim2.new(1, -86, 0, 25),
    BackgroundColor3 = Theme.Surface,
    BorderSizePixel = 0,
    Text = "−",
    TextColor3 = Theme.Text,
    Font = Enum.Font.GothamBold,
    TextSize = 16,
}, intervalCard)
corner(slower, 6)
local faster = make("TextButton", {
    Size = UDim2.fromOffset(34, 28),
    Position = UDim2.new(1, -44, 0, 25),
    BackgroundColor3 = Theme.Surface,
    BorderSizePixel = 0,
    Text = "+",
    TextColor3 = Theme.Text,
    Font = Enum.Font.GothamBold,
    TextSize = 16,
}, intervalCard)
corner(faster, 6)
local function updateInterval(delta)
    State.RefreshInterval = math.clamp(math.floor((State.RefreshInterval + delta) * 10 + 0.5) / 10, 0.2, 2)
    intervalValue.Text = string.format("%.1f s", State.RefreshInterval):gsub("%.", ",")
end
slower.Activated:Connect(function() updateInterval(-0.1) end)
faster.Activated:Connect(function() updateInterval(0.1) end)

-- SETTINGS
local keyCard = card(settingsBody, 76)
label(keyCard, "RACCOURCI DU PANNEAU", UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 18), Theme.Text, 10, true)
local keyButton = make("TextButton", {
    Size = UDim2.fromOffset(150, 30),
    Position = UDim2.new(1, -162, 0, 34),
    BackgroundColor3 = Theme.Surface,
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = State.ToggleKey.Name,
    TextColor3 = Theme.Text,
    TextSize = 10,
}, keyCard)
corner(keyButton, 6)

local keyHint = label(settingsBody, "Clique sur le raccourci puis appuie sur une touche. Échap annule la sélection.", UDim2.fromOffset(2, 0), UDim2.new(1, -4, 0, 34), Theme.Muted, 9, false)

local resetButton = actionButton(settingsBody, "Réinitialiser la position du panneau", function()
    main.Position = UDim2.new(0.5, -330, 0.5, -220)
end)

local about = card(settingsBody, 76)
label(about, "CART3R V2 — STUDIO EDITION", UDim2.fromOffset(12, 10), UDim2.new(1, -24, 0, 19), Theme.Accent, 10, true)
label(about, "Interface autonome de diagnostic. Elle ne charge aucun script distant et ne modifie pas les autres expériences.", UDim2.fromOffset(12, 32), UDim2.new(1, -24, 0, 35), Theme.Muted, 9, false)

-- Tab init
showPage("Overview")

-- Compact diagnostic HUD
hud = make("Frame", {
    Name = "CompactHUD",
    Size = UDim2.fromOffset(155, 42),
    Position = UDim2.new(1, -170, 0, 14),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
    Visible = false,
}, gui)
corner(hud, 8)
stroke(hud, Theme.Border, 1, 0.2)
local hudText = label(hud, "FPS --  |  PING --", UDim2.fromOffset(10, 0), UDim2.new(1, -20, 1, 0), Theme.Text, 10, true)

-- Visibility / minimize / close
local function setMinimized(value)
    State.Minimized = value
    sidebar.Visible = not value
    content.Visible = not value
    main.Size = value and UDim2.fromOffset(660, 58) or UDim2.fromOffset(660, 440)
    minimizeButton.Text = value and "+" or "−"
end

minimizeButton.Activated:Connect(function()
    setMinimized(not State.Minimized)
end)

closeButton.Activated:Connect(function()
    if liveConnection then liveConnection:Disconnect() end
    for _, connection in ipairs(connections) do
        if connection.Connected then connection:Disconnect() end
    end
    gui:Destroy()
end)

-- Draggable header
local dragging = false
local dragStart = nil
local startPosition = nil
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
    end
end)

table.insert(connections, UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end))

table.insert(connections, UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end))

keyButton.Activated:Connect(function()
    State.WaitingForKey = true
    keyButton.Text = "Appuie sur une touche…"
end)

table.insert(connections, UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

    if State.WaitingForKey then
        if input.KeyCode == Enum.KeyCode.Escape then
            State.WaitingForKey = false
            keyButton.Text = State.ToggleKey.Name
            return
        end
        if input.KeyCode ~= Enum.KeyCode.Unknown then
            State.ToggleKey = input.KeyCode
            State.WaitingForKey = false
            keyButton.Text = input.KeyCode.Name
            return
        end
    end

    if not gameProcessed and input.KeyCode == State.ToggleKey then
        State.Visible = not State.Visible
        main.Visible = State.Visible
    end
end))

-- Live metrics
local fps = 0
local elapsed = 0
local lastRenderStep = os.clock()

liveConnection = RunService.RenderStepped:Connect(function()
    local now = os.clock()
    local dt = now - lastRenderStep
    lastRenderStep = now
    if dt > 0 then
        fps = fps * 0.85 + (1 / dt) * 0.15
    end

    if not State.Monitoring then return end
    elapsed += dt
    if elapsed < State.RefreshInterval then return end
    elapsed = 0

    local pingText = "N/A"
    local ok, value = pcall(function()
        return player:GetNetworkPing() * 1000
    end)
    if ok and typeof(value) == "number" then
        pingText = tostring(math.floor(value + 0.5)) .. " ms"
    end

    local camera = workspace.CurrentCamera
    local fovText = camera and (tostring(math.floor(camera.FieldOfView + 0.5)) .. "°") or "N/A"

    fpsValue.Text = tostring(math.floor(fps + 0.5))
    pingValue.Text = pingText
    cameraValue.Text = fovText
    statusValue.Text = "OPÉRATIONNEL"
    statusDetail.Text = "Métriques locales actualisées · " .. os.date("%H:%M:%S")
    hudText.Text = "FPS " .. tostring(math.floor(fps + 0.5)) .. "  |  " .. pingText
    hud.Visible = State.CompactHud
end)

-- Initial diagnostic values
local character = player.Character
local humanoid = character and character:FindFirstChildOfClass("Humanoid")
healthValue.Text = humanoid and ("Santé : " .. math.floor(humanoid.Health) .. " / " .. math.floor(humanoid.MaxHealth)) or "Santé : personnage absent"

print("[CART3R V2] Interface Studio chargée. Raccourci : " .. State.ToggleKey.Name)
