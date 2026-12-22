-- VantaUI v0.6.0

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")

local Vanta = {}

Vanta.Version = "0.6.0"

Vanta.Themes = {
    Dark = {
        Background = Color3.fromRGB(18, 18, 21),
        Sidebar = Color3.fromRGB(23, 23, 27),
        Surface = Color3.fromRGB(32, 32, 37),
        Border = Color3.fromRGB(45, 45, 51),
        Text = Color3.fromRGB(240, 240, 245),
        Muted = Color3.fromRGB(145, 145, 155),
        Accent = Color3.fromRGB(130, 110, 255),
        AccentText = Color3.fromRGB(255, 255, 255)
    }
}

function Vanta:RegisterTheme(name, colors)
    local theme = table.clone(self.Themes.Dark)

    for key, value in pairs(colors) do
        theme[key] = value
    end

    self.Themes[name] = theme
end

Vanta:RegisterTheme("Midnight", {
    Background = Color3.fromRGB(12, 15, 24),
    Sidebar = Color3.fromRGB(18, 22, 34),
    Surface = Color3.fromRGB(25, 30, 45),
    Accent = Color3.fromRGB(65, 145, 255)
})

Vanta:RegisterTheme("Crimson", {
    Accent = Color3.fromRGB(235, 65, 85)
})

Vanta:RegisterTheme("Light", {
    Background = Color3.fromRGB(242, 244, 248),
    Sidebar = Color3.fromRGB(231, 235, 243),
    Surface = Color3.fromRGB(255, 255, 255),
    Border = Color3.fromRGB(211, 218, 230),
    Text = Color3.fromRGB(30, 36, 48),
    Muted = Color3.fromRGB(99, 109, 125),
    Accent = Color3.fromRGB(69, 93, 190)
})

Vanta:RegisterTheme("Obsidian", {
    Background = Color3.fromRGB(12, 12, 14),
    Sidebar = Color3.fromRGB(18, 18, 21),
    Surface = Color3.fromRGB(25, 25, 29),
    Border = Color3.fromRGB(40, 40, 46),
    Accent = Color3.fromRGB(120, 190, 170)
})

function Vanta:GetThemes()
    local names = {}
    for name in pairs(self.Themes) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

local function Create(class, properties, parent)
    local object = Instance.new(class)

    for key, value in pairs(properties) do
        object[key] = value
    end

    if parent and object:IsA("GuiObject") then
        local layout = parent:FindFirstChildOfClass("UIListLayout")

        if layout then
            layout.SortOrder = Enum.SortOrder.LayoutOrder

            local order = (parent:GetAttribute("VantaOrder") or 0) + 1

            parent:SetAttribute("VantaOrder", order)
            object.LayoutOrder = order
        end
    end

    object.Parent = parent
    return object
end

local function Corner(object, radius)
    Create("UICorner", {
        CornerRadius = UDim.new(0, radius or 8)
    }, object)
end

local function Animate(object, properties, duration)
    TweenService:Create(
        object,
        TweenInfo.new(
            duration or 0.2,
            Enum.EasingStyle.Quart,
            Enum.EasingDirection.Out
        ),
        properties
    ):Play()
end

function Vanta:Window(options)
    if type(options) == "string" then
        options = {Title = options}
    end

    options = options or {}

    local library = self
    local themeName = options.Theme or "Dark"
    if not library.Themes[themeName] then
        themeName = "Dark"
    end

    local animationsEnabled = options.Animations ~= false
    local accentOverride = options.Accent
    local palette = table.clone(library.Themes[themeName])

    if accentOverride then
        palette.Accent = accentOverride
    end

    -- Tokens identify theme roles rather than comparing colors.
    -- This keeps stateful components correctly themed after changes.
    local theme = {}
    for key in pairs(library.Themes.Dark) do
        theme[key] = {VantaThemeKey = key}
    end

    local BaseCreate = Create
    local BaseAnimate = Animate
    local bindings = setmetatable({}, {__mode = "k"})
    local colorTweens = setmetatable({}, {__mode = "k"})

    local function Resolve(object, property, value)
        if type(value) == "table" and value.VantaThemeKey then
            bindings[object] = bindings[object] or {}
            bindings[object][property] = value.VantaThemeKey
            return palette[value.VantaThemeKey]
        end

        if bindings[object] then
            bindings[object][property] = nil
        end
        return value
    end

    local CancelColorTween

    local function SetProperty(object, property, value)
        if colorTweens[object] and CancelColorTween then
            CancelColorTween(object)
            for other, key in pairs(bindings[object] or {}) do
                if other ~= property then object[other] = palette[key] end
            end
        end
        object[property] = Resolve(object, property, value)
    end

    local function Create(class, properties, parent)
        local resolved = {}

        for key, value in pairs(properties) do
            if type(value) == "table" and value.VantaThemeKey then
                resolved[key] = palette[value.VantaThemeKey]
            else
                resolved[key] = value
            end
        end

        local object = BaseCreate(class, resolved, parent)

        for key, value in pairs(properties) do
            if type(value) == "table" and value.VantaThemeKey then
                Resolve(object, key, value)
            end
        end

        return object
    end

    CancelColorTween = function(object)
        local oldTween = colorTweens[object]
        if oldTween then
            colorTweens[object] = nil
            oldTween:Cancel()
        end
    end

    local function Animate(object, properties, duration)
        local resolved = {}
        local hasThemeColor = false

        for property, value in pairs(properties) do
            if type(value) == "table" and value.VantaThemeKey then
                hasThemeColor = true
            end
            resolved[property] = Resolve(object, property, value)
        end

        if not animationsEnabled then
            CancelColorTween(object)
            for property, value in pairs(resolved) do
                object[property] = value
            end
            return
        end

        if not hasThemeColor then
            BaseAnimate(object, resolved, duration)
            return
        end

        CancelColorTween(object)

        local tween = TweenService:Create(
            object,
            TweenInfo.new(
                duration or 0.2,
                Enum.EasingStyle.Quart,
                Enum.EasingDirection.Out
            ),
            resolved
        )

        colorTweens[object] = tween

        tween.Completed:Once(function()
            if colorTweens[object] == tween then
                colorTweens[object] = nil
            end
        end)

        tween:Play()
    end

    local function RefreshTheme(animated)
        local previous = palette
        palette = table.clone(library.Themes[themeName])
        if accentOverride then
            palette.Accent = accentOverride
        end

        local changed = {}
        for key, color in pairs(palette) do
            if previous[key] ~= color then
                changed[key] = true
            end
        end

        -- Accent drags no longer repaint the entire UI.
        if not next(changed) then return end

        for object, properties in pairs(bindings) do
            if object.Parent then
                local goals = {}
                for property, key in pairs(properties) do
                    if changed[key] then
                        goals[property] = theme[key]
                    end
                end

                if next(goals) then
                    -- If a theme tween is active, finish all its targets
                    -- instead of leaving unrelated colors halfway between.
                    if colorTweens[object] then
                        for property, key in pairs(properties) do
                            goals[property] = theme[key]
                        end
                    end

                    CancelColorTween(object)

                    if animated then
                        Animate(object, goals, 0.22)
                    else
                        for property, token in pairs(goals) do
                            object[property] = palette[token.VantaThemeKey]
                        end
                    end
                end
            else
                CancelColorTween(object)
                bindings[object] = nil
            end
        end
    end


    local gui = Create("ScreenGui", {
        Name = "VantaUI",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    }, Players.LocalPlayer:WaitForChild("PlayerGui"))

    local maxWindowSize = options.MaxSize
        or Vector2.new(960, 680)
    local minWindowSize = options.MinSize
        or Vector2.new(340, 220)

    local initialLimit = options.Size and maxWindowSize
        or Vector2.new(
            math.min(maxWindowSize.X, 640),
            math.min(maxWindowSize.Y, 420)
        )

    local main = Create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = options.Size or UDim2.new(0.92, 0, 0.75, 0),
        BackgroundColor3 = theme.Background,
        BorderSizePixel = 0,
        ClipsDescendants = true
    }, gui)

    Corner(main, 12)

    local sizeConstraint = Create("UISizeConstraint", {
        MaxSize = initialLimit
    }, main)

    Create("UIStroke", {
        Color = theme.Border,
        Thickness = 1
    }, main)



    local function Label(parent, text, size, position)
        return Create("TextLabel", {
            Text = text,
            TextSize = 14,
            Font = Enum.Font.GothamMedium,
            TextColor3 = theme.Text,
            BackgroundTransparency = 1,
            TextXAlignment = Enum.TextXAlignment.Left,
            Size = size,
            Position = position
        }, parent)
    end

    local function Button(parent, text, size, position)
        local button = Create("TextButton", {
            Text = text,
            TextSize = 14,
            Font = Enum.Font.GothamMedium,
            TextColor3 = theme.Text,
            BackgroundColor3 = theme.Surface,
            AutoButtonColor = false,
            BorderSizePixel = 0,
            Size = size,
            Position = position
        }, parent)

        Corner(button, 7)
        return button
    end

    local title = Label(
        main,
        options.Title or "VantaUI",
        UDim2.new(1, -110, 0, 52),
        UDim2.fromOffset(18, 0)
    )

    title.TextSize = 17

    local drag = Create("UIDragDetector", {
    ResponseStyle =
        Enum.UIDragDetectorResponseStyle.CustomOffset
}, title)

local dragOrigin
local originalPosition

drag.DragStart:Connect(function(position)
    dragOrigin = position
    originalPosition = main.Position
end)

drag.DragContinue:Connect(function(position)
    if not dragOrigin then return end

    local delta = position - dragOrigin

    main.Position = originalPosition
        + UDim2.fromOffset(delta.X, delta.Y)
end)

    local close = Button(
        main,
        "×",
        UDim2.fromOffset(32, 30),
        UDim2.new(1, -42, 0, 11)
    )



    local sidebar = Create("Frame", {
        Position = UDim2.fromOffset(10, 52),
        Size = UDim2.new(0, 130, 1, -62),
        BackgroundColor3 = theme.Sidebar,
        BorderSizePixel = 0
    }, main)

    Corner(sidebar, 8)

    Create("UIListLayout", {
        Padding = UDim.new(0, 6)
    }, sidebar)

    Create("UIPadding", {
        PaddingTop = UDim.new(0, 8),
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8)
    }, sidebar)

    local content = Create("Frame", {
        Position = UDim2.fromOffset(150, 52),
        Size = UDim2.new(1, options.Resizable and -168 or -160,
            1, options.Resizable and -70 or -62),
        BackgroundTransparency = 1
    }, main)

    local scale = Create("UIScale", {
        Scale = animationsEnabled and 0.92 or 1
    }, main)

    Animate(scale, {Scale = 1}, 0.3)

    local window = {}
    local tabs = {}
    local registry = {}
    local recordByRow = setmetatable({}, {__mode = "k"})
    local records = {}
    local mutedCallbacks = false
    local initialTheme = themeName
    local initialAccent = accentOverride
    local activeTabName
    local destroyed = false

    local function Invoke(config, ...)
        if mutedCallbacks or type(config.Callback) ~= "function" then
            return
        end

        local ok, err = pcall(config.Callback, ...)
        if not ok then
            warn("[VantaUI] Component callback failed: " .. tostring(err))
        end
    end


    function window:GetGui()
        return gui
    end

    function window:GetFrame()
        return main
    end

    function window:IsDestroyed()
        return destroyed
    end

    function window:GetAnimations()
        return animationsEnabled
    end

    function window:SetAnimations(enabled)
        animationsEnabled = enabled == true
    end

    function window:GetTheme()
        return themeName
    end

    function window:SetTheme(name, animated)
        if destroyed or not library.Themes[name] then
            return false
        end

        themeName = name
        RefreshTheme(animated ~= false)
        return true
    end

    function window:GetAccent()
        return palette.Accent
    end

    function window:SetAccent(color, animated)
        if destroyed then return false end
        assert(color == nil or typeof(color) == "Color3",
            "Accent must be a Color3 or nil")
        accentOverride = color
        RefreshTheme(animated == true)
    end

    -- WINDOW MINIMIZATION, TOP DOCK, AND RESIZING

    local minimized = false
    local expandedSize = main.Size
    local expandedPosition = main.Position
    local fullyExpanded = true
    local transitionId = 0
    local geometryTween

    local useDock = options.DockOnMinimize == true
        or options.MinimizeMode == "Dock"

    local dockWidth = math.clamp(
        tonumber(options.DockWidth) or 244, 180, 380
    )
    local dockHeight = 36
    local dockOffset = math.max(
        4, tonumber(options.DockOffset) or 8
    )

    local minimize = Button(
        main, "−",
        UDim2.fromOffset(32, 30),
        UDim2.new(1, -80, 0, 11)
    )

    local dock = Create("CanvasGroup", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, dockOffset),
        Size = UDim2.fromOffset(dockWidth, dockHeight),
        BackgroundColor3 = theme.Sidebar,
        BorderSizePixel = 0,
        GroupTransparency = 1,
        Visible = false,
        ZIndex = 20
    }, gui)

    Corner(dock, dockHeight / 2)
    Create("UIStroke", {
        Color = theme.Border,
        Thickness = 1
    }, dock)

    local dockScale = Create("UIScale", {
        Scale = 1
    }, dock)

    local dockButton = Button(
        dock, "",
        UDim2.fromScale(1, 1),
        UDim2.new()
    )
    dockButton.BackgroundTransparency = 1

    local dockMark = Create("Frame", {
        Position = UDim2.fromOffset(8, 8),
        Size = UDim2.fromOffset(20, 20),
        BackgroundColor3 = theme.Accent,
        BorderSizePixel = 0
    }, dockButton)

    Corner(dockMark, 7)

    local dockSymbol = Label(
        dockMark,
        tostring(options.DockIcon or "V"),
        UDim2.fromScale(1, 1),
        UDim2.new()
    )

    dockSymbol.Font = Enum.Font.GothamBold
    dockSymbol.TextSize = 12
    dockSymbol.TextXAlignment = Enum.TextXAlignment.Center
    SetProperty(dockSymbol, "TextColor3", Color3.new(1, 1, 1))

    local dockTitle = Label(
        dockButton,
        tostring(options.DockTitle or options.Title or "VantaUI"),
        UDim2.new(1, -112, 1, 0),
        UDim2.fromOffset(36, 0)
    )

    dockTitle.TextSize = 12
    dockTitle.Font = Enum.Font.GothamBold
    dockTitle.TextTruncate = Enum.TextTruncate.AtEnd

    local dockStatus = Label(
        dockButton,
        tostring(options.DockStatus or "OPEN"),
        UDim2.fromOffset(66, dockHeight),
        UDim2.new(1, -74, 0, 0)
    )

    dockStatus.TextSize = 10
    dockStatus.TextTruncate = Enum.TextTruncate.AtEnd
    dockStatus.TextXAlignment = Enum.TextXAlignment.Right
    SetProperty(dockStatus, "TextColor3", theme.Muted)

    function window:GetDock()
        return dock
    end

    function window:GetTitle()
        return title.Text
    end

    function window:SetTitle(text)
        if destroyed then return end
        title.Text = tostring(text or "VantaUI")
        if options.DockTitle == nil then
            dockTitle.Text = title.Text
        end
    end

    function window:SetDockStatus(text)
        dockStatus.Text = tostring(text or "")
    end

    function window:SetDockTitle(text)
        dockTitle.Text = tostring(text or "VantaUI")
    end

    function window:GetMinimized()
        return minimized
    end

    local resizeGrip

    local function SetChrome(visible)
        title.Visible = visible
        minimize.Visible = visible
        close.Visible = visible
        sidebar.Visible = visible
        content.Visible = visible
        if resizeGrip then
            resizeGrip.Visible = visible
        end
    end

    local function TweenGeometry(goal, duration)
        if geometryTween then
            geometryTween:Cancel()
        end

        if not animationsEnabled then
            for property, value in pairs(goal) do
                main[property] = value
            end
            geometryTween = nil
            return
        end

        geometryTween = TweenService:Create(
            main,
            TweenInfo.new(
                duration, Enum.EasingStyle.Quart,
                Enum.EasingDirection.Out
            ),
            goal
        )
        geometryTween:Play()
    end

    local function DelayTransition(duration, callback)
        if animationsEnabled then
            task.delay(duration, callback)
        else
            callback()
        end
    end

    local function AtDockPosition()
        return UDim2.new(
            0.5, 0, 0, dockOffset + dockHeight / 2
        )
    end

    local function ShowDock(id)
        if id ~= transitionId or not minimized or not gui.Parent then
            return
        end

        main.Visible = false
        dock.Position = UDim2.new(0.5, 0, 0, dockOffset - 8)
        dockScale.Scale = 0.92
        dock.GroupTransparency = 1
        dock.Visible = true
        dockButton.Selectable = true

        Animate(dock, {
            Position = UDim2.new(0.5, 0, 0, dockOffset),
            GroupTransparency = 0
        }, 0.22)
        Animate(dockScale, {Scale = 1}, 0.25)
    end

    function window:SetMinimized(state)
        state = state == true
        if state == minimized or not gui.Parent then
            return
        end

        transitionId += 1
        local id = transitionId

        if state and fullyExpanded then
            expandedSize = main.Size
            expandedPosition = main.Position
            fullyExpanded = false
        end

        minimized = state
        minimize.Text = state and "+" or "−"

        if useDock then
            if state then
                -- Morph the existing panel into a compact top-center capsule.
                dock.Visible = false
                dockButton.Selectable = false
                main.Visible = true
                SetChrome(false)

                TweenGeometry({
                    Size = UDim2.fromOffset(dockWidth, dockHeight),
                    Position = AtDockPosition()
                }, 0.3)

                DelayTransition(0.3, function()
                    ShowDock(id)
                end)
            else
                dockButton.Selectable = false

                if dock.Visible then
                    Animate(dock, {GroupTransparency = 1}, 0.12)
                    Animate(dockScale, {Scale = 0.94}, 0.12)

                    DelayTransition(0.12, function()
                        if id == transitionId and not minimized and gui.Parent then
                            dock.Visible = false
                        end
                    end)
                end

                -- Resume from its current position if interrupted mid-animation.
                main.Visible = true
                SetChrome(false)

                TweenGeometry({
                    Size = expandedSize,
                    Position = expandedPosition
                }, 0.3)

                DelayTransition(0.3, function()
                    if id ~= transitionId or minimized or not gui.Parent then
                        return
                    end
                    SetChrome(true)
                    fullyExpanded = true
                end)
            end
        else
            -- Traditional collapsed title bar, available by default.
            if state then
                sidebar.Visible = false
                content.Visible = false
                if resizeGrip then resizeGrip.Visible = false end

                TweenGeometry({
                    Size = UDim2.new(
                        expandedSize.X.Scale, expandedSize.X.Offset,
                        0, 52
                    )
                }, 0.25)
            else
                -- Preserve a title-bar drag made while collapsed.
                expandedPosition = main.Position

                TweenGeometry({
                    Size = expandedSize,
                    Position = expandedPosition
                }, 0.25)

                DelayTransition(0.25, function()
                    if id ~= transitionId or minimized or not gui.Parent then
                        return
                    end
                    SetChrome(true)
                    fullyExpanded = true
                end)
            end
        end
    end

    minimize.Activated:Connect(function()
        window:SetMinimized(not minimized)
    end)

    dockButton.Activated:Connect(function()
        window:SetMinimized(false)
    end)

    if options.Resizable == true then
        resizeGrip = Button(
            main, "◢",
            UDim2.fromOffset(18, 18),
            UDim2.new(1, -20, 1, -20)
        )
        resizeGrip.BackgroundTransparency = 1
        resizeGrip.TextSize = 12
        resizeGrip.Selectable = false
        resizeGrip.ZIndex = 5
        SetProperty(resizeGrip, "TextColor3", theme.Muted)

        local resizeDetector = Create("UIDragDetector", {
            ResponseStyle =
                Enum.UIDragDetectorResponseStyle.CustomOffset
        }, resizeGrip)

        local startPointer
        local startSize
        local startPosition

        resizeDetector.DragStart:Connect(function(position)
            if minimized or not fullyExpanded then
                startPointer = nil
                return
            end

            startPointer = position
            startSize = main.AbsoluteSize
            startPosition = main.Position

            -- Keep the initial dimensions, then permit the larger configured range.
            main.Size = UDim2.fromOffset(
                startSize.X, startSize.Y
            )
            sizeConstraint.MaxSize = maxWindowSize
        end)

        resizeDetector.DragContinue:Connect(function(position)
            if not startPointer or minimized then return end

            local delta = position - startPointer
            local canvas = gui.AbsoluteSize
            local maxWidth = math.max(1, math.min(
                maxWindowSize.X,
                canvas.X > 0 and canvas.X - 16 or maxWindowSize.X
            ))
            local maxHeight = math.max(1, math.min(
                maxWindowSize.Y,
                canvas.Y > 0 and canvas.Y - 16 or maxWindowSize.Y
            ))

            local width = math.clamp(
                startSize.X + delta.X,
                math.min(minWindowSize.X, maxWidth), maxWidth
            )
            local height = math.clamp(
                startSize.Y + delta.Y,
                math.min(minWindowSize.Y, maxHeight), maxHeight
            )

            main.Size = UDim2.fromOffset(width, height)
            main.Position = startPosition + UDim2.fromOffset(
                (width - startSize.X) / 2,
                (height - startSize.Y) / 2
            )
            expandedSize = main.Size
            expandedPosition = main.Position
        end)

        resizeDetector.DragEnd:Connect(function()
            startPointer = nil
        end)
    end

    function window:Destroy()
        if destroyed then return end
        destroyed = true
        transitionId += 1

        if geometryTween then
            geometryTween:Cancel()
        end

        for object in pairs(colorTweens) do
            CancelColorTween(object)
        end

        table.clear(bindings)
        table.clear(registry)
        table.clear(records)
        table.clear(recordByRow)
        table.clear(tabs)
        gui:Destroy()
    end

    function window:IsVisible()
        return not destroyed and gui.Enabled
    end

    function window:SetVisible(visible)
        if not destroyed then
            gui.Enabled = visible == true
        end
    end

    close.Activated:Connect(function()
        window:Destroy()
    end)


local holder = Create("Frame", {
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -16, 1, -16),
    Size = UDim2.new(0.9, 0, 1, -32),
    BackgroundTransparency = 1,
    ZIndex = 10
}, gui)

Create("UISizeConstraint", {
    MaxSize = Vector2.new(320, 10000)
}, holder)

Create("UIListLayout", {
    Padding = UDim.new(0, 8),
    VerticalAlignment = Enum.VerticalAlignment.Bottom
}, holder)

local notifications = {}
local maxNotifications = math.clamp(
    math.floor(tonumber(options.MaxNotifications) or 4), 1, 8
)

function window:Notify(config)
    if destroyed then return nil end
    if type(config) == "string" then
        config = {Text = config}
    end
    config = config or {}

    while #notifications >= maxNotifications do
        notifications[1]:Dismiss(true)
    end

    local colors = {
        Success = Color3.fromRGB(65, 210, 135),
        Warning = Color3.fromRGB(245, 180, 70),
        Error = Color3.fromRGB(245, 75, 85),
        Info = theme.Accent
    }

    local color = colors[config.Type or "Info"] or theme.Accent
    local duration = math.max(0, tonumber(config.Duration) or 4)

    local card = Create("CanvasGroup", {
        Size = UDim2.new(1, 0, 0, 86),
        BackgroundColor3 = theme.Surface,
        BorderSizePixel = 0,
        GroupTransparency = 1
    }, holder)

    Corner(card, 10)
    Create("UIStroke", {Color = theme.Border, Thickness = 1}, card)

    local heading = Label(
        card, tostring(config.Title or "VantaUI"),
        UDim2.new(1, -48, 0, 28),
        UDim2.fromOffset(14, 4)
    )
    heading.TextTruncate = Enum.TextTruncate.AtEnd
    SetProperty(heading, "TextColor3", color)
    heading.Font = Enum.Font.GothamBold

    local message = Label(
        card, tostring(config.Text or ""),
        UDim2.new(1, -28, 0, 40),
        UDim2.fromOffset(14, 30)
    )
    message.TextWrapped = true
    message.TextTruncate = Enum.TextTruncate.AtEnd
    SetProperty(message, "TextColor3", theme.Muted)

    local dismiss = Button(
        card, "×",
        UDim2.fromOffset(28, 28),
        UDim2.new(1, -34, 0, 4)
    )

    local notice = {}
    local closing = false
    local timerTween
    local timeoutTask

    function notice:Dismiss(immediate)
        if closing then return end
        closing = true
        local index = table.find(notifications, self)
        if index then table.remove(notifications, index) end

        if timerTween then timerTween:Cancel() end
        if timeoutTask then
            pcall(task.cancel, timeoutTask)
            timeoutTask = nil
        end

        if not card.Parent then return end

        if immediate then
            card:Destroy()
            return
        end

        Animate(card, {GroupTransparency = 1}, 0.18)
        task.delay(0.18, function()
            if card.Parent then card:Destroy() end
        end)
    end

    function notice:SetText(text)
        if card.Parent then message.Text = tostring(text) end
    end

    table.insert(notifications, notice)

    card.Destroying:Connect(function()
        local index = table.find(notifications, notice)
        if index then table.remove(notifications, index) end
        if timerTween then timerTween:Cancel() end
        if timeoutTask then
            pcall(task.cancel, timeoutTask)
            timeoutTask = nil
        end
    end)

    dismiss.Activated:Connect(function()
        notice:Dismiss()
    end)

    Animate(card, {GroupTransparency = 0})

    if duration > 0 then
        local bar = Create("Frame", {
            Position = UDim2.new(0, 12, 1, -8),
            Size = UDim2.new(1, -24, 0, 3),
            BackgroundColor3 = theme.Border,
            BorderSizePixel = 0
        }, card)
        Corner(bar, 2)

        local remaining = Create("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = color,
            BorderSizePixel = 0
        }, bar)
        Corner(remaining, 2)

        timerTween = TweenService:Create(
            remaining, TweenInfo.new(duration, Enum.EasingStyle.Linear),
            {Size = UDim2.fromScale(0, 1)}
        )
        timerTween:Play()

        timeoutTask = task.delay(duration, function()
            timeoutTask = nil
            notice:Dismiss()
        end)
    end

    return notice
end

function window:ClearNotifications(immediate)
    local copy = table.clone(notifications)
    for _, notice in ipairs(copy) do
        notice:Dismiss(immediate)
    end
end

    -- SEARCH, TOOLTIPS, AND COMPONENT REGISTRY

    local search
    local hiddenBySearch = setmetatable({}, {__mode = "k"})
    local filterQueued = false

    local function BuildSearchText(name, config)
        local parts = {
            tostring(name or ""),
            tostring(config.Description or ""),
            tostring(config.Tooltip or ""),
            tostring(config.Keywords or "")
        }

        if type(config.Options) == "table" then
            for _, option in ipairs(config.Options) do
                table.insert(parts, tostring(option))
            end
        end

        return string.lower(table.concat(parts, " "))
    end

    local function FilterComponents()
        if destroyed then return end

        local query = search and string.lower(search.Text) or ""

        for _, item in ipairs(tabs) do
            for _, child in ipairs(item.Page:GetChildren()) do
                if not child:IsA("GuiObject") then continue end

                local record = recordByRow[child]
                if record then
                    local matches = query == ""
                        or string.find(record.Search, query, 1, true) ~= nil

                    local visible = record.Visible and matches
                    if child.Visible ~= visible then
                        child.Visible = visible
                    end
                else
                    -- Plain labels created by older code remain searchable.
                    local text = ""
                    if query ~= "" then
                        if child:IsA("TextLabel") or child:IsA("TextButton") then
                            text = child.Text
                        end

                        for _, part in ipairs(child:GetDescendants()) do
                            if part:IsA("TextLabel") or part:IsA("TextButton") then
                                text ..= " " .. part.Text
                            end
                        end
                    end

                    local matches = query == ""
                        or string.find(string.lower(text), query, 1, true) ~= nil

                    if matches then
                        if hiddenBySearch[child] then
                            child.Visible = true
                            hiddenBySearch[child] = nil
                        end
                    elseif child.Visible then
                        hiddenBySearch[child] = true
                        child.Visible = false
                    end
                end
            end
        end
    end

    local function QueueFilter()
        if filterQueued or destroyed then return end
        filterQueued = true
        task.defer(function()
            filterQueued = false
            FilterComponents()
        end)
    end

    if options.Search == true then
        search = Create("TextBox", {
            Text = "",
            PlaceholderText = "Search components...",
            PlaceholderColor3 = theme.Muted,
            TextColor3 = theme.Text,
            BackgroundColor3 = theme.Surface,
            Font = Enum.Font.Gotham,
            TextSize = 13,
            ClearTextOnFocus = false,
            BorderSizePixel = 0,
            Size = UDim2.new(1, -6, 0, 34)
        }, content)

        Corner(search, 8)
        Create("UIPadding", {
            PaddingLeft = UDim.new(0, 10),
            PaddingRight = UDim.new(0, 10)
        }, search)

        search:GetPropertyChangedSignal("Text"):Connect(QueueFilter)
    end

    function window:SetSearch(query)
        if not search or destroyed then return false end
        search.Text = tostring(query or "")
        QueueFilter()
        return true
    end

    function window:GetSearch()
        return search and search.Text or ""
    end

    local tooltip
    local tooltipLabel
    local tooltipEpoch = 0
    local tooltipOwner

    local function HideTooltip()
        tooltipEpoch += 1
        tooltipOwner = nil
        if tooltip and tooltip.Parent then tooltip.Visible = false end
    end

    local function EnsureTooltip()
        if tooltip then return end

        tooltip = Create("Frame", {
            Size = UDim2.fromOffset(260, 50),
            BackgroundColor3 = theme.Sidebar,
            BorderSizePixel = 0,
            Active = false,
            Visible = false,
            ZIndex = 35
        }, gui)

        Corner(tooltip, 8)
        Create("UIStroke", {
            Thickness = 1,
            Color = theme.Border
        }, tooltip)

        tooltipLabel = Label(tooltip, "",
            UDim2.new(1, -20, 1, -14),
            UDim2.fromOffset(10, 7))
        tooltipLabel.TextSize = 12
        tooltipLabel.TextWrapped = true
        tooltipLabel.TextYAlignment = Enum.TextYAlignment.Center
    end

    local function ShowTooltip(record)
        HideTooltip()

        if not record.Tooltip or record.Tooltip == "" or destroyed then
            return
        end

        local id = tooltipEpoch
        tooltipOwner = record

        task.delay(tonumber(options.TooltipDelay) or 0.35, function()
            local row = record.Row
            if id ~= tooltipEpoch or destroyed or not content.Visible
                or not row.Parent or not row.Visible
                or not row.Parent.Visible or not gui.Enabled then
                return
            end

            EnsureTooltip()
            local canvas = gui.AbsoluteSize
            local width = math.max(1, math.min(260, canvas.X - 16))
            local height = math.max(40, math.min(112,
                30 + math.ceil(#record.Tooltip / 35) * 14))
            local rowPoint = row.AbsolutePosition - gui.AbsolutePosition

            local x = math.clamp(
                rowPoint.X + row.AbsoluteSize.X / 2 - width / 2,
                8, math.max(8, canvas.X - width - 8)
            )
            local y = rowPoint.Y + row.AbsoluteSize.Y + 5

            if y + height > canvas.Y - 8 then
                y = math.max(8, rowPoint.Y - height - 5)
            end

            tooltipLabel.Text = record.Tooltip
            tooltip.Size = UDim2.fromOffset(width, height)
            tooltip.Position = UDim2.fromOffset(x, y)
            tooltip.Visible = true
        end)
    end

    content:GetPropertyChangedSignal("Visible"):Connect(function()
        if not content.Visible then HideTooltip() end
    end)

    gui:GetPropertyChangedSignal("Enabled"):Connect(function()
        if not gui.Enabled then HideTooltip() end
    end)

    local function ConnectTooltip(record)
        if record.TooltipConnected then return end
        record.TooltipConnected = true
        local row = record.Row

        row.MouseEnter:Connect(function()
            ShowTooltip(record)
        end)

        row.MouseLeave:Connect(function()
            if tooltipOwner == record then HideTooltip() end
        end)

        row:GetPropertyChangedSignal("Visible"):Connect(function()
            if not row.Visible and tooltipOwner == record then
                HideTooltip()
            end
        end)
    end

    local function EncodeValue(value)
        local kind = typeof(value)
        if kind == "Color3" then
            return "#" .. value:ToHex():upper()
        elseif kind == "string" or kind == "boolean" then
            return value
        elseif kind == "number" then
            if value == value and value > -math.huge and value < math.huge then
                return value
            end
        elseif kind == "table" then
            local result = {}

            for key, item in pairs(value) do
                local t = typeof(item)
                if type(key) ~= "number" or key < 1 or key > #value
                    or key % 1 ~= 0
                    or (t ~= "string" and t ~= "boolean" and t ~= "number") then
                    return nil
                end

                local encoded = EncodeValue(item)
                if encoded == nil then return nil end
                result[key] = encoded
            end

            return result
        end
        return nil
    end

    local function SetComponentEnabled(record, enabled)
        local row = record.Row
        enabled = enabled == true

        if not row.Parent then return false end
        if record.Enabled == enabled then return true end

        record.Enabled = enabled

        if not enabled then
            local nodes = row:GetDescendants()
            table.insert(nodes, row)

            for _, object in ipairs(nodes) do
                if object:IsA("GuiButton") then
                    record.DisabledProperties[object] = {
                        Interactable = object.Interactable,
                        Selectable = object.Selectable
                    }
                    object.Interactable = false
                    object.Selectable = false
                elseif object:IsA("TextBox") then
                    record.DisabledProperties[object] = {
                        TextEditable = object.TextEditable,
                        Interactable = object.Interactable,
                        Selectable = object.Selectable
                    }
                    object.TextEditable = false
                    object.Interactable = false
                    object.Selectable = false
                elseif object:IsA("UIDragDetector") then
                    record.DisabledProperties[object] = {
                        Enabled = object.Enabled
                    }
                    object.Enabled = false
                end
            end
        else
            for object, properties in pairs(record.DisabledProperties) do
                if object.Parent then
                    for property, value in pairs(properties) do
                        object[property] = value
                    end
                end
            end
            table.clear(record.DisabledProperties)
        end

        if record.DisabledOverlay then
            record.DisabledOverlay.Visible = not enabled
        end

        if not enabled and tooltipOwner == record then HideTooltip() end
        return true
    end

    local function RegisterComponent(tabName, name, kind, row, handle, config)
        config = config or {}
        handle = handle or {}
        local baseId = tostring(config.Id or (tabName .. "/" .. tostring(name)))
        local id = baseId
        local index = 2

        while registry[id] do
            id = baseId .. "#" .. index
            index += 1
        end

        if config.Id and id ~= baseId then
            warn("[VantaUI] Duplicate component id: " .. baseId)
        end

        local record = {
            Id = id,
            Name = tostring(name),
            Kind = kind,
            Tab = tabName,
            Row = row,
            Handle = handle,
            Visible = config.Visible ~= false,
            Enabled = true,
            Save = config.Save ~= false
                and type(handle.Get) == "function"
                and type(handle.Set) == "function",
            Search = BuildSearchText(name, config),
            Config = config,
            Tooltip = config.Tooltip and tostring(config.Tooltip) or nil,
            DisabledProperties = setmetatable({}, {__mode = "k"})
        }

        handle.Id = id
        handle.Instance = row

        if record.Save then
            local ok, value = pcall(handle.Get, handle)
            if ok then record.Default = EncodeValue(value) end
        end

        registry[id] = record
        recordByRow[row] = record
        table.insert(records, record)

        if kind ~= "Paragraph" and kind ~= "Progress" and kind ~= "Divider" then
            local overlay = Create("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = theme.Background,
                BackgroundTransparency = 0.5,
                BorderSizePixel = 0,
                ZIndex = 50,
                Visible = false,
                Active = false
            }, row)
            Corner(overlay, 8)
            record.DisabledOverlay = overlay
        end

        function handle:SetVisible(visible)
            if not row.Parent then return false end
            record.Visible = visible == true
            FilterComponents()
            return true
        end

        function handle:IsVisible()
            return record.Visible
        end

        function handle:SetEnabled(enabled)
            return SetComponentEnabled(record, enabled)
        end

        function handle:IsEnabled()
            return record.Enabled
        end

        function handle:SetTooltip(text)
            if text == nil then
                record.Tooltip = nil
            else
                record.Tooltip = tostring(text)
            end
            config.Tooltip = record.Tooltip
            record.Search = BuildSearchText(name, config)
            if record.Tooltip then ConnectTooltip(record) end
            QueueFilter()
        end

        function handle:Destroy()
            if row.Parent then row:Destroy() end
        end

        function handle:Reset()
            if record.Default ~= nil and type(self.Set) == "function" then
                return self:Set(record.Default)
            end
            return false
        end

        row.Destroying:Connect(function()
            if tooltipOwner == record then HideTooltip() end
            if registry[id] == record then registry[id] = nil end
            recordByRow[row] = nil
            local position = table.find(records, record)
            if position then table.remove(records, position) end
        end)

        if record.Tooltip then ConnectTooltip(record) end
        if config.Disabled == true then SetComponentEnabled(record, false) end
        if not record.Visible then row.Visible = false end
        if search and search.Text ~= "" then QueueFilter() end

        return handle
    end

    function window:GetComponent(id)
        local record = registry[tostring(id)]
        return record and record.Handle or nil
    end

    function window:GetComponents()
        local result = {}

        for _, record in ipairs(records) do
            table.insert(result, {
                Id = record.Id,
                Name = record.Name,
                Kind = record.Kind,
                Tab = record.Tab,
                Enabled = record.Enabled,
                Visible = record.Visible
            })
        end

        return result
    end

    -- CONFIGURATION: JSON-only, without file or network access.

    function window:GetConfig()
        local values = {}

        for _, record in ipairs(records) do
            if record.Save and record.Row.Parent then
                local ok, value = pcall(record.Handle.Get, record.Handle)
                if ok then
                    local encoded = EncodeValue(value)
                    if encoded ~= nil then values[record.Id] = encoded end
                end
            end
        end

        return {
            Schema = 1,
            Theme = themeName,
            Accent = accentOverride and ("#" .. accentOverride:ToHex()) or false,
            Values = values
        }
    end

    function window:ExportConfig()
        local ok, result = pcall(function()
            return HttpService:JSONEncode(self:GetConfig())
        end)

        if ok then return result end
        return nil, tostring(result)
    end

    local function ValidConfigValue(kind, value)
        if kind == "Toggle" then
            return type(value) == "boolean"
        elseif kind == "Slider" or kind == "Progress" then
            return type(value) == "number"
                and value == value and math.abs(value) < math.huge
        elseif kind == "Input" then
            return type(value) == "string"
        elseif kind == "ColorPicker" then
            return type(value) == "string"
                and value:match("^#%x%x%x%x%x%x$") ~= nil
        elseif kind == "MultiDropdown" then
            if type(value) ~= "table" then return false end
            for key, item in pairs(value) do
                local t = type(item)
                if type(key) ~= "number" or key < 1 or key > #value
                    or key % 1 ~= 0
                    or (t ~= "string" and t ~= "number" and t ~= "boolean") then
                    return false
                end
            end
            return true
        elseif kind == "Dropdown" or kind == "Segmented" then
            local t = type(value)
            return t == "string" or t == "number" or t == "boolean"
        end

        return false
    end

    function window:ImportConfig(data, opts)
        opts = type(opts) == "table" and opts or {}
        if destroyed then return false, "Window destroyed" end

        if type(data) == "string" then
            local ok, decoded = pcall(function()
                return HttpService:JSONDecode(data)
            end)
            if not ok then return false, "Invalid JSON" end
            data = decoded
        end

        if type(data) ~= "table" or data.Schema ~= 1
            or type(data.Values) ~= "table" then
            return false, "Invalid Vanta configuration schema"
        end

        local report = {Applied = 0, Skipped = 0, Errors = {}}

        if data.Theme ~= nil then
            if type(data.Theme) == "string" and library.Themes[data.Theme] then
                themeName = data.Theme
            else
                table.insert(report.Errors, "Unknown theme")
            end
        end

        if data.Accent == false then
            accentOverride = nil
        elseif type(data.Accent) == "string"
            and data.Accent:match("^#%x%x%x%x%x%x$") then
            accentOverride = Color3.fromHex(data.Accent)
        elseif data.Accent ~= nil then
            table.insert(report.Errors, "Invalid accent")
        end

        RefreshTheme(opts.Animated == true)

        local previousMuted = mutedCallbacks
        mutedCallbacks = opts.Silent ~= false or previousMuted

        for id, value in pairs(data.Values) do
            local record = registry[id]
            if record and record.Save and record.Row.Parent
                and ValidConfigValue(record.Kind, value) then

                local ok, result = pcall(record.Handle.Set, record.Handle, value)
                if ok and result ~= false then
                    report.Applied += 1
                else
                    report.Skipped += 1
                    table.insert(report.Errors, tostring(id) .. ": rejected value")
                end
            else
                report.Skipped += 1
            end
        end

        mutedCallbacks = previousMuted
        QueueFilter()
        return true, report
    end

    function window:ResetConfig(opts)
        local values = {}

        for _, record in ipairs(records) do
            if record.Save and record.Default ~= nil then
                values[record.Id] = record.Default
            end
        end

        return self:ImportConfig({
            Schema = 1,
            Theme = initialTheme,
            Accent = initialAccent and ("#" .. initialAccent:ToHex()) or false,
            Values = values
        }, opts)
    end

    function window:GetActiveTab()
        return activeTabName
    end

    function window:SelectTab(name)
        for _, item in ipairs(tabs) do
            if item.Name == tostring(name) then
                item.Select()
                return true
            end
        end
        return false
    end

    -- CONFIRMATION DIALOGS

    local activeDialog

    function window:Confirm(config)
        if destroyed then return nil end
        if type(config) == "string" then
            config = {Text = config}
        end
        config = config or {}

        if activeDialog then activeDialog:Close(false, true) end
        HideTooltip()

        local overlay = Create("TextButton", {
            Text = "",
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            BorderSizePixel = 0,
            Selectable = false,
            Active = true,
            ZIndex = 60
        }, gui)

        local panel = Create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.new(0.88, 0, 0, 190),
            BackgroundColor3 = theme.Background,
            BorderSizePixel = 0
        }, overlay)

        Corner(panel, 12)
        Create("UISizeConstraint", {
            MaxSize = Vector2.new(420, 190)
        }, panel)
        Create("UIStroke", {Color = theme.Border, Thickness = 1}, panel)

        local dialogScale = Create("UIScale", {Scale = 0.94}, panel)

        local heading = Label(panel, tostring(config.Title or "Confirm"),
            UDim2.new(1, -32, 0, 32), UDim2.fromOffset(16, 10))
        heading.TextSize = 18
        heading.Font = Enum.Font.GothamBold
        heading.TextTruncate = Enum.TextTruncate.AtEnd

        local body = Label(panel, tostring(config.Text or "Continue?"),
            UDim2.new(1, -32, 1, -100), UDim2.fromOffset(16, 48))
        body.TextWrapped = true
        body.TextYAlignment = Enum.TextYAlignment.Top
        SetProperty(body, "TextColor3", theme.Muted)

        local cancel = Button(panel, tostring(config.CancelText or "Cancel"),
            UDim2.new(0.5, -20, 0, 38), UDim2.new(0, 16, 1, -52))

        local accept = Button(panel, tostring(config.ConfirmText or "Continue"),
            UDim2.new(0.5, -20, 0, 38), UDim2.new(0.5, 4, 1, -52))
        SetProperty(accept, "BackgroundColor3", theme.Accent)
        SetProperty(accept, "TextColor3", Color3.new(1, 1, 1))

        local dialog = {}
        local closed = false
        activeDialog = dialog

        function dialog:Close(accepted, silent)
            if closed then return end
            closed = true

            if activeDialog == self then activeDialog = nil end
            if overlay.Parent then overlay:Destroy() end

            if not silent and not destroyed then
                Invoke(config, accepted == true)
            end
        end

        cancel.Activated:Connect(function() dialog:Close(false) end)
        accept.Activated:Connect(function() dialog:Close(true) end)

        if config.DismissOnOutside then
            overlay.Activated:Connect(function(input)
                if not input then return end
                local pos = input.Position
                local topLeft = panel.AbsolutePosition
                local size = panel.AbsoluteSize
                if pos.X < topLeft.X or pos.X > topLeft.X + size.X
                    or pos.Y < topLeft.Y or pos.Y > topLeft.Y + size.Y then
                    dialog:Close(false)
                end
            end)
        end

        Animate(overlay, {BackgroundTransparency = 0.46}, 0.18)
        Animate(dialogScale, {Scale = 1}, 0.22)

        return dialog
    end

    function window:Tab(name)
        local tabName = tostring(name)
        name = tabName
        local tabButton = Button(
            sidebar,
            name,
            UDim2.new(1, 0, 0, 36),
            UDim2.new()
        )

        local page = Create("ScrollingFrame", {
            Position = UDim2.fromOffset(0, search and 42 or 0),
            Size = UDim2.new(1, 0, 1, search and -42 or 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = theme.Muted,
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            Visible = false
        }, content)

        Create("UIListLayout", {
            Padding = UDim.new(0, 8)
        }, page)

        page.ChildAdded:Connect(function()
            if search and search.Text ~= "" then
                QueueFilter()
            end
        end)

        local function Select()
            activeTabName = tabName
            HideTooltip()
            for _, item in ipairs(tabs) do
                item.Page.Visible = item.Page == page

                Animate(item.Button, {
                    BackgroundColor3 =
                        item.Page == page and theme.Accent
                        or theme.Surface,
                    TextColor3 = item.Page == page
                        and theme.AccentText or theme.Text
                })
            end
        end

        table.insert(tabs, {
            Name = tabName,
            Page = page,
            Button = tabButton,
            Select = Select
        })

        tabButton.Activated:Connect(Select)

        if #tabs == 1 then
            Select()
        end

        local tab = {Name = tabName, Instance = page}

        function tab:Select()
            Select()
        end

        function tab:Label(text)
            local label = Label(
                page,
                text,
                UDim2.new(1, -6, 0, 30),
                UDim2.new()
            )

            return label
        end

        function tab:Button(name, config)
            if type(config) == "function" then
                config = {Callback = config}
            end

            config = config or {}

            local button = Button(
                page,
                name,
                UDim2.new(1, -6, 0, 44),
                UDim2.new()
            )

            if config.Description then
                button.Text = ""
                button.Size = UDim2.new(1, -6, 0, 64)

                Label(button, name,
                    UDim2.new(1, -24, 0, 28),
                    UDim2.fromOffset(12, 4))

                local description = Label(button,
                    tostring(config.Description),
                    UDim2.new(1, -24, 0, 27),
                    UDim2.fromOffset(12, 31))

                description.TextSize = 11
                description.TextWrapped = true
                description.TextTruncate = Enum.TextTruncate.AtEnd
                SetProperty(description, "TextColor3", theme.Muted)
            end

            button.Activated:Connect(function()
                if config.Confirm then
                    local info = type(config.Confirm) == "table"
                        and table.clone(config.Confirm) or {
                            Text = type(config.Confirm) == "string"
                                and config.Confirm or "Continue with this action?"
                        }

                    info.Title = info.Title or name
                    info.Callback = function(accepted)
                        if accepted then Invoke(config) end
                    end

                    window:Confirm(info)
                else
                    Invoke(config)
                end
            end)

            button.MouseEnter:Connect(function()
                Animate(button, {
                    BackgroundColor3 = theme.Border
                })
            end)

            button.MouseLeave:Connect(function()
                Animate(button, {
                    BackgroundColor3 = theme.Surface
                })
            end)

            RegisterComponent(tabName, name, "Button", button, {}, config)
            return button
        end

        function tab:Toggle(name, config, callback)
            if type(config) ~= "table" then
                config = {
                    Default = config == true,
                    Callback = callback
                }
            end

            local value = config.Default == true

            local row = Button(
                page,
                "",
                UDim2.new(1, -6, 0, 48),
                UDim2.new()
            )

            local caption = Label(
                row,
                name,
                UDim2.new(1, -72, 1, 0),
                UDim2.fromOffset(12, 0)
            )

            if config.Description then
                row.Size = UDim2.new(1, -6, 0, 64)
                caption.Size = UDim2.new(1, -72, 0, 28)
                caption.Position = UDim2.fromOffset(12, 4)

                local description = Label(row,
                    tostring(config.Description),
                    UDim2.new(1, -72, 0, 27),
                    UDim2.fromOffset(12, 31))

                description.TextSize = 11
                description.TextWrapped = true
                description.TextTruncate = Enum.TextTruncate.AtEnd
                SetProperty(description, "TextColor3", theme.Muted)
            end

            local track = Create("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -12, 0.5, 0),
                Size = UDim2.fromOffset(42, 24),
                BackgroundColor3 = theme.Border,
                BorderSizePixel = 0
            }, row)

            Corner(track, 12)

            local knob = Create("Frame", {
                Size = UDim2.fromOffset(18, 18),
                BackgroundColor3 = theme.AccentText,
                BorderSizePixel = 0
            }, track)

            Corner(knob, 9)

            local function Update()
                Animate(track, {
                    BackgroundColor3 = value
                        and theme.Accent or theme.Border
                })

                Animate(knob, {
                    Position = UDim2.fromOffset(
                        value and 21 or 3, 3
                    )
                })
            end

            local toggle = {}

            function toggle:Get()
                return value
            end

            function toggle:Set(newValue)
                newValue = newValue == true

                if newValue == value then
                    return
                end

                value = newValue
                Update()

                if config.Callback then
                    Invoke(config, value)
                end
            end

            row.Activated:Connect(function()
                toggle:Set(not value)
            end)

            Update()

            return RegisterComponent(tabName, name, "Toggle", row, toggle, config)
        end


-- SECTION

function tab:Section(text)
    local section = self:Label(text)
    section.Font = Enum.Font.GothamBold
    SetProperty(section, "TextColor3", theme.Muted)
    section.TextSize = 12
    return section
end

-- SLIDER

function tab:Slider(name, config, maximum, default, callback)
    if type(config) ~= "table" then
        config = {
            Min = config,
            Max = maximum,
            Default = default,
            Callback = callback
        }
    end

    local min = config.Min or 0
    local max = config.Max or 100
    local step = config.Step or 1

    assert(max > min, "Slider Max must exceed Min")
    assert(step > 0, "Slider Step must be positive")

    local function Normalize(number)
        number = math.clamp(number, min, max)

        if number == max then
            return max
        end

        return math.clamp(
            min + math.round((number - min) / step) * step,
            min, max
        )
    end

    local value = Normalize(config.Default or min)

    local row = Create("Frame", {
        Size = UDim2.new(1, -6, 0, 76),
        BackgroundColor3 = theme.Surface,
        BorderSizePixel = 0
    }, page)

    Corner(row, 8)

    Label(
        row, name,
        UDim2.new(0.65, 0, 0, 30),
        UDim2.fromOffset(12, 4)
    )

    local number = Label(
        row, "",
        UDim2.new(0.35, -12, 0, 30),
        UDim2.new(0.65, 0, 0, 4)
    )

    number.TextXAlignment = Enum.TextXAlignment.Right

    local track = Button(
        row, "",
        UDim2.new(1, -88, 0, 12),
        UDim2.fromOffset(44, 48)
    )

    SetProperty(track, "BackgroundColor3", theme.Border)
    track.Selectable = false

    local fill = Create("Frame", {
        BackgroundColor3 = theme.Accent,
        BorderSizePixel = 0
    }, track)

    Corner(fill, 6)

    local sliderKnob
    if config.Knob ~= false then
        sliderKnob = Create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(15, 15),
            BackgroundColor3 = theme.Text,
            BorderSizePixel = 0,
            ZIndex = 2,
            Active = false
        }, track)
        Corner(sliderKnob, 8)
        Create("UIStroke", {
            Color = theme.Accent,
            Thickness = 1
        }, sliderKnob)
    end

    local minus = Button(
        row, "-",
        UDim2.fromOffset(26, 26),
        UDim2.fromOffset(12, 41)
    )

    local plus = Button(
        row, "+",
        UDim2.fromOffset(26, 26),
        UDim2.new(1, -38, 0, 41)
    )

    local slider = {}

    local function Update()
        number.Text = string.format("%g", value)
            .. (config.Suffix or "")

        local alpha = (value - min) / (max - min)
        fill.Size = UDim2.fromScale(alpha, 1)
        if sliderKnob then
            sliderKnob.Position = UDim2.fromScale(alpha, 0.5)
        end
    end

    function slider:Get()
        return value
    end

    function slider:Set(newValue)
        if type(newValue) ~= "number" or newValue ~= newValue
            or math.abs(newValue) == math.huge then
            return false
        end
        newValue = Normalize(newValue)

        if newValue == value then
            return
        end

        value = newValue
        Update()

        if config.Callback then
            Invoke(config, value)
        end
    end

    local function FromPosition(position)
        if track.AbsoluteSize.X <= 0 then
            return
        end

        local alpha = math.clamp(
            (position.X - track.AbsolutePosition.X)
                / track.AbsoluteSize.X,
            0, 1
        )

        slider:Set(min + (max - min) * alpha)
    end

    local detector = Create("UIDragDetector", {
        ResponseStyle =
            Enum.UIDragDetectorResponseStyle.CustomOffset
    }, track)

    detector.DragStart:Connect(FromPosition)
    detector.DragContinue:Connect(FromPosition)

    track.Activated:Connect(function(input)
        if input and (input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch) then
            FromPosition(input.Position)
        end
    end)

    minus.Activated:Connect(function()
        slider:Set(value - step)
    end)

    plus.Activated:Connect(function()
        slider:Set(value + step)
    end)

    Update()

    return RegisterComponent(tabName, name, "Slider", row, slider, config)
end

-- DROPDOWN

function tab:Dropdown(name, config, callback)
    config = config or {}
    if not config.Options then
        config = {Options = config, Callback = callback}
    end

    local function CopyOptions(list)
        local result = {}
        for _, item in ipairs(list or {}) do
            if not table.find(result, item) then
                table.insert(result, item)
            end
        end
        return result
    end

    local items = CopyOptions(config.Options)
    local value = items[1]
    if config.Default ~= nil and table.find(items, config.Default) then
        value = config.Default
    end

    local expanded = false
    local choices = {}

    local row = Create("Frame", {
        Size = UDim2.new(1, -6, 0, 48),
        BackgroundColor3 = theme.Surface,
        BorderSizePixel = 0,
        ClipsDescendants = true
    }, page)

    Corner(row, 8)

    local header = Button(
        row, "",
        UDim2.new(1, 0, 0, 48),
        UDim2.new()
    )
    header.TextTruncate = Enum.TextTruncate.AtEnd

    local dropdown = {}

    local function Update()
        local display = value == nil and "Select" or tostring(value)
        header.Text = name .. "  •  " .. display
            .. (expanded and "  ^" or "  v")

        for index, option in ipairs(choices) do
            option.Visible = expanded
            SetProperty(option, "BackgroundColor3",
                items[index] == value and theme.Accent or theme.Sidebar)
            SetProperty(option, "TextColor3",
                items[index] == value and theme.AccentText or theme.Text)
        end

        Animate(row, {
            Size = UDim2.new(1, -6, 0,
                expanded and (54 + #items * 36) or 48)
        })
    end

    function dropdown:Get()
        return value
    end

    function dropdown:Set(newValue)
        if not table.find(items, newValue) then
            return false
        end

        local changed = value ~= newValue
        value = newValue
        expanded = false
        Update()

        if changed then Invoke(config, value) end
        return true
    end

    local function Rebuild()
        for _, button in ipairs(choices) do
            button:Destroy()
        end
        table.clear(choices)

        for index, item in ipairs(items) do
            local option = Button(
                row, tostring(item),
                UDim2.new(1, -16, 0, 32),
                UDim2.fromOffset(8, 50 + (index - 1) * 36)
            )
            option.TextTruncate = Enum.TextTruncate.AtEnd
            table.insert(choices, option)

            option.Activated:Connect(function()
                dropdown:Set(item)
            end)
        end

        Update()
    end

    function dropdown:GetOptions()
        return table.clone(items)
    end

    function dropdown:SetOptions(newOptions, notify)
        if type(newOptions) ~= "table" then return false end

        local record = recordByRow[row]
        local wasDisabled = record and not record.Enabled

        if wasDisabled then SetComponentEnabled(record, true) end

        local previous = value
        items = CopyOptions(newOptions)
        if value == nil or not table.find(items, value) then
            value = items[1]
        end

        config.Options = items
        expanded = false
        Rebuild()

        if record then
            record.Search = BuildSearchText(name, config)
            if wasDisabled then SetComponentEnabled(record, false) end
            QueueFilter()
        end

        if notify ~= false and previous ~= value then
            Invoke(config, value)
        end
        return true
    end

    header.Activated:Connect(function()
        expanded = not expanded
        Update()
    end)

    Rebuild()
    return RegisterComponent(tabName, name, "Dropdown", row, dropdown, config)
end

-- TEXT INPUT

function tab:Input(name, config, callback)
    if type(config) ~= "table" then
        config = {
            Default = config or "",
            Callback = callback
        }
    end

    local row = Create("Frame", {
        Size = UDim2.new(1, -6, 0, 80),
        BackgroundColor3 = theme.Surface,
        BorderSizePixel = 0
    }, page)

    Corner(row, 8)

    Label(
        row, name,
        UDim2.new(1, -24, 0, 30),
        UDim2.fromOffset(12, 0)
    )

    local box = Create("TextBox", {
        Text = tostring(config.Default or ""),
        PlaceholderText = config.Placeholder or "Enter text...",
        TextColor3 = theme.Text,
        PlaceholderColor3 = theme.Muted,
        BackgroundColor3 = theme.Sidebar,
        Font = Enum.Font.Gotham,
        TextSize = 14,
        ClearTextOnFocus = false,
        BorderSizePixel = 0,
        Size = UDim2.new(1, -24, 0, 36),
        Position = UDim2.fromOffset(12, 34)
    }, row)

    Corner(box, 6)

    local input = {}
    local committed = box.Text

    local function Commit()
        if box.Text ~= committed then
            committed = box.Text
            Invoke(config, committed)
        end
    end

    function input:Get()
        return box.Text
    end

    function input:Set(text)
        box.Text = tostring(text)
        Commit()
        return true
    end

    if config.Live == true then
        box:GetPropertyChangedSignal("Text"):Connect(Commit)
    end

    box.FocusLost:Connect(function(enterPressed)
        if config.EnterOnly and not enterPressed then return end
        Commit()
    end)

    return RegisterComponent(tabName, name, "Input", row, input, config)
end


        -- MULTI-SELECT DROPDOWN

        function tab:MultiDropdown(name, config, callback)
            config = config or {}
            if not config.Options then
                config = {Options = config, Callback = callback}
            end

            local function CopyOptions(list)
                local result = {}
                for _, item in ipairs(list or {}) do
                    if not table.find(result, item) then
                        table.insert(result, item)
                    end
                end
                return result
            end

            local items = CopyOptions(config.Options)
            local selected = {}
            local choices = {}
            local expanded = false

            local function FilterSelection(values)
                local result = {}
                if type(values) ~= "table" then return result end

                for _, item in ipairs(items) do
                    if table.find(values, item) then
                        table.insert(result, item)
                    end
                end
                return result
            end

            local function Equal(a, b)
                if #a ~= #b then return false end
                for index, item in ipairs(a) do
                    if item ~= b[index] then return false end
                end
                return true
            end

            selected = FilterSelection(config.Default or {})

            local row = Create("Frame", {
                Size = UDim2.new(1, -6, 0, 48),
                BackgroundColor3 = theme.Surface,
                BorderSizePixel = 0,
                ClipsDescendants = true
            }, page)

            Corner(row, 8)

            local header = Button(
                row, "",
                UDim2.new(1, 0, 0, 48),
                UDim2.new()
            )
            header.TextTruncate = Enum.TextTruncate.AtEnd

            local dropdown = {}

            local function Update()
                header.Text = name .. "  •  "
                    .. #selected .. " selected"
                    .. (expanded and "  ^" or "  v")

                for index, button in ipairs(choices) do
                    local item = items[index]
                    local active = table.find(selected, item) ~= nil

                    button.Visible = expanded
                    SetProperty(button, "BackgroundColor3",
                        active and theme.Accent or theme.Sidebar)
                    SetProperty(button, "TextColor3",
                        active and theme.AccentText or theme.Text)

                    button.Text = (active and "✓  " or "")
                        .. tostring(item)
                end

                Animate(row, {
                    Size = UDim2.new(1, -6, 0,
                        expanded and (54 + #items * 36) or 48)
                })
            end

            function dropdown:Get()
                return table.clone(selected)
            end

            function dropdown:Set(values)
                if type(values) ~= "table" then return false end
                local updated = FilterSelection(values)
                local changed = not Equal(selected, updated)
                selected = updated
                Update()

                if changed then
                    Invoke(config, self:Get())
                end
                return true
            end

            local function Rebuild()
                for _, button in ipairs(choices) do
                    button:Destroy()
                end
                table.clear(choices)

                for index, item in ipairs(items) do
                    local button = Button(
                        row, tostring(item),
                        UDim2.new(1, -16, 0, 32),
                        UDim2.fromOffset(8, 50 + (index - 1) * 36)
                    )
                    button.TextTruncate = Enum.TextTruncate.AtEnd
                    table.insert(choices, button)

                    button.Activated:Connect(function()
                        local newSelection = table.clone(selected)
                        local position = table.find(newSelection, item)
                        if position then
                            table.remove(newSelection, position)
                        else
                            table.insert(newSelection, item)
                        end

                        dropdown:Set(newSelection)
                    end)
                end

                Update()
            end

            function dropdown:GetOptions()
                return table.clone(items)
            end

            function dropdown:SetOptions(newOptions, notify)
                if type(newOptions) ~= "table" then return false end

                local record = recordByRow[row]
                local wasDisabled = record and not record.Enabled
                if wasDisabled then SetComponentEnabled(record, true) end

                local previous = selected
                items = CopyOptions(newOptions)
                selected = FilterSelection(previous)
                config.Options = items
                expanded = false

                Rebuild()

                if record then
                    record.Search = BuildSearchText(name, config)
                    if wasDisabled then SetComponentEnabled(record, false) end
                    QueueFilter()
                end

                if notify ~= false and not Equal(previous, selected) then
                    Invoke(config, self:Get())
                end
                return true
            end

            header.Activated:Connect(function()
                expanded = not expanded
                Update()
            end)

            Rebuild()
            return RegisterComponent(tabName, name, "MultiDropdown", row, dropdown, config)
        end

        -- HSV COLOR PICKER

        function tab:ColorPicker(name, config, callback)
            if type(config) ~= "table" then
                config = {
                    Default = config,
                    Callback = callback
                }
            end

            local function ParseColor(value)
                if typeof(value) == "Color3" then
                    return value
                end

                if type(value) == "string" then
                    local hex = value:gsub("^#", "")
                    if hex:match("^%x%x%x%x%x%x$") then
                        return Color3.fromHex(hex)
                    end
                end

                return nil
            end

            local color = ParseColor(config.Default) or palette.Accent
            local hue, saturation, brightness = color:ToHSV()
            local expanded = false

            local row = Create("Frame", {
                Size = UDim2.new(1, -6, 0, 48),
                BackgroundColor3 = theme.Surface,
                BorderSizePixel = 0,
                ClipsDescendants = true
            }, page)

            Corner(row, 8)

            local header = Button(
                row, "",
                UDim2.new(1, 0, 0, 48),
                UDim2.new()
            )

            local titleLabel = Label(
                header, name,
                UDim2.new(1, -116, 1, 0),
                UDim2.fromOffset(12, 0)
            )

            titleLabel.TextTruncate = Enum.TextTruncate.AtEnd

            local hexLabel = Label(
                header, "",
                UDim2.fromOffset(72, 48),
                UDim2.new(1, -112, 0, 0)
            )

            hexLabel.TextSize = 12
            hexLabel.TextXAlignment = Enum.TextXAlignment.Right

            local swatch = Create("Frame", {
                Position = UDim2.new(1, -34, 0, 13),
                Size = UDim2.fromOffset(22, 22),
                BackgroundColor3 = color,
                BorderSizePixel = 0
            }, header)

            Corner(swatch, 6)

            local panel = Create("Frame", {
                Position = UDim2.fromOffset(0, 48),
                Size = UDim2.new(1, 0, 0, 194),
                BackgroundTransparency = 1,
                Visible = false
            }, row)

            local plane = Button(
                panel, "",
                UDim2.new(1, -24, 0, 112),
                UDim2.fromOffset(12, 8)
            )

            SetProperty(plane, "BackgroundColor3", Color3.fromHSV(hue, 1, 1))
            plane.Selectable = false

            local whiteLayer = Create("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                Active = false
            }, plane)

            Corner(whiteLayer, 7)
            Create("UIGradient", {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(1, 1)
                })
            }, whiteLayer)

            local blackLayer = Create("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.new(0, 0, 0),
                BorderSizePixel = 0,
                Active = false,
                ZIndex = 2
            }, plane)

            Corner(blackLayer, 7)
            Create("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(1, 0)
                })
            }, blackLayer)

            local svMarker = Create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(14, 14),
                BackgroundColor3 = color,
                BorderSizePixel = 0,
                Active = false,
                ZIndex = 3
            }, plane)

            Corner(svMarker, 7)
            Create("UIStroke", {
                Thickness = 2,
                Color = Color3.new(1, 1, 1)
            }, svMarker)

            local hueBar = Button(
                panel, "",
                UDim2.new(1, -24, 0, 16),
                UDim2.fromOffset(12, 130)
            )

            SetProperty(hueBar, "BackgroundColor3", Color3.new(1, 1, 1))
            hueBar.Selectable = false

            local hueColors = {}
            for index = 0, 6 do
                table.insert(hueColors, ColorSequenceKeypoint.new(
                    index / 6,
                    Color3.fromHSV(index / 6, 1, 1)
                ))
            end

            Create("UIGradient", {
                Color = ColorSequence.new(hueColors)
            }, hueBar)

            local hueMarker = Create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(8, 22),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                Active = false,
                ZIndex = 2
            }, hueBar)

            Corner(hueMarker, 3)
            Create("UIStroke", {
                Thickness = 1,
                Color = Color3.fromRGB(45, 45, 45)
            }, hueMarker)

            local hex = Create("TextBox", {
                Text = "",
                PlaceholderText = "#RRGGBB",
                TextColor3 = theme.Text,
                PlaceholderColor3 = theme.Muted,
                BackgroundColor3 = theme.Sidebar,
                Font = Enum.Font.GothamMedium,
                TextSize = 13,
                ClearTextOnFocus = false,
                BorderSizePixel = 0,
                Size = UDim2.new(1, -24, 0, 30),
                Position = UDim2.fromOffset(12, 156)
            }, panel)

            Corner(hex, 6)

            local picker = {}

            local function Render()
                SetProperty(plane, "BackgroundColor3", Color3.fromHSV(hue, 1, 1))
                svMarker.Position = UDim2.fromScale(
                    saturation, 1 - brightness
                )
                svMarker.BackgroundColor3 = color
                hueMarker.Position = UDim2.fromScale(hue, 0.5)
                swatch.BackgroundColor3 = color
                hexLabel.Text = "#" .. color:ToHex():upper()
                hex.Text = hexLabel.Text
            end

            local function Update()
                local newColor = Color3.fromHSV(
                    hue, saturation, brightness
                )
                local changed = newColor ~= color
                color = newColor
                Render()

                if changed and config.Callback then
                    Invoke(config, color)
                end
            end

            function picker:Get()
                return color
            end

            function picker:Set(value)
                local parsed = ParseColor(value)
                if not parsed then
                    return false
                end

                hue, saturation, brightness = parsed:ToHSV()
                local changed = parsed ~= color
                color = parsed
                Render()

                if changed and config.Callback then
                    Invoke(config, color)
                end

                return true
            end

            local function BindPointer(target, handler)
                local detector = Create("UIDragDetector", {
                    ResponseStyle =
                        Enum.UIDragDetectorResponseStyle.CustomOffset
                }, target)

                detector.DragStart:Connect(handler)
                detector.DragContinue:Connect(handler)

                target.Activated:Connect(function(input)
                    if input and (
                        input.UserInputType == Enum.UserInputType.MouseButton1
                        or input.UserInputType == Enum.UserInputType.Touch
                    ) then
                        handler(input.Position)
                    end
                end)
            end

            -- Keep the drag hit areas above the display layers and markers.
            local function InputSurface(parent)
                local surface = Create("TextButton", {
                    Text = "",
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    AutoButtonColor = false,
                    Selectable = false,
                    Active = true,
                    Size = UDim2.fromScale(1, 1),
                    ZIndex = 5
                }, parent)

                return surface
            end

            local planeInput = InputSurface(plane)
            local hueInput = InputSurface(hueBar)

            BindPointer(planeInput, function(position)
                local size = plane.AbsoluteSize
                if size.X <= 0 or size.Y <= 0 then return end

                local point = plane.AbsolutePosition
                saturation = math.clamp(
                    (position.X - point.X) / size.X,
                    0, 1
                )
                brightness = 1 - math.clamp(
                    (position.Y - point.Y) / size.Y,
                    0, 1
                )

                Update()
            end)

            BindPointer(hueInput, function(position)
                local width = hueBar.AbsoluteSize.X
                if width <= 0 then return end

                hue = math.clamp(
                    (position.X - hueBar.AbsolutePosition.X) / width,
                    0, 1
                )

                Update()
            end)

            hex.FocusLost:Connect(function()
                if not picker:Set(hex.Text) then
                    Render()
                end
            end)

            header.Activated:Connect(function()
                expanded = not expanded
                panel.Visible = expanded
                Animate(row, {
                    Size = UDim2.new(
                        1, -6, 0,
                        expanded and 242 or 48
                    )
                })
            end)

            Render()
            return RegisterComponent(tabName, name, "ColorPicker", row, picker, config)
        end

        -- PARAGRAPH / INFORMATION CARD

        function tab:Paragraph(name, text)
            local card = Create("Frame", {
                Size = UDim2.new(1, -6, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = theme.Surface,
                BorderSizePixel = 0
            }, page)

            Corner(card, 8)

            Create("UIPadding", {
                PaddingTop = UDim.new(0, 10),
                PaddingBottom = UDim.new(0, 10),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            }, card)

            Create("UIListLayout", {
                Padding = UDim.new(0, 4),
                SortOrder = Enum.SortOrder.LayoutOrder
            }, card)

            local heading = Label(card, tostring(name),
                UDim2.new(1, 0, 0, 22), UDim2.new())
            heading.Font = Enum.Font.GothamBold

            local body = Label(card, tostring(text or ""),
                UDim2.new(1, 0, 0, 18), UDim2.new())
            body.TextSize = 13
            body.TextWrapped = true
            body.TextYAlignment = Enum.TextYAlignment.Top
            body.AutomaticSize = Enum.AutomaticSize.Y
            SetProperty(body, "TextColor3", theme.Muted)

            RegisterComponent(tabName, name, "Paragraph", card, {}, {Description = text})
            return card
        end

        -- SEGMENTED SELECTOR

        function tab:Segmented(name, config, callback)
            config = config or {}
            if not config.Options then
                config = {Options = config, Callback = callback}
            end

            local items = {}
            for _, item in ipairs(config.Options or {}) do
                if not table.find(items, item) then table.insert(items, item) end
            end

            local value = items[1]
            if config.Default ~= nil and table.find(items, config.Default) then
                value = config.Default
            end

            local lineCount = math.max(1, math.ceil(#items / 4))
            local row = Create("Frame", {
                Size = UDim2.new(1, -6, 0, 42 + lineCount * 36),
                BackgroundColor3 = theme.Surface,
                BorderSizePixel = 0
            }, page)
            Corner(row, 8)

            local label = Label(row, name,
                UDim2.new(1, -24, 0, 30),
                UDim2.fromOffset(12, 2))
            label.TextTruncate = Enum.TextTruncate.AtEnd

            local buttons = {}
            local selector = {}

            local function Update()
                for index, button in ipairs(buttons) do
                    Animate(button, {
                        BackgroundColor3 =
                            items[index] == value and theme.Accent or theme.Sidebar,
                        TextColor3 = items[index] == value
                            and theme.AccentText or theme.Text
                    }, 0.16)
                end
            end

            function selector:Get()
                return value
            end

            function selector:Set(newValue)
                if not table.find(items, newValue) then return false end

                if value ~= newValue then
                    value = newValue
                    Update()
                    Invoke(config, value)
                end

                return true
            end

            function selector:GetOptions()
                return table.clone(items)
            end

            for line = 1, lineCount do
                local first = (line - 1) * 4 + 1
                local count = math.min(4, #items - first + 1)

                if count <= 0 then
                    local empty = Label(row, "No options available",
                        UDim2.new(1, -24, 0, 30),
                        UDim2.fromOffset(12, 36))
                    SetProperty(empty, "TextColor3", theme.Muted)
                    continue
                end

                local group = Create("Frame", {
                    Position = UDim2.fromOffset(12, 36 + (line - 1) * 36),
                    Size = UDim2.new(1, -24, 0, 30),
                    BackgroundTransparency = 1
                }, row)

                Create("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 6)
                }, group)

                for index = first, first + count - 1 do
                    local item = items[index]
                    local option = Button(group, tostring(item),
                        UDim2.new(1 / count, -6 * (count - 1) / count, 1, 0),
                        UDim2.new())
                    option.TextSize = 12
                    option.TextTruncate = Enum.TextTruncate.AtEnd
                    table.insert(buttons, option)

                    option.Activated:Connect(function()
                        selector:Set(item)
                    end)
                end
            end

            Update()
            return RegisterComponent(tabName, name, "Segmented", row, selector, config)
        end

        -- PROGRESS / STATUS BAR

        function tab:Progress(name, config)
            if type(config) ~= "table" then
                config = {Default = config or 0}
            end

            local minimum = tonumber(config.Min) or 0
            local maximum = tonumber(config.Max) or 100
            assert(maximum > minimum, "Progress Max must exceed Min")

            local value = math.clamp(tonumber(config.Default) or minimum,
                minimum, maximum)

            local row = Create("Frame", {
                Size = UDim2.new(1, -6, 0, 64),
                BackgroundColor3 = theme.Surface,
                BorderSizePixel = 0
            }, page)
            Corner(row, 8)

            local label = Label(row, name,
                UDim2.new(0.7, 0, 0, 30), UDim2.fromOffset(12, 4))
            label.TextTruncate = Enum.TextTruncate.AtEnd

            local number = Label(row, "",
                UDim2.new(0.3, -12, 0, 30), UDim2.new(0.7, 0, 0, 4))
            number.TextXAlignment = Enum.TextXAlignment.Right

            local track = Create("Frame", {
                Position = UDim2.fromOffset(12, 42),
                Size = UDim2.new(1, -24, 0, 9),
                BackgroundColor3 = theme.Border,
                BorderSizePixel = 0,
                ClipsDescendants = true
            }, row)
            Corner(track, 5)

            local progressFill = Create("Frame", {
                Size = UDim2.fromScale(0, 1),
                BackgroundColor3 = config.Color or theme.Accent,
                BorderSizePixel = 0
            }, track)
            Corner(progressFill, 5)

            local progress = {}

            local function Update(animated)
                local alpha = (value - minimum) / (maximum - minimum)

                number.Text = config.ShowPercent ~= false
                    and (math.floor(alpha * 100 + 0.5) .. "%")
                    or (string.format("%g", value) .. (config.Suffix or ""))

                local size = UDim2.fromScale(alpha, 1)
                if animated then
                    Animate(progressFill, {Size = size}, 0.2)
                else
                    progressFill.Size = size
                end
            end

            function progress:Get()
                return value
            end

            function progress:Set(newValue, animated)
                if type(newValue) ~= "number" or newValue ~= newValue
                    or math.abs(newValue) == math.huge then return false end

                newValue = math.clamp(newValue, minimum, maximum)
                if value == newValue then return true end

                value = newValue
                Update(animated ~= false and config.Animated ~= false)
                Invoke(config, value)
                return true
            end

            function progress:SetColor(color)
                if color ~= nil and typeof(color) ~= "Color3" then return false end
                SetProperty(progressFill, "BackgroundColor3", color or theme.Accent)
                return true
            end

            if config.Save == nil then config.Save = false end

            Update(false)
            return RegisterComponent(tabName, name, "Progress", row, progress, config)
        end

        -- DIVIDER

        function tab:Divider(text)
            local row = Create("Frame", {
                Size = UDim2.new(1, -6, 0, text and 24 or 8),
                BackgroundTransparency = 1
            }, page)

            if text then
                local caption = Label(row, tostring(text),
                    UDim2.new(1, -24, 0, 18),
                    UDim2.fromOffset(4, 0))
                caption.Font = Enum.Font.GothamMedium
                caption.TextSize = 11
                SetProperty(caption, "TextColor3", theme.Muted)
            end

            Create("Frame", {
                Position = UDim2.new(0, 4, 1, -3),
                Size = UDim2.new(1, -8, 0, 1),
                BackgroundColor3 = theme.Border,
                BorderSizePixel = 0
            }, row)

            return row
        end

        return tab
    end

    return window
end

return Vanta
