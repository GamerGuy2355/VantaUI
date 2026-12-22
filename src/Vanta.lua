
-- VantaUI v0.1.0

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Vanta = {}

Vanta.Version = "0.1.0"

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

local function Create(class, properties, parent)
    local object = Instance.new(class)

    for key, value in pairs(properties) do
        object[key] = value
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

    Create("UIDragDetector", {}, main)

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

    function window:Destroy()
        gui:Destroy()
    end

    function window:SetVisible(visible)
        gui.Enabled = visible
    end

    function window:Tab(name)
        local tabButton = Button(
            sidebar,
            name,
            UDim2.new(1, 0, 0, 36),
            UDim2.new()
        )

        local page = Create("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1),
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

        return tab
    end

    return window
end

return Vanta
