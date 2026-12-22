-- VantaUI v0.5.0

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Vanta = {}

Vanta.Version = "0.5.0"

Vanta.Themes = {
    Dark = {
        Background = Color3.fromRGB(18, 18, 21),
        Sidebar = Color3.fromRGB(23, 23, 27),
        Surface = Color3.fromRGB(32, 32, 37),
        Border = Color3.fromRGB(45, 45, 51),
        Text = Color3.fromRGB(240, 240, 245),
        Muted = Color3.fromRGB(145, 145, 155),
        Accent = Color3.fromRGB(130, 110, 255)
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
    Accent = Color3.fromRGB(93, 123, 230)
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

    local function SetProperty(object, property, value)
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

    local function CancelColorTween(object)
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
        palette = table.clone(library.Themes[themeName])
        if accentOverride then
            palette.Accent = accentOverride
        end

        for object, properties in pairs(bindings) do
            if object.Parent then
                CancelColorTween(object)

                if animated then
                    local goals = {}
                    for property, key in pairs(properties) do
                        goals[property] = theme[key]
                    end

                    if next(goals) then
                        Animate(object, goals, 0.22)
                    end
                else
                    for property, key in pairs(properties) do
                        object[property] = palette[key]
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

    close.Activated:Connect(function()
        gui:Destroy()
    end)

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
        Scale = 0.92
    }, main)

    Animate(scale, {Scale = 1}, 0.3)

    local window = {}
    local tabs = {}

    function window:GetTheme()
        return themeName
    end

    function window:SetTheme(name, animated)
        if not library.Themes[name] then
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

                task.delay(0.3, function()
                    ShowDock(id)
                end)
            else
                dockButton.Selectable = false

                if dock.Visible then
                    Animate(dock, {GroupTransparency = 1}, 0.12)
                    Animate(dockScale, {Scale = 0.94}, 0.12)

                    task.delay(0.12, function()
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

                task.delay(0.3, function()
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

                task.delay(0.25, function()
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
        gui:Destroy()
    end

    function window:SetVisible(visible)
        gui.Enabled = visible
    end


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

function window:Notify(config)
    if type(config) == "string" then
        config = {Text = config}
    end

    local colors = {
        Success = Color3.fromRGB(65, 210, 135),
        Warning = Color3.fromRGB(245, 180, 70),
        Error = Color3.fromRGB(245, 75, 85),
        Info = theme.Accent
    }

    local color = colors[config.Type or "Info"] or theme.Accent

    local card = Create("CanvasGroup", {
        Size = UDim2.new(1, 0, 0, 80),
        BackgroundColor3 = theme.Surface,
        BorderSizePixel = 0,
        GroupTransparency = 1
    }, holder)

    Corner(card, 10)

    local heading = Label(
        card,
        config.Title or "VantaUI",
        UDim2.new(1, -48, 0, 28),
        UDim2.fromOffset(14, 4)
    )

    SetProperty(heading, "TextColor3", color)
    heading.Font = Enum.Font.GothamBold

    local message = Label(
        card,
        config.Text or "",
        UDim2.new(1, -28, 0, 42),
        UDim2.fromOffset(14, 30)
    )

    message.TextWrapped = true
    SetProperty(message, "TextColor3", theme.Muted)

    local dismiss = Button(
        card, "×",
        UDim2.fromOffset(28, 28),
        UDim2.new(1, -34, 0, 4)
    )

    local closing = false

    local function Dismiss()
        if closing or not card.Parent then return end

        closing = true

        Animate(card, {
            GroupTransparency = 1
        })

        task.delay(0.2, function()
            if card.Parent then
                card:Destroy()
            end
        end)
    end

    dismiss.Activated:Connect(Dismiss)

    Animate(card, {
        GroupTransparency = 0
    })

    task.delay(config.Duration or 4, Dismiss)
end



local search
local hiddenBySearch = setmetatable({}, {
    __mode = "k"
})

local function FilterComponents()
    if not search then return end

    local query = string.lower(search.Text)

    for _, item in ipairs(tabs) do
        for _, child in ipairs(item.Page:GetChildren()) do
            if not child:IsA("GuiObject") then
                continue
            end

            local text = ""

            if child:IsA("TextButton")
                or child:IsA("TextLabel") then
                text = child.Text
            end

            for _, descendant in ipairs(child:GetDescendants()) do
                if descendant:IsA("TextLabel")
                    or descendant:IsA("TextButton") then
                    text ..= " " .. descendant.Text
                end
            end

            local matches = query == ""
                or string.find(
                    string.lower(text),
                    query, 1, true
                ) ~= nil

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

    search:GetPropertyChangedSignal("Text"):Connect(
        FilterComponents
    )
end


    function window:Tab(name)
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
                task.defer(FilterComponents)
            end
        end)

        local function Select()
            for _, item in ipairs(tabs) do
                item.Page.Visible = item.Page == page

                Animate(item.Button, {
                    BackgroundColor3 =
                        item.Page == page and theme.Accent
                        or theme.Surface
                })
            end
        end

        table.insert(tabs, {
            Page = page,
            Button = tabButton
        })

        tabButton.Activated:Connect(Select)

        if #tabs == 1 then
            Select()
        end

        local tab = {}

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
                if config.Callback then
                    config.Callback()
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
                BackgroundColor3 = theme.Text,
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
                    config.Callback(value)
                end
            end

            row.Activated:Connect(function()
                toggle:Set(not value)
            end)

            Update()

            return toggle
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

        fill.Size = UDim2.fromScale(
            (value - min) / (max - min), 1
        )
    end

    function slider:Get()
        return value
    end

    function slider:Set(newValue)
        newValue = Normalize(newValue)

        if newValue == value then
            return
        end

        value = newValue
        Update()

        if config.Callback then
            config.Callback(value)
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
        if input then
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

    return slider
end

-- DROPDOWN

function tab:Dropdown(name, config, callback)
    if not config.Options then
        config = {
            Options = config,
            Callback = callback
        }
    end

    local items = config.Options
    local value = config.Default or items[1]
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

    local dropdown = {}

    local function Update()
        header.Text = name .. "  •  "
            .. tostring(value or "Select")
            .. (expanded and "  ^" or "  v")

        Animate(row, {
            Size = UDim2.new(
                1, -6, 0,
                expanded and (54 + #items * 36) or 48
            )
        })
    end

    function dropdown:Get()
        return value
    end

    function dropdown:Set(newValue)
        if not table.find(items, newValue) then
            return
        end

        local changed = value ~= newValue
        value = newValue
        expanded = false
        Update()

        if changed and config.Callback then
            config.Callback(value)
        end
    end

    for index, item in ipairs(items) do
        local option = Button(
            row,
            tostring(item),
            UDim2.new(1, -16, 0, 32),
            UDim2.fromOffset(8, 50 + (index - 1) * 36)
        )

        SetProperty(option, "BackgroundColor3", theme.Sidebar)

        option.Activated:Connect(function()
            dropdown:Set(item)
        end)
    end

    header.Activated:Connect(function()
        expanded = not expanded
        Update()
    end)

    Update()

    return dropdown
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

    function input:Get()
        return box.Text
    end

    function input:Set(text)
        box.Text = tostring(text)

        if config.Callback then
            config.Callback(box.Text)
        end
    end

    box.FocusLost:Connect(function(enterPressed)
        if config.EnterOnly and not enterPressed then
            return
        end

        if config.Callback then
            config.Callback(box.Text)
        end
    end)

    return input
end


        -- MULTI-SELECT DROPDOWN

        function tab:MultiDropdown(name, config)
            config = config or {}
            local items = config.Options or {}
            local selected = {}
            local buttons = {}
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

            local dropdown = {}

            local function Update()
                header.Text = name .. "  •  "
                    .. #selected .. " selected"
                    .. (expanded and "  ^" or "  v")

                for item, button in pairs(buttons) do
                    local active = table.find(selected, item) ~= nil

                    button.Visible = expanded
                    SetProperty(button, "BackgroundColor3",
                        active and theme.Accent or theme.Sidebar)

                    button.Text = (active and "✓  " or "")
                        .. tostring(item)
                end

                Animate(row, {
                    Size = UDim2.new(1, -6, 0,
                        expanded and (54 + #items * 36) or 48
                    )
                })
            end

            function dropdown:Get()
                return table.clone(selected)
            end

            function dropdown:Set(values)
                selected = {}

                for _, item in ipairs(items) do
                    if table.find(values, item)
                        and not table.find(selected, item) then
                        table.insert(selected, item)
                    end
                end

                Update()

                if config.Callback then
                    config.Callback(self:Get())
                end
            end

            for _, item in ipairs(items) do
                if table.find(config.Default or {}, item)
                    and not table.find(selected, item) then
                    table.insert(selected, item)
                end
            end

            for index, item in ipairs(items) do
                local button = Button(
                    row,
                    tostring(item),
                    UDim2.new(1, -16, 0, 32),
                    UDim2.fromOffset(
                        8, 50 + (index - 1) * 36
                    )
                )

                buttons[item] = button

                button.Activated:Connect(function()
                    local index = table.find(selected, item)

                    if index then
                        table.remove(selected, index)
                    else
                        table.insert(selected, item)
                    end

                    Update()

                    if config.Callback then
                        config.Callback(dropdown:Get())
                    end
                end)
            end

            header.Activated:Connect(function()
                expanded = not expanded
                Update()
            end)

            Update()

            return dropdown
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
                    config.Callback(color)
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
                    config.Callback(color)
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
            return picker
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

            return card
        end

        return tab
    end

    return window
end

return Vanta
