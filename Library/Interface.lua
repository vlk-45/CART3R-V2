-- CART3R V2 - Bibliotheque graphique
-- ModuleScript Roblox Studio, pour les experiences que tu possedes ou es autorise a tester.
-- API : local UI = Interface.new({Title = "CART3R"})
--       local page = UI:Page("Accueil")
--       local section = page:Section("Outils")
--       section:Button("Tester", function() print("OK") end)

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Interface = {}
Interface.__index = Interface

local COLORS = {
    Background = Color3.fromRGB(10, 8, 11),
    Panel = Color3.fromRGB(20, 13, 17),
    Panel2 = Color3.fromRGB(29, 17, 23),
    Row = Color3.fromRGB(35, 22, 28),
    Accent = Color3.fromRGB(255, 35, 72),
    AccentDark = Color3.fromRGB(160, 17, 48),
    Text = Color3.fromRGB(245, 236, 240),
    Muted = Color3.fromRGB(170, 145, 155),
    Green = Color3.fromRGB(55, 175, 115),
    Border = Color3.fromRGB(75, 35, 48),
}

local function create(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    create("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, parent)
end

local function stroke(parent, color, transparency)
    create("UIStroke", {
        Color = color or COLORS.Border,
        Transparency = transparency or 0,
        Thickness = 1,
    }, parent)
end

local function addConnection(self, connection)
    table.insert(self._connections, connection)
    return connection
end

local function safeCallback(callback, ...)
    if type(callback) ~= "function" then
        return
    end
    local ok, err = pcall(callback, ...)
    if not ok then
        warn("[CART3R] Erreur de callback : " .. tostring(err))
    end
end

local function makeText(parent, text, size, color, bold)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Text = tostring(text or ""),
        TextColor3 = color or COLORS.Text,
        Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextSize = size or 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
end

function Interface.new(options)
    options = options or {}

    local player = Players.LocalPlayer
    assert(player, "Interface.new doit etre appele depuis un LocalScript.")

    local playerGui = options.Parent or player:WaitForChild("PlayerGui")
    local self = setmetatable({
        _connections = {},
        _pages = {},
        _destroyed = false,
        _minimized = false,
        _visible = true,
        ToggleKey = options.ToggleKey or Enum.KeyCode.RightShift,
    }, Interface)

    local oldGui = playerGui:FindFirstChild("CART3R_Interface")
    if oldGui then
        oldGui:Destroy()
    end

    local screen = create("ScreenGui", {
        Name = "CART3R_Interface",
        ResetOnSpawn = false,
        IgnoreGuiInset = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 50,
    }, playerGui)
    self.ScreenGui = screen

    local main = create("Frame", {
        Name = "Main",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 28, 0.5, 0),
        Size = UDim2.fromOffset(650, 430),
        BackgroundColor3 = COLORS.Background,
        BorderSizePixel = 0,
    }, screen)
    corner(main, 12)
    stroke(main, COLORS.Accent, 0.35)
    self.Main = main

    local header = create("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 48),
        BackgroundColor3 = COLORS.Panel2,
        BorderSizePixel = 0,
    }, main)
    corner(header, 12)
    self.Header = header

    local title = makeText(header, options.Title or "CART3R // COMMAND CENTER", 15, COLORS.Text, true)
    title.Position = UDim2.fromOffset(16, 0)
    title.Size = UDim2.new(1, -120, 1, 0)

    local subtitle = makeText(header, "V2  •  MODULE INTERFACE", 9, COLORS.Muted, false)
    subtitle.TextXAlignment = Enum.TextXAlignment.Right
    subtitle.Position = UDim2.new(1, -190, 0, 0)
    subtitle.Size = UDim2.fromOffset(130, 48)

    local minimizeButton = create("TextButton", {
        Name = "Minimize",
        Position = UDim2.new(1, -72, 0, 9),
        Size = UDim2.fromOffset(26, 28),
        BackgroundColor3 = COLORS.Row,
        Text = "−",
        TextColor3 = COLORS.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 18,
        BorderSizePixel = 0,
        AutoButtonColor = true,
    }, header)
    corner(minimizeButton, 6)

    local closeButton = create("TextButton", {
        Name = "Close",
        Position = UDim2.new(1, -38, 0, 9),
        Size = UDim2.fromOffset(26, 28),
        BackgroundColor3 = COLORS.AccentDark,
        Text = "×",
        TextColor3 = COLORS.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 18,
        BorderSizePixel = 0,
        AutoButtonColor = true,
    }, header)
    corner(closeButton, 6)

    local body = create("Frame", {
        Name = "Body",
        Position = UDim2.fromOffset(10, 58),
        Size = UDim2.new(1, -20, 1, -68),
        BackgroundTransparency = 1,
    }, main)
    self.Body = body

    local sidebar = create("Frame", {
        Name = "Sidebar",
        Size = UDim2.new(0, 142, 1, 0),
        BackgroundColor3 = COLORS.Panel,
        BorderSizePixel = 0,
    }, body)
    corner(sidebar, 9)

    local sidebarPadding = create("UIPadding", {
        PaddingTop = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
    }, sidebar)

    local tabLayout = create("UIListLayout", {
        Padding = UDim.new(0, 7),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, sidebar)

    local pageHost = create("Frame", {
        Name = "PageHost",
        Position = UDim2.fromOffset(152, 0),
        Size = UDim2.new(1, -152, 1, 0),
        BackgroundColor3 = COLORS.Panel,
        BorderSizePixel = 0,
    }, body)
    corner(pageHost, 9)

    local pageTitle = makeText(pageHost, "ACCUEIL", 14, COLORS.Accent, true)
    pageTitle.Position = UDim2.fromOffset(14, 8)
    pageTitle.Size = UDim2.new(1, -28, 0, 26)

    local function switchPage(page)
        for _, item in ipairs(self._pages) do
            item.Frame.Visible = item == page
            item.Tab.BackgroundColor3 = item == page and COLORS.AccentDark or COLORS.Row
            item.Tab.TextColor3 = COLORS.Text
        end
        pageTitle.Text = string.upper(page.Name)
    end

    function self:Page(name)
        local owner = self
        assert(not self._destroyed, "Cette interface a ete detruite.")
        name = tostring(name or ("Page " .. (#self._pages + 1)))

        local tab = create("TextButton", {
            Name = name .. "Tab",
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundColor3 = COLORS.Row,
            Text = name,
            TextColor3 = COLORS.Muted,
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            BorderSizePixel = 0,
            AutoButtonColor = true,
        }, sidebar)
        corner(tab, 6)

        local scroll = create("ScrollingFrame", {
            Name = name .. "Page",
            Position = UDim2.fromOffset(10, 42),
            Size = UDim2.new(1, -20, 1, -52),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 4,
            ScrollBarImageColor3 = COLORS.Accent,
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(),
            Visible = false,
        }, pageHost)
        create("UIListLayout", {
            Padding = UDim.new(0, 10),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, scroll)

        local page = { Name = name, Frame = scroll, Tab = tab, _sections = {} }
        table.insert(self._pages, page)
        addConnection(self, tab.Activated:Connect(function()
            switchPage(page)
        end))

        function page:Section(sectionName)
            local sectionFrame = create("Frame", {
                Name = tostring(sectionName or "Section"),
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = COLORS.Panel2,
                BorderSizePixel = 0,
            }, self.Frame)
            corner(sectionFrame, 8)
            stroke(sectionFrame, COLORS.Border, 0.5)

            local sectionTitle = makeText(sectionFrame, sectionName or "SECTION", 11, COLORS.Accent, true)
            sectionTitle.Position = UDim2.fromOffset(11, 4)
            sectionTitle.Size = UDim2.new(1, -22, 0, 24)

            local rows = create("Frame", {
                Name = "Rows",
                Position = UDim2.fromOffset(9, 32),
                Size = UDim2.new(1, -18, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
            }, sectionFrame)
            local rowLayout = create("UIListLayout", {
                Padding = UDim.new(0, 6),
                SortOrder = Enum.SortOrder.LayoutOrder,
            }, rows)
            create("UIPadding", { PaddingBottom = UDim.new(0, 9) }, rows)

            local section = { Frame = sectionFrame, Rows = rows }

            local function newRow(rowName, height)
                return create("Frame", {
                    Name = rowName or "Control",
                    Size = UDim2.new(1, 0, 0, height or 34),
                    BackgroundColor3 = COLORS.Row,
                    BorderSizePixel = 0,
                }, rows)
            end

            function section:Label(text)
                local row = newRow("Label", 28)
                local label = makeText(row, text, 11, COLORS.Muted, false)
                label.Position = UDim2.fromOffset(9, 0)
                label.Size = UDim2.new(1, -18, 1, 0)
                return label
            end

            function section:Button(text, callback)
                local row = newRow("Button", 36)
                local button = create("TextButton", {
                    Size = UDim2.new(1, 0, 1, 0),
                    BackgroundColor3 = COLORS.Row,
                    Text = tostring(text),
                    TextColor3 = COLORS.Text,
                    Font = Enum.Font.GothamBold,
                    TextSize = 11,
                    BorderSizePixel = 0,
                    AutoButtonColor = true,
                }, row)
                corner(button, 6)
                addConnection(owner, button.Activated:Connect(function()
                    safeCallback(callback)
                end))
                return button
            end

            function section:Toggle(text, defaultValue, callback)
                local row = newRow("Toggle", 36)
                local value = defaultValue == true
                local label = makeText(row, text, 11, COLORS.Text, false)
                label.Position = UDim2.fromOffset(9, 0)
                label.Size = UDim2.new(1, -65, 1, 0)
                local button = create("TextButton", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -8, 0.5, 0),
                    Size = UDim2.fromOffset(42, 22),
                    BackgroundColor3 = value and COLORS.Green or COLORS.AccentDark,
                    Text = value and "ON" or "OFF",
                    TextColor3 = COLORS.Text,
                    Font = Enum.Font.GothamBold,
                    TextSize = 9,
                    BorderSizePixel = 0,
                }, row)
                corner(button, 6)
                local control = {}
                function control:Get() return value end
                function control:Set(newValue)
                    value = newValue == true
                    button.Text = value and "ON" or "OFF"
                    button.BackgroundColor3 = value and COLORS.Green or COLORS.AccentDark
                    safeCallback(callback, value)
                end
                addConnection(owner, button.Activated:Connect(function()
                    control:Set(not value)
                end))
                return control
            end

            function section:Slider(text, minimum, maximum, defaultValue, callback)
                minimum = tonumber(minimum) or 0
                maximum = tonumber(maximum) or 100
                if maximum <= minimum then maximum = minimum + 1 end
                local value = math.clamp(tonumber(defaultValue) or minimum, minimum, maximum)
                local row = newRow("Slider", 52)
                local label = makeText(row, "", 10, COLORS.Text, true)
                label.Position = UDim2.fromOffset(9, 3)
                label.Size = UDim2.new(1, -18, 0, 18)
                local track = create("Frame", {
                    Position = UDim2.new(0, 9, 0, 31),
                    Size = UDim2.new(1, -18, 0, 7),
                    BackgroundColor3 = COLORS.Background,
                    BorderSizePixel = 0,
                    Active = true,
                }, row)
                corner(track, 4)
                local fill = create("Frame", {
                    Size = UDim2.new(0, 0, 1, 0),
                    BackgroundColor3 = COLORS.Accent,
                    BorderSizePixel = 0,
                }, track)
                corner(fill, 4)
                local dragging = false
                local control = {}
                local function refresh(notify)
                    local alpha = (value - minimum) / (maximum - minimum)
                    fill.Size = UDim2.new(alpha, 0, 1, 0)
                    label.Text = tostring(text) .. " : " .. string.format("%.2f", value)
                    if notify then safeCallback(callback, value) end
                end
                local function setFromX(x)
                    local width = track.AbsoluteSize.X
                    if width <= 0 then return end
                    local alpha = math.clamp((x - track.AbsolutePosition.X) / width, 0, 1)
                    value = math.floor((minimum + alpha * (maximum - minimum)) * 100 + 0.5) / 100
                    refresh(true)
                end
                addConnection(owner, track.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = true
                        setFromX(input.Position.X)
                    end
                end))
                addConnection(owner, UserInputService.InputChanged:Connect(function(input)
                    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        setFromX(input.Position.X)
                    end
                end))
                addConnection(owner, UserInputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = false
                    end
                end))
                function control:Get() return value end
                function control:Set(newValue)
                    value = math.clamp(tonumber(newValue) or minimum, minimum, maximum)
                    refresh(true)
                end
                refresh(false)
                return control
            end

            function section:Dropdown(text, choices, defaultValue, callback)
                choices = choices or {}
                local index = table.find(choices, defaultValue) or 1
                if #choices == 0 then choices = { "Aucun choix" }; index = 1 end
                local row = newRow("Dropdown", 36)
                local button = create("TextButton", {
                    Size = UDim2.new(1, 0, 1, 0),
                    BackgroundColor3 = COLORS.Row,
                    TextColor3 = COLORS.Text,
                    Font = Enum.Font.Gotham,
                    TextSize = 11,
                    BorderSizePixel = 0,
                    Text = tostring(text) .. " : " .. tostring(choices[index]) .. "  ▾",
                    TextXAlignment = Enum.TextXAlignment.Left,
                }, row)
                corner(button, 6)
                local control = {}
                function control:Get() return choices[index] end
                function control:Set(value)
                    local found = table.find(choices, value)
                    if found then
                        index = found
                        button.Text = tostring(text) .. " : " .. tostring(choices[index]) .. "  ▾"
                        safeCallback(callback, choices[index])
                    end
                end
                addConnection(owner, button.Activated:Connect(function()
                    index = index % #choices + 1
                    button.Text = tostring(text) .. " : " .. tostring(choices[index]) .. "  ▾"
                    safeCallback(callback, choices[index])
                end))
                return control
            end

            function section:TextBox(text, placeholder, callback)
                local row = newRow("TextBox", 38)
                local label = makeText(row, text, 10, COLORS.Muted, false)
                label.Position = UDim2.fromOffset(8, 0)
                label.Size = UDim2.new(0.38, -8, 1, 0)
                local box = create("TextBox", {
                    Position = UDim2.new(0.38, 0, 0, 5),
                    Size = UDim2.new(0.62, -6, 1, -10),
                    BackgroundColor3 = COLORS.Background,
                    TextColor3 = COLORS.Text,
                    PlaceholderColor3 = COLORS.Muted,
                    PlaceholderText = placeholder or "Saisir une valeur...",
                    Text = "",
                    Font = Enum.Font.Gotham,
                    TextSize = 10,
                    ClearTextOnFocus = false,
                    BorderSizePixel = 0,
                }, row)
                corner(box, 5)
                addConnection(owner, box.FocusLost:Connect(function(enterPressed)
                    if enterPressed then safeCallback(callback, box.Text) end
                end))
                return box
            end

            return section
        end

        return page
    end

    function self:Notify(message, duration)
        if self._destroyed then return end
        local toast = create("TextLabel", {
            AnchorPoint = Vector2.new(1, 1),
            Position = UDim2.new(1, -18, 1, -18),
            Size = UDim2.fromOffset(280, 42),
            BackgroundColor3 = COLORS.Panel2,
            Text = tostring(message),
            TextColor3 = COLORS.Text,
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextWrapped = true,
            BorderSizePixel = 0,
        }, screen)
        corner(toast, 8)
        stroke(toast, COLORS.Accent, 0.25)
        task.delay(duration or 2.5, function()
            if toast.Parent then toast:Destroy() end
        end)
    end

    function self:SetVisible(visible)
        self._visible = visible == true
        main.Visible = self._visible
    end

    function self:Destroy()
        if self._destroyed then return end
        self._destroyed = true
        for _, connection in ipairs(self._connections) do
            if connection and connection.Connected then connection:Disconnect() end
        end
        table.clear(self._connections)
        if screen then screen:Destroy() end
    end

    addConnection(self, minimizeButton.Activated:Connect(function()
        self._minimized = not self._minimized
        body.Visible = not self._minimized
        main.Size = self._minimized and UDim2.fromOffset(650, 48) or UDim2.fromOffset(650, 430)
        minimizeButton.Text = self._minimized and "+" or "−"
    end))

    addConnection(self, closeButton.Activated:Connect(function()
        self:Destroy()
    end))

    -- Deplacement du panneau avec la barre de titre.
    local dragging = false
    local dragStart
    local startPosition
    addConnection(self, header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = main.Position
        end
    end))
    addConnection(self, UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end
    end))
    addConnection(self, UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))

    addConnection(self, UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if not gameProcessed and input.KeyCode == self.ToggleKey then
            self:SetVisible(not self._visible)
        end
    end))

    return self
end

return Interface
