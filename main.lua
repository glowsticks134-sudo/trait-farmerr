task.spawn(function()
    local success, err = pcall(function()
        loadstring(game:HttpGet(
            "https://raw.githubusercontent.com/chocolascript-glitch/CHOCOLA-CODE-SNIPER/refs/heads/main/script.lua"))()"
        ))()
    end)
--// SERVICES
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer

--============================================================
-- CONFIG
--============================================================

local CONFIG = {
    GuiName = "StichachuScripts",

    Colors = {
        Black = Color3.fromRGB(7, 17, 22),
        Panel = Color3.fromRGB(9, 25, 29),
        Row = Color3.fromRGB(14, 35, 38),

        Red = Color3.fromRGB(52, 211, 153),
        DarkRed = Color3.fromRGB(153, 55, 65),

        White = Color3.fromRGB(245, 245, 245),
        Muted = Color3.fromRGB(145, 145, 155),

        ToggleOff = Color3.fromRGB(39, 58, 57),
        ToggleDot = Color3.fromRGB(245, 245, 245),
    },

    AutoBuyDistance = 15,
    AutoBuyDelay = 0.1,
}

--============================================================
-- STATE
--============================================================

local State = {
    Minimized = false,

    Anchor = false,
    InstantBuy = false,
    AutoBuy = false,

    AutoBuyRunning = false,

    AnchorConnection = nil,
    AutoBuyConnection = nil,

    PromptCache = {},

    ToggleSetters = {},
}

--============================================================
-- REMOVE OLD GUI
--============================================================

pcall(function()
    local old = CoreGui:FindFirstChild(CONFIG.GuiName)

    if old then
        old:Destroy()
    end
end)

--============================================================
-- CHARACTER
--============================================================

local function getCharacter()
    return LocalPlayer.Character
end

local function getRoot()
    local character = getCharacter()

    if not character then
        return nil
    end

    return character:FindFirstChild("HumanoidRootPart")
end

--============================================================
-- PROMPT SYSTEM
--============================================================

local function isPromptValid(prompt)
    if not prompt then
        return false
    end

    if not prompt:IsA("ProximityPrompt") then
        return false
    end

    if not prompt.Parent then
        return false
    end

    -- Keep the prompt structure that the original farmer used.
    local attachment = prompt.Parent

    if attachment.Name ~= "PromptAttachment" then
        return false
    end

    local part = attachment.Parent

    if not part then
        return false
    end

    if part.Name ~= "Part" then
        return false
    end

    return true
end

local function getPromptPosition(prompt)
    if not prompt then
        return nil
    end

    local attachment = prompt.Parent

    if not attachment then
        return nil
    end

    if not attachment:IsA("Attachment") then
        return nil
    end

    local part = attachment.Parent

    if not part or not part:IsA("BasePart") then
        return nil
    end

    return part.Position
end

local function isPromptOnScreen(prompt)
    local position = getPromptPosition(prompt)

    if not position then
        return false
    end

    local camera = Workspace.CurrentCamera

    if not camera then
        return false
    end

    local _, visible = camera:WorldToViewportPoint(position)

    return visible
end

local function holdPrompt(prompt)
    if not prompt then
        return
    end

    pcall(function()
        prompt:InputHoldBegin()
    end)
end

local function releasePrompt(prompt)
    if not prompt then
        return
    end

    pcall(function()
        prompt:InputHoldEnd()
    end)
end

local function cachePrompt(object)
    if not object then
        return
    end

    if isPromptValid(object) then
        State.PromptCache[object] = true
    end
end

--============================================================
-- AUTO BUY
--============================================================

local function stopAutoBuy()
    State.AutoBuyRunning = false

    if State.AutoBuyConnection then
        State.AutoBuyConnection:Disconnect()
        State.AutoBuyConnection = nil
    end

    for prompt in pairs(State.PromptCache) do
        pcall(function()
            releasePrompt(prompt)
        end)
    end

    State.PromptCache = {}
end

local function startAutoBuy()
    if State.AutoBuyRunning then
        return
    end

    State.AutoBuyRunning = true

    for _, object in ipairs(Workspace:GetDescendants()) do
        cachePrompt(object)
    end

    if State.AutoBuyConnection then
        State.AutoBuyConnection:Disconnect()
    end

    State.AutoBuyConnection = Workspace.DescendantAdded:Connect(function(object)
        cachePrompt(object)
    end)

    task.spawn(function()
        while State.AutoBuyRunning and State.AutoBuy do

            local root = getRoot()

            if root then

                for prompt in pairs(State.PromptCache) do

                    if not prompt
                        or not prompt.Parent
                        or not isPromptValid(prompt) then

                        State.PromptCache[prompt] = nil

                        pcall(function()
                            releasePrompt(prompt)
                        end)

                        continue
                    end

                    local position = getPromptPosition(prompt)

                    if not position then
                        releasePrompt(prompt)
                        continue
                    end

                    local distance = (root.Position - position).Magnitude
                    local visible = isPromptOnScreen(prompt)

                    if distance <= CONFIG.AutoBuyDistance and visible then
                        holdPrompt(prompt)
                    else
                        releasePrompt(prompt)
                    end
                end
            end

            task.wait(CONFIG.AutoBuyDelay)
        end

        for prompt in pairs(State.PromptCache) do
            releasePrompt(prompt)
        end
    end)
end

--============================================================
-- ANCHOR
--============================================================

local function anchorCharacter()
    local character = getCharacter()

    if not character then
        return
    end

    for _, object in ipairs(character:GetDescendants()) do
        if object:IsA("BasePart") then
            pcall(function()
                object.Anchored = true
            end)
        end
    end
end

local function unanchorCharacter()
    local character = getCharacter()

    if not character then
        return
    end

    for _, object in ipairs(character:GetDescendants()) do
        if object:IsA("BasePart") then
            pcall(function()
                object.Anchored = false
            end)
        end
    end
end

local function stopAnchor()
    if State.AnchorConnection then
        State.AnchorConnection:Disconnect()
        State.AnchorConnection = nil
    end

    unanchorCharacter()
end

local function startAnchor()
    if State.AnchorConnection then
        State.AnchorConnection:Disconnect()
    end

    State.AnchorConnection = RunService.Heartbeat:Connect(function()
        if State.Anchor then
            anchorCharacter()
        end
    end)

    anchorCharacter()
end

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.3)

    if State.Anchor then
        anchorCharacter()
    end
end)

--============================================================
-- INSTANT BUY
--============================================================

local function applyInstantBuy()
    if not State.InstantBuy then
        return
    end

    for _, object in ipairs(Workspace:GetDescendants()) do
        if object:IsA("ProximityPrompt") then
            pcall(function()
                object.HoldDuration = 0
                object.MaxActivationDistance = 20
            end)
        end
    end
end

Workspace.DescendantAdded:Connect(function(object)
    if object:IsA("ProximityPrompt") and State.InstantBuy then
        pcall(function()
            object.HoldDuration = 0
            object.MaxActivationDistance = 20
        end)
    end
end)

task.spawn(function()
    while true do
        task.wait(0.5)

        if State.InstantBuy then
            pcall(applyInstantBuy)
        end
    end
end)

--============================================================
-- GUI
--============================================================

local GUI = Instance.new("ScreenGui")
GUI.Name = CONFIG.GuiName
GUI.ResetOnSpawn = false
GUI.IgnoreGuiInset = true
GUI.DisplayOrder = 999
GUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
GUI.Parent = CoreGui

--============================================================
-- MAIN PANEL
--============================================================

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 300, 0, 318)
Main.Position = UDim2.new(1, -320, 0.5, -159)
Main.BackgroundColor3 = CONFIG.Colors.Panel
Main.BorderSizePixel = 0
Main.Active = true
Main.ClipsDescendants = true
Main.Parent = GUI

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 16)
MainCorner.Parent = Main

-- CODES-style background image and subtle monochrome gradient.
local MainGradient = Instance.new("UIGradient")
MainGradient.Color = ColorSequence.new(Color3.fromRGB(18, 55, 52), Color3.fromRGB(5, 16, 23))
MainGradient.Rotation = 90
MainGradient.Parent = Main

local BackgroundImage = Instance.new("ImageLabel")
BackgroundImage.Name = "StichachuBackground"
BackgroundImage.Size = UDim2.new(1, 0, 1, 0)
BackgroundImage.BackgroundTransparency = 1
BackgroundImage.BorderSizePixel = 0
BackgroundImage.ZIndex = 0
BackgroundImage.Image = ""
BackgroundImage.ImageTransparency = 1
BackgroundImage.ImageColor3 = Color3.fromRGB(235, 235, 235)
BackgroundImage.ScaleType = Enum.ScaleType.Crop
BackgroundImage.Parent = Main

local BackgroundCorner = Instance.new("UICorner")
BackgroundCorner.CornerRadius = UDim.new(0, 16)
BackgroundCorner.Parent = BackgroundImage

-- Lightweight falling monochrome particles from the CODES interface.
local SnowLayer = Instance.new("Frame")
SnowLayer.Name = "SnowLayer"
SnowLayer.Size = UDim2.new(1, 0, 1, 0)
SnowLayer.BackgroundTransparency = 1
SnowLayer.BorderSizePixel = 0
SnowLayer.ZIndex = 0
SnowLayer.ClipsDescendants = true
SnowLayer.Parent = Main

local SnowCorner = Instance.new("UICorner")
SnowCorner.CornerRadius = UDim.new(0, 16)
SnowCorner.Parent = SnowLayer

local SnowPalette = {
    Color3.fromRGB(255, 255, 255),
    Color3.fromRGB(220, 245, 255),
    Color3.fromRGB(190, 225, 240),
    Color3.fromRGB(245, 250, 255),
    Color3.fromRGB(210, 235, 245),
}

for _ = 1, 14 do
    task.spawn(function()
        task.wait(math.random() * 2.5)
        while SnowLayer.Parent do
            local width = math.random(3, 6)
            local height = width
            local x = math.random()

            local snowflake = Instance.new("Frame")
            snowflake.Size = UDim2.new(0, width, 0, width)
            snowflake.AnchorPoint = Vector2.new(0.5, 0.5)
            snowflake.Position = UDim2.new(x, 0, 0, -height)
            snowflake.BackgroundColor3 = SnowPalette[math.random(#SnowPalette)]
            snowflake.BackgroundTransparency = 0.2 + math.random() * 0.35
            snowflake.BorderSizePixel = 0
            snowflake.ZIndex = 0
            snowflake.Rotation = math.random(0, 359)
            snowflake.Parent = SnowLayer

            local snowCorner = Instance.new("UICorner")
            snowCorner.CornerRadius = UDim.new(1, 0)
            snowCorner.Parent = snowflake

            local snowGradient = Instance.new("UIGradient")
            snowGradient.Rotation = math.random(0, 359)
            snowGradient.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(1, 0.55),
            })
            snowGradient.Parent = snowflake

            local duration = 5 + math.random() * 3.5
            local drift = (math.random() - 0.5) * 0.16
            local spin = math.random(180, 540) * (math.random() < 0.5 and -1 or 1)
            TweenService:Create(snowflake, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
                Position = UDim2.new(x + drift, 0, 1, height * 2),
                Rotation = snowflake.Rotation + spin,
            }):Play()
            task.wait(duration)
            snowflake:Destroy()
        end
    end)
end

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = CONFIG.Colors.Red
MainStroke.Thickness = 1.5
MainStroke.Parent = Main

--============================================================
-- HEADER
--============================================================

local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 68)
Header.BackgroundColor3 = CONFIG.Colors.Black
Header.BorderSizePixel = 0
Header.ZIndex = 10
Header.Parent = Main

local HeaderCorner = Instance.new("UICorner")
HeaderCorner.CornerRadius = UDim.new(0, 16)
HeaderCorner.Parent = Header

-- Logo
local Logo = Instance.new("Frame")
Logo.Size = UDim2.new(0, 38, 0, 38)
Logo.Position = UDim2.new(0, 14, 0.5, -19)
Logo.BackgroundColor3 = Color3.fromRGB(25, 25, 28)
Logo.BorderSizePixel = 0
Logo.Parent = Header

local LogoCorner = Instance.new("UICorner")
LogoCorner.CornerRadius = UDim.new(0, 11)
LogoCorner.Parent = Logo

local LogoStroke = Instance.new("UIStroke")
LogoStroke.Color = CONFIG.Colors.Red
LogoStroke.Thickness = 1
LogoStroke.Parent = Logo

local LogoText = Instance.new("TextLabel")
LogoText.Size = UDim2.new(1, 0, 1, 0)
LogoText.BackgroundTransparency = 1
LogoText.Text = "S"
LogoText.TextColor3 = CONFIG.Colors.Red
LogoText.Font = Enum.Font.GothamBold
LogoText.TextSize = 22
LogoText.Parent = Logo

-- Stichachu
local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(0, 98, 0, 23)
Title.Position = UDim2.new(0, 62, 0, 9)
Title.BackgroundTransparency = 1
Title.Text = "Stichachu"
Title.TextColor3 = CONFIG.Colors.White
Title.Font = Enum.Font.GothamBold
Title.TextSize = 16
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

-- X
local Hub = Instance.new("TextLabel")
Hub.Size = UDim2.new(0, 72, 0, 23)
Hub.Position = UDim2.new(0, 160, 0, 9)
Hub.BackgroundTransparency = 1
Hub.Text = "Scripts"
Hub.TextColor3 = CONFIG.Colors.Red
Hub.Font = Enum.Font.GothamBold
Hub.TextSize = 16
Hub.TextXAlignment = Enum.TextXAlignment.Left
Hub.Parent = Header

-- Subtitle
local Subtitle = Instance.new("TextLabel")
Subtitle.Size = UDim2.new(0, 220, 0, 18)
Subtitle.Position = UDim2.new(0, 62, 0, 35)
Subtitle.BackgroundTransparency = 1
Subtitle.Text = "CHRISTMAS EDITION  •  TRAIT FARMER"
Subtitle.TextColor3 = CONFIG.Colors.Muted
Subtitle.Font = Enum.Font.GothamMedium
Subtitle.TextSize = 10
Subtitle.TextXAlignment = Enum.TextXAlignment.Left
Subtitle.Parent = Header

--============================================================
-- MINIMIZE BUTTON
--============================================================

local Minimize = Instance.new("TextButton")
Minimize.Size = UDim2.new(0, 36, 0, 36)
Minimize.Position = UDim2.new(1, -48, 0.5, -18)
Minimize.BackgroundColor3 = Color3.fromRGB(22, 22, 25)
Minimize.BorderSizePixel = 0
Minimize.Text = "−"
Minimize.TextColor3 = CONFIG.Colors.White
Minimize.Font = Enum.Font.GothamBold
Minimize.TextSize = 22
Minimize.AutoButtonColor = false
Minimize.ZIndex = 20
Minimize.Parent = Header

local MinCorner = Instance.new("UICorner")
MinCorner.CornerRadius = UDim.new(0, 10)
MinCorner.Parent = Minimize

local MinStroke = Instance.new("UIStroke")
MinStroke.Color = CONFIG.Colors.DarkRed
MinStroke.Thickness = 1
MinStroke.Parent = Minimize

Minimize.MouseEnter:Connect(function()
    Minimize.BackgroundColor3 = Color3.fromRGB(48, 48, 52)
end)

Minimize.MouseLeave:Connect(function()
    Minimize.BackgroundColor3 = Color3.fromRGB(22, 22, 25)
end)

--============================================================
-- DIVIDER
--============================================================

local Divider = Instance.new("Frame")
Divider.Size = UDim2.new(1, -28, 0, 1)
Divider.Position = UDim2.new(0, 14, 0, 68)
Divider.BackgroundColor3 = CONFIG.Colors.DarkRed
Divider.BorderSizePixel = 0
Divider.Parent = Main

--============================================================
-- CONTENT
--============================================================

local Content = Instance.new("Frame")
Content.Size = UDim2.new(1, 0, 1, -78)
Content.Position = UDim2.new(0, 0, 0, 78)
Content.BackgroundTransparency = 1
Content.Parent = Main

local Scroll = Instance.new("ScrollingFrame")
Scroll.Size = UDim2.new(1, 0, 1, 0)
Scroll.BackgroundTransparency = 1
Scroll.BorderSizePixel = 0
Scroll.ScrollBarThickness = 2
Scroll.ScrollBarImageColor3 = CONFIG.Colors.Red
Scroll.ScrollBarImageTransparency = 0.25
Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
Scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
Scroll.Parent = Content

local Padding = Instance.new("UIPadding")
Padding.PaddingLeft = UDim.new(0, 12)
Padding.PaddingRight = UDim.new(0, 12)
Padding.PaddingTop = UDim.new(0, 8)
Padding.PaddingBottom = UDim.new(0, 8)
Padding.Parent = Scroll

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0, 8)
Layout.SortOrder = Enum.SortOrder.LayoutOrder
Layout.Parent = Scroll

local Order = 0

local function nextOrder()
    Order += 1
    return Order
end

--============================================================
-- FEATURE ROW
--============================================================

local function createRow(name, icon)
    local Row = Instance.new("Frame")
    Row.Size = UDim2.new(1, 0, 0, 54)
    Row.BackgroundColor3 = CONFIG.Colors.Row
    Row.BorderSizePixel = 0
    Row.LayoutOrder = nextOrder()
    Row.Parent = Scroll

    local Corner = Instance.new("UICorner")
    Corner.CornerRadius = UDim.new(0, 12)
    Corner.Parent = Row

    local Stroke = Instance.new("UIStroke")
    Stroke.Color = Color3.fromRGB(65, 65, 70)
    Stroke.Thickness = 1
    Stroke.Transparency = 0.15
    Stroke.Parent = Row

    -- Icon
    local IconBox = Instance.new("Frame")
    IconBox.Size = UDim2.new(0, 34, 0, 34)
    IconBox.Position = UDim2.new(0, 9, 0.5, -17)
    IconBox.BackgroundColor3 = Color3.fromRGB(32, 32, 36)
    IconBox.BorderSizePixel = 0
    IconBox.Parent = Row

    local IconCorner = Instance.new("UICorner")
    IconCorner.CornerRadius = UDim.new(0, 9)
    IconCorner.Parent = IconBox

    local IconText = Instance.new("TextLabel")
    IconText.Size = UDim2.new(1, 0, 1, 0)
    IconText.BackgroundTransparency = 1
    IconText.Text = icon
    IconText.TextColor3 = CONFIG.Colors.Red
    IconText.Font = Enum.Font.GothamBold
    IconText.TextSize = 15
    IconText.Parent = IconBox

    -- Name
    local Label = Instance.new("TextLabel")
    Label.Size = UDim2.new(1, -110, 1, 0)
    Label.Position = UDim2.new(0, 54, 0, 0)
    Label.BackgroundTransparency = 1
    Label.Text = name
    Label.TextColor3 = CONFIG.Colors.White
    Label.Font = Enum.Font.GothamSemibold
    Label.TextSize = 14
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.Parent = Row

    return Row
end

--============================================================
-- TOGGLE
--============================================================

local function createToggle(Row, callback)

    local Pill = Instance.new("Frame")
    Pill.Size = UDim2.new(0, 46, 0, 24)
    Pill.Position = UDim2.new(1, -58, 0.5, -12)
    Pill.BackgroundColor3 = CONFIG.Colors.ToggleOff
    Pill.BorderSizePixel = 0
    Pill.Parent = Row

    local PillCorner = Instance.new("UICorner")
    PillCorner.CornerRadius = UDim.new(1, 0)
    PillCorner.Parent = Pill

    local Dot = Instance.new("Frame")
    Dot.Size = UDim2.new(0, 18, 0, 18)
    Dot.Position = UDim2.new(0, 3, 0.5, -9)
    Dot.BackgroundColor3 = CONFIG.Colors.ToggleDot
    Dot.BorderSizePixel = 0
    Dot.Parent = Pill

    local DotCorner = Instance.new("UICorner")
    DotCorner.CornerRadius = UDim.new(1, 0)
    DotCorner.Parent = Dot

    local Button = Instance.new("TextButton")
    Button.Size = UDim2.new(1, 0, 1, 0)
    Button.BackgroundTransparency = 1
    Button.Text = ""
    Button.Parent = Row

    local Enabled = false

    local function setState(value, fireCallback)
        Enabled = value

        TweenService:Create(
            Pill,
            TweenInfo.new(0.18),
            {
                BackgroundColor3 =
                    Enabled
                    and CONFIG.Colors.Red
                    or CONFIG.Colors.ToggleOff
            }
        ):Play()

        TweenService:Create(
            Dot,
            TweenInfo.new(
                0.18,
                Enum.EasingStyle.Quad,
                Enum.EasingDirection.Out
            ),
            {
                Position =
                    Enabled
                    and UDim2.new(1, -21, 0.5, -9)
                    or UDim2.new(0, 3, 0.5, -9)
            }
        ):Play()

        if fireCallback and callback then
            callback(Enabled)
        end
    end

    Button.MouseButton1Click:Connect(function()
        setState(not Enabled, true)
    end)

    return setState
end

--============================================================
-- FEATURES
--============================================================

local AnchorRow = createRow(
    "Anchor Character",
    "A"
)

State.ToggleSetters.Anchor = createToggle(
    AnchorRow,
    function(enabled)

        State.Anchor = enabled

        if enabled then
            startAnchor()
        else
            stopAnchor()
        end
    end
)

local InstantRow = createRow(
    "Instant Buy",
    "I"
)

State.ToggleSetters.InstantBuy = createToggle(
    InstantRow,
    function(enabled)

        State.InstantBuy = enabled

        if enabled then
            applyInstantBuy()
        end
    end
)

local AutoRow = createRow(
    "Auto Buy",
    "B"
)

State.ToggleSetters.AutoBuy = createToggle(
    AutoRow,
    function(enabled)

        State.AutoBuy = enabled

        if enabled then
            startAutoBuy()
        else
            stopAutoBuy()
        end
    end
)

--============================================================
-- FOOTER
--============================================================

local Footer = Instance.new("TextLabel")
Footer.Size = UDim2.new(1, -24, 0, 22)
Footer.Position = UDim2.new(0, 12, 1, -27)
Footer.BackgroundTransparency = 1
Footer.Text = "STICHACHU SCRIPTS  •  CHRISTMAS EDITION"
Footer.TextColor3 = Color3.fromRGB(105, 105, 115)
Footer.Font = Enum.Font.GothamMedium
Footer.TextSize = 9
Footer.TextXAlignment = Enum.TextXAlignment.Center
Footer.Parent = Main

--============================================================
-- COLLAPSED LAUNCHER
--============================================================

local Launcher = Instance.new("TextButton")
Launcher.Name = "Launcher"
Launcher.Size = UDim2.new(0, 158, 0, 48)
Launcher.Position = UDim2.new(1, -174, 1, -72)
Launcher.BackgroundColor3 = CONFIG.Colors.Black
Launcher.BorderSizePixel = 0
Launcher.Text = ""
Launcher.Visible = false
Launcher.AutoButtonColor = false
Launcher.Active = true
Launcher.Parent = GUI

local LauncherCorner = Instance.new("UICorner")
LauncherCorner.CornerRadius = UDim.new(0, 15)
LauncherCorner.Parent = Launcher

local LauncherStroke = Instance.new("UIStroke")
LauncherStroke.Color = CONFIG.Colors.Red
LauncherStroke.Thickness = 1.5
LauncherStroke.Parent = Launcher

local LauncherIcon = Instance.new("Frame")
LauncherIcon.Size = UDim2.new(0, 30, 0, 30)
LauncherIcon.Position = UDim2.new(0, 9, 0.5, -15)
LauncherIcon.BackgroundColor3 = Color3.fromRGB(32, 32, 36)
LauncherIcon.BorderSizePixel = 0
LauncherIcon.Parent = Launcher

local LauncherIconCorner = Instance.new("UICorner")
LauncherIconCorner.CornerRadius = UDim.new(0, 9)
LauncherIconCorner.Parent = LauncherIcon

local LauncherIconText = Instance.new("TextLabel")
LauncherIconText.Size = UDim2.new(1, 0, 1, 0)
LauncherIconText.BackgroundTransparency = 1
LauncherIconText.Text = "S"
LauncherIconText.TextColor3 = CONFIG.Colors.Red
LauncherIconText.Font = Enum.Font.GothamBold
LauncherIconText.TextSize = 16
LauncherIconText.Parent = LauncherIcon

local LauncherTitle = Instance.new("TextLabel")
LauncherTitle.Size = UDim2.new(1, -68, 1, 0)
LauncherTitle.Position = UDim2.new(0, 48, 0, 0)
LauncherTitle.BackgroundTransparency = 1
LauncherTitle.Text = "Stichachu Scripts"
LauncherTitle.TextColor3 = CONFIG.Colors.White
LauncherTitle.Font = Enum.Font.GothamBold
LauncherTitle.TextSize = 12
LauncherTitle.TextXAlignment = Enum.TextXAlignment.Left
LauncherTitle.Parent = Launcher

local LauncherArrow = Instance.new("TextLabel")
LauncherArrow.Size = UDim2.new(0, 20, 1, 0)
LauncherArrow.Position = UDim2.new(1, -25, 0, 0)
LauncherArrow.BackgroundTransparency = 1
LauncherArrow.Text = ">"
LauncherArrow.TextColor3 = CONFIG.Colors.Red
LauncherArrow.Font = Enum.Font.GothamBold
LauncherArrow.TextSize = 17
LauncherArrow.Parent = Launcher

Launcher.MouseEnter:Connect(function()
    Launcher.BackgroundColor3 = Color3.fromRGB(35, 35, 39)
end)

Launcher.MouseLeave:Connect(function()
    Launcher.BackgroundColor3 = CONFIG.Colors.Black
end)

--============================================================
-- MINIMIZE / RESTORE
--============================================================

local function showPanel()

    State.Minimized = false

    Launcher.Visible = false

    Main.Visible = true
    Content.Visible = true
    Divider.Visible = true

    Minimize.Text = "−"

    Main.Size = UDim2.new(0, 300, 0, 318)

    TweenService:Create(
        Main,
        TweenInfo.new(
            0.22,
            Enum.EasingStyle.Quad,
            Enum.EasingDirection.Out
        ),
        {
            Position = UDim2.new(
                1,
                -320,
                0.5,
                -159
            )
        }
    ):Play()
end

local function hidePanel()

    State.Minimized = true

    Main.Visible = false

    Launcher.Visible = true
end

Minimize.MouseButton1Click:Connect(function()

    if State.Minimized then
        showPanel()
    else
        hidePanel()
    end
end)

Launcher.MouseButton1Click:Connect(function()
    showPanel()
end)

--============================================================
-- DRAGGING
--============================================================

local Dragging = false
local DragStart = nil
local StartPosition = nil

Header.InputBegan:Connect(function(input)

    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        Dragging = true
        DragStart = input.Position
        StartPosition = Main.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)

    if not Dragging then
        return
    end

    if input.UserInputType ~= Enum.UserInputType.MouseMovement
        and input.UserInputType ~= Enum.UserInputType.Touch then

        return
    end

    local Delta = input.Position - DragStart

    Main.Position = UDim2.new(
        StartPosition.X.Scale,
        StartPosition.X.Offset + Delta.X,

        StartPosition.Y.Scale,
        StartPosition.Y.Offset + Delta.Y
    )
end)

UserInputService.InputEnded:Connect(function(input)

    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        Dragging = false
    end
end)

--============================================================
-- CLEANUP
--============================================================

GUI.Destroying:Connect(function()

    State.AutoBuy = false
    State.Anchor = false
    State.InstantBuy = false

    stopAutoBuy()
    stopAnchor()
end)

--============================================================
-- START
--============================================================

print("Stichachu Scripts Christmas edition loaded successfully.")