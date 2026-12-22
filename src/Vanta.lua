-- VantaUI v0.3.0

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Vanta = {}

Vanta.Version = "0.3.0"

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

    local theme = table.clone(
        self.Themes[options.Theme or "Dark"]
        or self.Themes.Dark
    )

    if options.Accent then
        theme.Accent = options.Accent
    end

    local gui = Create("ScreenGui", {
        Name = "VantaUI",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    }, Players.LocalPlayer:WaitForChild("PlayerGui"))

    local main = Create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(0.92, 0, 0.75, 0),
        BackgroundColor3 = theme.Background,
        BorderSizePixel = 0,
        ClipsDescendants = true
    }, gui)

    Corner(main, 12)

    Create("UISizeConstraint", {
        MaxSize = Vector2.new(640, 420)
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
        Size = UDim2.new(1, -160, 1, -62),
        BackgroundTransparency = 1
    }, main)

    local scale = Create("UIScale", {
        Scale = 0.92
    }, main)

    Animate(scale, {Scale = 1}, 0.3)

    local window = {}
    local tabs = {}

    local minimized = false
local expandedSize = main.Size

local minimize = Button(
    main,
    "−",
    UDim2.fromOffset(32, 30),
    UDim2.new(1, -80, 0, 11)
)

function window:SetMinimized(state)
    minimized = state == true

    sidebar.Visible = not minimized
    content.Visible = not minimized

    minimize.Text = minimized and "+" or "−"

    Animate(main, {
        Size = minimized
            and UDim2.new(
                expandedSize.X.Scale,
                expandedSize.X.Offset,
                0, 52
            )
            or expandedSize
    }, 0.25)
end

minimize.Activated:Connect(function()
    window:SetMinimized(not minimized)
end)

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

    heading.TextColor3 = color
    heading.Font = Enum.Font.GothamBold

    local message = Label(
        card,
        config.Text or "",
        UDim2.new(1, -28, 0, 42),
        UDim2.fromOffset(14, 30)
    )

    message.TextWrapped = true
    message.TextColor3 = theme.Muted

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

            Label(
                row,
                name,
                UDim2.new(1, -72, 1, 0),
                UDim2.fromOffset(12, 0)
            )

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
    section.TextColor3 = theme.Muted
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

    track.BackgroundColor3 = theme.Border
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

        option.BackgroundColor3 = theme.Sidebar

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
                    button.BackgroundColor3 = active
                        and theme.Accent
                        or theme.Sidebar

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

        return tab
    end

    return window
end

return Vanta
