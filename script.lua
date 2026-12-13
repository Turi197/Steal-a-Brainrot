-- CoderScripts Hub | Murder Mystery 2
-- UI Style: Material 3 / Material You (Dark AMOLED) with Fluid M3 Animations, Expand/Shrink Resize & Full Unload

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- Configuration & State
local Config = {
    Combat = {
        SilentAimEnabled = false,
        SilentAimFov = 140,
        SilentAimHitPart = "HumanoidRootPart",
        AimAssistEnabled = false,
        AimAssistFov = 120,
        AimAssistSmoothness = 0.25,
        TriggerBotEnabled = false,
        TriggerBotDelay = 0.04,
        TargetMurdererOnly = false
    },
    Visuals = {
        EspEnabled = false,
        EspRoles = true,
        EspGunDrop = true,
        SpinBotEnabled = false,
        SpinSpeed = 28
    },
    Player = {
        AutoGunPickup = false,
        WallHopEnabled = false,
        SpeedEnabled = false,
        WalkSpeed = 24,
        JumpEnabled = false,
        JumpPower = 65
    }
}

-- Window Size Constraints (Expand & Shrink)
local WindowLimits = {
    DefaultWidth = 540,
    DefaultHeight = 380,
    MinWidth = 340,
    MinHeight = 220,
    MaxWidth = 960,
    MaxHeight = 720
}

-- Material 3 Dark Theme Palette
local Theme = {
    Background = Color3.fromRGB(10, 10, 12),
    SurfaceContainer = Color3.fromRGB(22, 22, 26),
    SurfaceHigh = Color3.fromRGB(34, 34, 40),
    Primary = Color3.fromRGB(208, 188, 255),
    OnPrimary = Color3.fromRGB(56, 30, 114),
    SecondaryContainer = Color3.fromRGB(74, 68, 88),
    CloseBg = Color3.fromRGB(58, 24, 28),
    CloseHover = Color3.fromRGB(92, 32, 38),
    CloseText = Color3.fromRGB(255, 180, 171),
    TextPrimary = Color3.fromRGB(230, 225, 229),
    TextSecondary = Color3.fromRGB(147, 143, 153),
    Outline = Color3.fromRGB(73, 69, 79),
    Roles = {
        Murderer = Color3.fromRGB(239, 83, 80),
        Sheriff = Color3.fromRGB(66, 165, 245),
        Innocent = Color3.fromRGB(102, 187, 106),
        Gun = Color3.fromRGB(255, 213, 79)
    }
}

-- Material 3 Motion Curves
local Motion = {
    Expressive = TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
    Decelerate = TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
    Accelerate = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
    Snap = TweenInfo.new(0.14, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
    TabSlide = TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
}

local function PlayTween(obj, info, props)
    if not obj or not obj.Parent then return nil end
    local tween = TweenService:Create(obj, info, props)
    tween:Play()
    return tween
end

-- Safe Parent Resolver
local function GetGuiParent()
    if gethui then
        local ok, res = pcall(gethui)
        if ok and res then return res end
    end
    local okCore, core = pcall(function() return CoreGui end)
    if okCore and core then return core end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local GuiParent = GetGuiParent()
if GuiParent:FindFirstChild("CoderScripts_MM2") then
    GuiParent:FindFirstChild("CoderScripts_MM2"):Destroy()
end
if GuiParent:FindFirstChild("CoderScripts_MM2_ESP") then
    GuiParent:FindFirstChild("CoderScripts_MM2_ESP"):Destroy()
end

-- Create ScreenGui
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "CoderScripts_MM2"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.IgnoreGuiInset = true
pcall(function() ScreenGui.Parent = GuiParent end)
if not ScreenGui.Parent then
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

-- Lifecycle & Cleanup Registry
local Connections = {}
local ScriptClosed = false
local ActiveEspObjects = {}
local SilentAimTargetPart = nil

local function TrackConnection(conn)
    table.insert(Connections, conn)
    return conn
end

TrackConnection(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    if Workspace.CurrentCamera then
        Camera = Workspace.CurrentCamera
    end
end))

local function DestroyEspEntry(target)
    local entry = ActiveEspObjects[target]
    if not entry then return end
    if entry.Highlight then pcall(function() entry.Highlight:Destroy() end) end
    if entry.Billboard then pcall(function() entry.Billboard:Destroy() end) end
    ActiveEspObjects[target] = nil
end

local function ClearAllEsp()
    for target in pairs(ActiveEspObjects) do
        DestroyEspEntry(target)
    end
end

local function RestoreMovement()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function()
            hum.WalkSpeed = 16
            hum.JumpPower = 50
            hum.AutoRotate = true
        end)
    end
end

-- Keybind System State
local HoveredFeature = nil
local BindingTarget = nil
local KeybindCallbacks = {}

-- Main Window (Material 3 Card)
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, WindowLimits.DefaultWidth, 0, WindowLimits.DefaultHeight)
MainFrame.Position = UDim2.new(0.5, -WindowLimits.DefaultWidth * 0.5, 0.5, -WindowLimits.DefaultHeight * 0.5)
MainFrame.BackgroundColor3 = Theme.Background
MainFrame.BackgroundTransparency = 0
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Active = true
MainFrame.Parent = ScreenGui

local MainScale = Instance.new("UIScale")
MainScale.Scale = 0.92
MainScale.Parent = MainFrame

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 24)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Theme.Outline
MainStroke.Thickness = 1
MainStroke.Transparency = 0.5
MainStroke.Parent = MainFrame

local isResizing = false

-- Smooth Window Dragging
local isDraggingWindow = false
local dragStartPos = Vector2.zero
local windowStartPos = UDim2.new()

-- Full Unload Function (Close Button)
local function CloseScriptCompletely()
    if ScriptClosed then return end
    ScriptClosed = true
    isResizing = false
    isDraggingWindow = false
    SilentAimTargetPart = nil

    Config.Combat.SilentAimEnabled = false
    Config.Combat.AimAssistEnabled = false
    Config.Combat.TriggerBotEnabled = false
    Config.Visuals.EspEnabled = false
    Config.Visuals.SpinBotEnabled = false
    Config.Player.AutoGunPickup = false
    Config.Player.WallHopEnabled = false
    Config.Player.SpeedEnabled = false
    Config.Player.JumpEnabled = false

    HoveredFeature = nil
    BindingTarget = nil
    table.clear(KeybindCallbacks)

    for _, conn in ipairs(Connections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(Connections)

    ClearAllEsp()
    RestoreMovement()

    local espFolder = GuiParent:FindFirstChild("CoderScripts_MM2_ESP")
    if espFolder then pcall(function() espFolder:Destroy() end) end

    PlayTween(MainScale, Motion.Accelerate, { Scale = 0.88 })
    PlayTween(MainStroke, Motion.Accelerate, { Transparency = 1 })
    local closeTween = PlayTween(MainFrame, Motion.Accelerate, {
        Position = UDim2.new(MainFrame.Position.X.Scale, MainFrame.Position.X.Offset, MainFrame.Position.Y.Scale, MainFrame.Position.Y.Offset + 22),
        BackgroundTransparency = 1
    })

    if closeTween then
        closeTween.Completed:Connect(function()
            if ScreenGui and ScreenGui.Parent then ScreenGui:Destroy() end
        end)
    elseif ScreenGui and ScreenGui.Parent then
        ScreenGui:Destroy()
    end
end

-- Window Open / Close Animation Controller (RightShift)
local isGuiOpen = true
local isAnimatingGui = false

local function SetGuiVisible(visible)
    if ScriptClosed or isAnimatingGui or isGuiOpen == visible then return end
    isAnimatingGui = true
    isGuiOpen = visible

    local curX = MainFrame.Position.X.Offset
    local curY = MainFrame.Position.Y.Offset

    if visible then
        MainFrame.Visible = true
        MainFrame.Position = UDim2.new(0.5, curX, 0.5, curY + 24)
        MainScale.Scale = 0.90
        MainStroke.Transparency = 1
        PlayTween(MainScale, Motion.Expressive, { Scale = 1 })
        PlayTween(MainFrame, Motion.Expressive, { Position = UDim2.new(0.5, curX, 0.5, curY) })
        local t = PlayTween(MainStroke, Motion.Decelerate, { Transparency = 0.5 })
        if t then
            t.Completed:Connect(function() isAnimatingGui = false end)
        else
            isAnimatingGui = false
        end
    else
        PlayTween(MainScale, Motion.Accelerate, { Scale = 0.92 })
        PlayTween(MainStroke, Motion.Accelerate, { Transparency = 1 })
        local t = PlayTween(MainFrame, Motion.Accelerate, { Position = UDim2.new(0.5, curX, 0.5, curY + 18) })
        if t then
            t.Completed:Connect(function()
                if not isGuiOpen and not ScriptClosed then
                    MainFrame.Visible = false
                end
                isAnimatingGui = false
            end)
        else
            MainFrame.Visible = false
            isAnimatingGui = false
        end
    end
end

-- Initial Entrance Animation
task.defer(function()
    if ScriptClosed then return end
    local baseX = -WindowLimits.DefaultWidth * 0.5
    local baseY = -WindowLimits.DefaultHeight * 0.5
    MainFrame.Position = UDim2.new(0.5, baseX, 0.5, baseY + 26)
    PlayTween(MainScale, Motion.Expressive, { Scale = 1 })
    PlayTween(MainFrame, Motion.Expressive, { Position = UDim2.new(0.5, baseX, 0.5, baseY) })
end)

-- Top App Bar
local TopBar = Instance.new("Frame")
TopBar.Name = "TopBar"
TopBar.Size = UDim2.new(1, 0, 0, 52)
TopBar.BackgroundTransparency = 1
TopBar.Parent = MainFrame

TopBar.InputBegan:Connect(function(input)
    if ScriptClosed or isResizing then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        isDraggingWindow = true
        dragStartPos = Vector2.new(input.Position.X, input.Position.Y)
        windowStartPos = MainFrame.Position
    end
end)

-- Top-Left Close Button
local CloseBtn = Instance.new("TextButton")
CloseBtn.Name = "CloseButton"
CloseBtn.Size = UDim2.new(0, 74, 0, 30)
CloseBtn.Position = UDim2.new(0, 18, 0.5, -15)
CloseBtn.BackgroundColor3 = Theme.CloseBg
CloseBtn.Text = "Close"
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 12
CloseBtn.TextColor3 = Theme.CloseText
CloseBtn.AutoButtonColor = false
CloseBtn.ZIndex = 5
CloseBtn.Parent = TopBar

local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(1, 0)
CloseCorner.Parent = CloseBtn

local CloseScale = Instance.new("UIScale")
CloseScale.Scale = 1
CloseScale.Parent = CloseBtn

CloseBtn.MouseEnter:Connect(function()
    PlayTween(CloseBtn, Motion.Snap, { BackgroundColor3 = Theme.CloseHover })
    PlayTween(CloseScale, Motion.Snap, { Scale = 1.04 })
end)

CloseBtn.MouseLeave:Connect(function()
    PlayTween(CloseBtn, Motion.Snap, { BackgroundColor3 = Theme.CloseBg })
    PlayTween(CloseScale, Motion.Snap, { Scale = 1.0 })
end)

CloseBtn.MouseButton1Click:Connect(function()
    PlayTween(CloseScale, Motion.Snap, { Scale = 0.94 })
    CloseScriptCompletely()
end)

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Text = "CoderScripts"
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 20
TitleLabel.TextColor3 = Theme.TextPrimary
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Position = UDim2.new(0, 102, 0, 0)
TitleLabel.Size = UDim2.new(0.45, 0, 1, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Parent = TopBar

local SubTitleLabel = Instance.new("TextLabel")
SubTitleLabel.Text = "Murder Mystery 2 • RightShift"
SubTitleLabel.Font = Enum.Font.Gotham
SubTitleLabel.TextSize = 12
SubTitleLabel.TextColor3 = Theme.TextSecondary
SubTitleLabel.TextXAlignment = Enum.TextXAlignment.Right
SubTitleLabel.Position = UDim2.new(0.5, -18, 0, 0)
SubTitleLabel.Size = UDim2.new(0.5, 0, 1, 0)
SubTitleLabel.BackgroundTransparency = 1
SubTitleLabel.Parent = TopBar

-- Content Container
local PagesContainer = Instance.new("Frame")
PagesContainer.Name = "PagesContainer"
PagesContainer.Position = UDim2.new(0, 16, 0, 56)
PagesContainer.Size = UDim2.new(1, -32, 1, -132)
PagesContainer.BackgroundTransparency = 1
PagesContainer.ClipsDescendants = true
PagesContainer.Parent = MainFrame

-- Material 3 Navigation Bar (Bottom)
local NavBar = Instance.new("Frame")
NavBar.Name = "NavBar"
NavBar.Position = UDim2.new(0, 16, 1, -68)
NavBar.Size = UDim2.new(1, -32, 0, 56)
NavBar.BackgroundColor3 = Theme.SurfaceContainer
NavBar.BorderSizePixel = 0
NavBar.Parent = MainFrame

local NavCorner = Instance.new("UICorner")
NavCorner.CornerRadius = UDim.new(0, 28)
NavCorner.Parent = NavBar

local NavLayout = Instance.new("UIListLayout")
NavLayout.FillDirection = Enum.FillDirection.Horizontal
NavLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
NavLayout.VerticalAlignment = Enum.VerticalAlignment.Center
NavLayout.Padding = UDim.new(0, 10)
NavLayout.Parent = NavBar

-- Resize Grip Handle (Bottom-Right Corner, Expand & Shrink)
local ResizeGrip = Instance.new("TextButton")
ResizeGrip.Name = "ResizeGrip"
ResizeGrip.Size = UDim2.new(0, 24, 0, 24)
ResizeGrip.Position = UDim2.new(1, -26, 1, -26)
ResizeGrip.BackgroundColor3 = Theme.SurfaceHigh
ResizeGrip.BackgroundTransparency = 0.2
ResizeGrip.Text = "⤡"
ResizeGrip.Font = Enum.Font.GothamBold
ResizeGrip.TextSize = 13
ResizeGrip.TextColor3 = Theme.TextSecondary
ResizeGrip.AutoButtonColor = false
ResizeGrip.ZIndex = 10
ResizeGrip.Parent = MainFrame

local ResizeCorner = Instance.new("UICorner")
ResizeCorner.CornerRadius = UDim.new(0, 8)
ResizeCorner.Parent = ResizeGrip

local ResizeScale = Instance.new("UIScale")
ResizeScale.Scale = 1
ResizeScale.Parent = ResizeGrip

local resizeStartMouse = Vector2.zero
local resizeStartSize = Vector2.zero

local function ApplyWindowSizeSmooth(targetW, targetH)
    local clampedW = math.clamp(targetW, WindowLimits.MinWidth, WindowLimits.MaxWidth)
    local clampedH = math.clamp(targetH, WindowLimits.MinHeight, WindowLimits.MaxHeight)
    PlayTween(MainFrame, Motion.Decelerate, {
        Size = UDim2.new(0, clampedW, 0, clampedH)
    })
end

ResizeGrip.MouseEnter:Connect(function()
    if ScriptClosed then return end
    PlayTween(ResizeGrip, Motion.Snap, { BackgroundColor3 = Theme.SecondaryContainer, TextColor3 = Theme.Primary, BackgroundTransparency = 0 })
    PlayTween(ResizeScale, Motion.Snap, { Scale = 1.08 })
end)

ResizeGrip.MouseLeave:Connect(function()
    if ScriptClosed or isResizing then return end
    PlayTween(ResizeGrip, Motion.Snap, { BackgroundColor3 = Theme.SurfaceHigh, TextColor3 = Theme.TextSecondary, BackgroundTransparency = 0.2 })
    PlayTween(ResizeScale, Motion.Snap, { Scale = 1.0 })
end)

local lastGripClick = 0
ResizeGrip.InputBegan:Connect(function(input)
    if ScriptClosed then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        local now = os.clock()
        if now - lastGripClick <= 0.28 then
            lastGripClick = 0
            local curSize = MainFrame.AbsoluteSize
            if curSize.X <= WindowLimits.MinWidth + 20 or curSize.Y <= WindowLimits.MinHeight + 20 then
                ApplyWindowSizeSmooth(WindowLimits.DefaultWidth, WindowLimits.DefaultHeight)
            else
                ApplyWindowSizeSmooth(WindowLimits.MinWidth, WindowLimits.MinHeight)
            end
            return
        end
        lastGripClick = now

        isResizing = true
        isDraggingWindow = false
        resizeStartMouse = Vector2.new(input.Position.X, input.Position.Y)
        resizeStartSize = MainFrame.AbsoluteSize
        PlayTween(ResizeGrip, Motion.Snap, { BackgroundColor3 = Theme.SecondaryContainer, TextColor3 = Theme.Primary, BackgroundTransparency = 0 })
    end
end)

TrackConnection(UserInputService.InputChanged:Connect(function(input)
    if ScriptClosed then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement then
        if isResizing then
            local delta = Vector2.new(input.Position.X, input.Position.Y) - resizeStartMouse
            local newW = math.clamp(resizeStartSize.X + delta.X, WindowLimits.MinWidth, WindowLimits.MaxWidth)
            local newH = math.clamp(resizeStartSize.Y + delta.Y, WindowLimits.MinHeight, WindowLimits.MaxHeight)
            MainFrame.Size = UDim2.new(0, newW, 0, newH)
        elseif isDraggingWindow then
            local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStartPos
            MainFrame.Position = UDim2.new(
                windowStartPos.X.Scale,
                windowStartPos.X.Offset + delta.X,
                windowStartPos.Y.Scale,
                windowStartPos.Y.Offset + delta.Y
            )
        end
    end
end))

TrackConnection(UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        if isDraggingWindow then
            isDraggingWindow = false
        end
        if isResizing then
            isResizing = false
            if not ScriptClosed then
                PlayTween(ResizeGrip, Motion.Snap, { BackgroundColor3 = Theme.SurfaceHigh, TextColor3 = Theme.TextSecondary, BackgroundTransparency = 0.2 })
                PlayTween(ResizeScale, Motion.Snap, { Scale = 1.0 })
            end
        end
    end
end))

-- UI Helper Functions
local Pages = {}
local NavButtons = {}
local NavScales = {}
local ActiveTabName = nil
local TabOrder = { "Combat", "Visuals", "Player" }

local function GetTabIndex(name)
    for idx, tab in ipairs(TabOrder) do
        if tab == name then return idx end
    end
    return 1
end

local function CreatePage(name)
    local page = Instance.new("ScrollingFrame")
    page.Name = name .. "Page"
    page.Size = UDim2.new(1, 0, 1, 0)
    page.Position = UDim2.new(0, 0, 0, 0)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 3
    page.ScrollBarImageColor3 = Theme.Primary
    page.Visible = false
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Parent = PagesContainer

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 10)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = page

    Pages[name] = page
    return page
end

local function AnimateCardsEntrance(page)
    local index = 0
    for _, child in ipairs(page:GetChildren()) do
        if child:IsA("Frame") then
            index += 1
            local scale = child:FindFirstChildOfClass("UIScale")
            local targetPos = child:GetAttribute("BasePos")
            if scale and targetPos then
                scale.Scale = 0.96
                child.Position = UDim2.new(targetPos.X.Scale, targetPos.X.Offset, targetPos.Y.Scale, targetPos.Y.Offset + 8)
                task.delay((index - 1) * 0.03, function()
                    if not ScriptClosed and page.Visible and child.Parent then
                        PlayTween(scale, Motion.Decelerate, { Scale = 1 })
                        PlayTween(child, Motion.Decelerate, { Position = targetPos })
                    end
                end)
            end
        end
    end
end

local function SwitchTab(targetName)
    if ScriptClosed or ActiveTabName == targetName then return end
    local prevName = ActiveTabName
    local direction = (GetTabIndex(targetName) >= GetTabIndex(prevName or "Combat")) and 1 or -1
    ActiveTabName = targetName

    for tabName, btn in pairs(NavButtons) do
        local isSelected = (tabName == targetName)
        PlayTween(btn, Motion.Decelerate, {
            BackgroundColor3 = isSelected and Theme.SecondaryContainer or Theme.SurfaceContainer,
            TextColor3 = isSelected and Theme.Primary or Theme.TextSecondary
        })
        if NavScales[tabName] then
            PlayTween(NavScales[tabName], Motion.Snap, { Scale = isSelected and 1.03 or 1.0 })
        end
    end

    local nextPage = Pages[targetName]
    local prevPage = prevName and Pages[prevName]

    if prevPage and prevPage ~= nextPage then
        PlayTween(prevPage, Motion.Accelerate, { Position = UDim2.new(-direction * 0.14, 0, 0, 0) })
        task.delay(0.16, function()
            if not ScriptClosed and ActiveTabName ~= prevName and prevPage.Parent then
                prevPage.Visible = false
                prevPage.Position = UDim2.new(0, 0, 0, 0)
            end
        end)
    end

    if nextPage then
        nextPage.Position = UDim2.new(direction * 0.18, 0, 0, 0)
        nextPage.Visible = true
        PlayTween(nextPage, Motion.TabSlide, { Position = UDim2.new(0, 0, 0, 0) })
        AnimateCardsEntrance(nextPage)
    end
end

local function CreateNavTab(name, isDefault)
    local btn = Instance.new("TextButton")
    btn.Name = name .. "Tab"
    btn.Size = UDim2.new(0.31, 0, 0, 38)
    btn.BackgroundColor3 = isDefault and Theme.SecondaryContainer or Theme.SurfaceContainer
    btn.Text = name
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 14
    btn.TextColor3 = isDefault and Theme.Primary or Theme.TextSecondary
    btn.AutoButtonColor = false
    btn.Parent = NavBar

    local btnScale = Instance.new("UIScale")
    btnScale.Scale = isDefault and 1.03 or 1.0
    btnScale.Parent = btn
    NavScales[name] = btnScale

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = btn

    NavButtons[name] = btn

    btn.MouseEnter:Connect(function()
        if ScriptClosed or ActiveTabName == name then return end
        PlayTween(btn, Motion.Snap, { BackgroundColor3 = Theme.SurfaceHigh })
        PlayTween(btnScale, Motion.Snap, { Scale = 1.02 })
    end)

    btn.MouseLeave:Connect(function()
        if ScriptClosed then return end
        local isSelected = (ActiveTabName == name)
        PlayTween(btn, Motion.Snap, {
            BackgroundColor3 = isSelected and Theme.SecondaryContainer or Theme.SurfaceContainer
        })
        PlayTween(btnScale, Motion.Snap, { Scale = isSelected and 1.03 or 1.0 })
    end)

    btn.MouseButton1Click:Connect(function()
        if ScriptClosed then return end
        PlayTween(btnScale, Motion.Snap, { Scale = 0.96 })
        task.delay(0.08, function()
            if ScriptClosed then return end
            local isSelected = (ActiveTabName == name)
            PlayTween(btnScale, Motion.Snap, { Scale = isSelected and 1.03 or 1.0 })
        end)
        SwitchTab(name)
    end)

    if isDefault then
        ActiveTabName = name
        Pages[name].Visible = true
    end
end

-- Component: Material 3 Toggle Card with Middle-Click Keybind & Spring Switch
local function AddToggle(page, id, title, desc, defaultState, callback)
    local card = Instance.new("Frame")
    card.Name = id
    card.Size = UDim2.new(1, 0, 0, 62)
    card.Position = UDim2.new(0, 0, 0, 0)
    card:SetAttribute("BasePos", card.Position)
    card.BackgroundColor3 = Theme.SurfaceContainer
    card.BorderSizePixel = 0
    card.Parent = page

    local cardScale = Instance.new("UIScale")
    cardScale.Scale = 1
    cardScale.Parent = card

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 16)
    corner.Parent = card

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Text = title
    titleLbl.Font = Enum.Font.GothamSemibold
    titleLbl.TextSize = 15
    titleLbl.TextColor3 = Theme.TextPrimary
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.Position = UDim2.new(0, 16, 0, 10)
    titleLbl.Size = UDim2.new(0.65, 0, 0, 20)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Parent = card

    local descLbl = Instance.new("TextLabel")
    descLbl.Text = desc
    descLbl.Font = Enum.Font.Gotham
    descLbl.TextSize = 12
    descLbl.TextColor3 = Theme.TextSecondary
    descLbl.TextXAlignment = Enum.TextXAlignment.Left
    descLbl.Position = UDim2.new(0, 16, 0, 32)
    descLbl.Size = UDim2.new(0.65, 0, 0, 18)
    descLbl.BackgroundTransparency = 1
    descLbl.Parent = card

    local bindBadge = Instance.new("TextLabel")
    bindBadge.Name = "BindBadge"
    bindBadge.Text = "[MMB to Bind]"
    bindBadge.Font = Enum.Font.GothamMedium
    bindBadge.TextSize = 11
    bindBadge.TextColor3 = Theme.TextSecondary
    bindBadge.TextXAlignment = Enum.TextXAlignment.Right
    bindBadge.Position = UDim2.new(1, -175, 0.5, -10)
    bindBadge.Size = UDim2.new(0, 100, 0, 20)
    bindBadge.BackgroundTransparency = 1
    bindBadge.Parent = card

    local switchBg = Instance.new("TextButton")
    switchBg.Text = ""
    switchBg.AutoButtonColor = false
    switchBg.Size = UDim2.new(0, 50, 0, 28)
    switchBg.Position = UDim2.new(1, -66, 0.5, -14)
    switchBg.BackgroundColor3 = defaultState and Theme.Primary or Theme.SurfaceHigh
    switchBg.Parent = card

    local switchScale = Instance.new("UIScale")
    switchScale.Scale = 1
    switchScale.Parent = switchBg

    local switchCorner = Instance.new("UICorner")
    switchCorner.CornerRadius = UDim.new(1, 0)
    switchCorner.Parent = switchBg

    local switchStroke = Instance.new("UIStroke")
    switchStroke.Color = Theme.Outline
    switchStroke.Thickness = defaultState and 0 or 1.5
    switchStroke.Parent = switchBg

    local knob = Instance.new("Frame")
    knob.Size = defaultState and UDim2.new(0, 20, 0, 20) or UDim2.new(0, 14, 0, 14)
    knob.Position = defaultState and UDim2.new(1, -24, 0.5, -10) or UDim2.new(0, 6, 0.5, -7)
    knob.BackgroundColor3 = defaultState and Theme.OnPrimary or Theme.TextSecondary
    knob.Parent = switchBg

    local knobCorner = Instance.new("UICorner")
    knobCorner.CornerRadius = UDim.new(1, 0)
    knobCorner.Parent = knob

    local state = defaultState

    local function SetState(newState)
        if ScriptClosed then return end
        state = newState
        PlayTween(switchBg, Motion.Decelerate, {
            BackgroundColor3 = state and Theme.Primary or Theme.SurfaceHigh
        })
        PlayTween(knob, Motion.Expressive, {
            Size = state and UDim2.new(0, 20, 0, 20) or UDim2.new(0, 14, 0, 14),
            Position = state and UDim2.new(1, -24, 0.5, -10) or UDim2.new(0, 6, 0.5, -7),
            BackgroundColor3 = state and Theme.OnPrimary or Theme.TextSecondary
        })
        PlayTween(switchScale, Motion.Snap, { Scale = 1.08 })
        task.delay(0.1, function()
            if not ScriptClosed then
                PlayTween(switchScale, Motion.Snap, { Scale = 1.0 })
            end
        end)
        switchStroke.Thickness = state and 0 or 1.5
        callback(state)
    end

    switchBg.MouseButton1Click:Connect(function()
        SetState(not state)
    end)

    card.MouseEnter:Connect(function()
        if ScriptClosed then return end
        HoveredFeature = {
            Id = id,
            Badge = bindBadge,
            Toggle = function() SetState(not state) end
        }
        PlayTween(card, Motion.Snap, { BackgroundColor3 = Theme.SurfaceHigh })
        PlayTween(cardScale, Motion.Snap, { Scale = 1.01 })
    end)

    card.MouseLeave:Connect(function()
        if ScriptClosed then return end
        if HoveredFeature and HoveredFeature.Id == id then
            HoveredFeature = nil
        end
        PlayTween(card, Motion.Snap, { BackgroundColor3 = Theme.SurfaceContainer })
        PlayTween(cardScale, Motion.Snap, { Scale = 1.0 })
    end)

    return SetState
end

-- Component: Material 3 Slider Card with Smooth Track & Thumb Animation
local function AddSlider(page, title, minVal, maxVal, defaultVal, callback)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 66)
    card.Position = UDim2.new(0, 0, 0, 0)
    card:SetAttribute("BasePos", card.Position)
    card.BackgroundColor3 = Theme.SurfaceContainer
    card.BorderSizePixel = 0
    card.Parent = page

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 16)
    corner.Parent = card

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Text = title
    titleLbl.Font = Enum.Font.GothamSemibold
    titleLbl.TextSize = 14
    titleLbl.TextColor3 = Theme.TextPrimary
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.Position = UDim2.new(0, 16, 0, 10)
    titleLbl.Size = UDim2.new(0.65, 0, 0, 20)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Parent = card

    local valLbl = Instance.new("TextLabel")
    valLbl.Text = tostring(defaultVal)
    valLbl.Font = Enum.Font.GothamBold
    valLbl.TextSize = 14
    valLbl.TextColor3 = Theme.Primary
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.Position = UDim2.new(1, -76, 0, 10)
    valLbl.Size = UDim2.new(0, 60, 0, 20)
    valLbl.BackgroundTransparency = 1
    valLbl.Parent = card

    local track = Instance.new("TextButton")
    track.Text = ""
    track.AutoButtonColor = false
    track.Position = UDim2.new(0, 16, 0, 42)
    track.Size = UDim2.new(1, -32, 0, 8)
    track.BackgroundColor3 = Theme.SurfaceHigh
    track.Parent = card

    local trackCorner = Instance.new("UICorner")
    trackCorner.CornerRadius = UDim.new(1, 0)
    trackCorner.Parent = track

    local initPct = (defaultVal - minVal) / (maxVal - minVal)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(initPct, 0, 1, 0)
    fill.BackgroundColor3 = Theme.Primary
    fill.Parent = track

    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(1, 0)
    fillCorner.Parent = fill

    local thumb = Instance.new("Frame")
    thumb.Size = UDim2.new(0, 14, 0, 14)
    thumb.AnchorPoint = Vector2.new(0.5, 0.5)
    thumb.Position = UDim2.new(initPct, 0, 0.5, 0)
    thumb.BackgroundColor3 = Theme.Primary
    thumb.Parent = track

    local thumbCorner = Instance.new("UICorner")
    thumbCorner.CornerRadius = UDim.new(1, 0)
    thumbCorner.Parent = thumb

    local dragging = false

    local function UpdateSlider(input)
        if ScriptClosed then return end
        local relX = math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        local value = math.floor(minVal + (maxVal - minVal) * relX)
        PlayTween(fill, Motion.Snap, { Size = UDim2.new(relX, 0, 1, 0) })
        PlayTween(thumb, Motion.Snap, { Position = UDim2.new(relX, 0, 0.5, 0) })
        valLbl.Text = tostring(value)
        callback(value)
    end

    card.MouseEnter:Connect(function()
        if not ScriptClosed then
            PlayTween(card, Motion.Snap, { BackgroundColor3 = Theme.SurfaceHigh })
        end
    end)

    card.MouseLeave:Connect(function()
        if not ScriptClosed and not dragging then
            PlayTween(card, Motion.Snap, { BackgroundColor3 = Theme.SurfaceContainer })
        end
    end)

    track.InputBegan:Connect(function(input)
        if not ScriptClosed and input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            PlayTween(thumb, Motion.Snap, { Size = UDim2.new(0, 18, 0, 18) })
            UpdateSlider(input)
        end
    end)

    TrackConnection(UserInputService.InputChanged:Connect(function(input)
        if not ScriptClosed and dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            UpdateSlider(input)
        end
    end))

    TrackConnection(UserInputService.InputEnded:Connect(function(input)
        if not ScriptClosed and input.UserInputType == Enum.UserInputType.MouseButton1 and dragging then
            dragging = false
            PlayTween(thumb, Motion.Snap, { Size = UDim2.new(0, 14, 0, 14) })
            PlayTween(card, Motion.Snap, { BackgroundColor3 = Theme.SurfaceContainer })
        end
    end))
end

-- Component: Material 3 Cycle Selector Card
local function AddSelector(page, id, title, desc, options, defaultIndex, callback)
    local card = Instance.new("Frame")
    card.Name = id
    card.Size = UDim2.new(1, 0, 0, 62)
    card.Position = UDim2.new(0, 0, 0, 0)
    card:SetAttribute("BasePos", card.Position)
    card.BackgroundColor3 = Theme.SurfaceContainer
    card.BorderSizePixel = 0
    card.Parent = page

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 16)
    corner.Parent = card

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Text = title
    titleLbl.Font = Enum.Font.GothamSemibold
    titleLbl.TextSize = 15
    titleLbl.TextColor3 = Theme.TextPrimary
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.Position = UDim2.new(0, 16, 0, 10)
    titleLbl.Size = UDim2.new(0.55, 0, 0, 20)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Parent = card

    local descLbl = Instance.new("TextLabel")
    descLbl.Text = desc
    descLbl.Font = Enum.Font.Gotham
    descLbl.TextSize = 12
    descLbl.TextColor3 = Theme.TextSecondary
    descLbl.TextXAlignment = Enum.TextXAlignment.Left
    descLbl.Position = UDim2.new(0, 16, 0, 32)
    descLbl.Size = UDim2.new(0.55, 0, 0, 18)
    descLbl.BackgroundTransparency = 1
    descLbl.Parent = card

    local idx = defaultIndex or 1
    local cycleBtn = Instance.new("TextButton")
    cycleBtn.Size = UDim2.new(0, 128, 0, 32)
    cycleBtn.Position = UDim2.new(1, -144, 0.5, -16)
    cycleBtn.BackgroundColor3 = Theme.SecondaryContainer
    cycleBtn.Text = options[idx]
    cycleBtn.Font = Enum.Font.GothamBold
    cycleBtn.TextSize = 12
    cycleBtn.TextColor3 = Theme.Primary
    cycleBtn.AutoButtonColor = false
    cycleBtn.Parent = card

    local cycleCorner = Instance.new("UICorner")
    cycleCorner.CornerRadius = UDim.new(1, 0)
    cycleCorner.Parent = cycleBtn

    cycleBtn.MouseButton1Click:Connect(function()
        if ScriptClosed then return end
        idx = (idx % #options) + 1
        cycleBtn.Text = options[idx]
        PlayTween(cycleBtn, Motion.Snap, { BackgroundColor3 = Theme.SurfaceHigh })
        task.delay(0.1, function()
            if not ScriptClosed then
                PlayTween(cycleBtn, Motion.Snap, { BackgroundColor3 = Theme.SecondaryContainer })
            end
        end)
        callback(options[idx])
    end)
end

-- Build Pages & Bottom Navigation
local CombatPage = CreatePage("Combat")
local VisualsPage = CreatePage("Visuals")
local PlayerPage = CreatePage("Player")

CreateNavTab("Combat", true)
CreateNavTab("Visuals", false)
CreateNavTab("Player", false)

-- Populate Combat Tab
AddToggle(CombatPage, "SilentAim", "Silent Aim", "Наводит броски ножа и выстрелы в FOV", false, function(v)
    Config.Combat.SilentAimEnabled = v
end)

AddSlider(CombatPage, "Silent Aim FOV (px)", 30, 400, 140, function(v)
    Config.Combat.SilentAimFov = v
end)

AddSelector(CombatPage, "SilentHitPart", "Hitbox Silent Aim", "Часть тела для попадания", { "HumanoidRootPart", "Head", "UpperTorso" }, 1, function(v)
    Config.Combat.SilentAimHitPart = v
end)

AddToggle(CombatPage, "AimAssist", "Aim Assist", "Плавное доведение камеры на цель в FOV", false, function(v)
    Config.Combat.AimAssistEnabled = v
end)

AddSlider(CombatPage, "Aim Assist FOV (px)", 30, 400, 120, function(v)
    Config.Combat.AimAssistFov = v
end)

AddSlider(CombatPage, "Плавность Aim Assist (%)", 5, 100, 25, function(v)
    Config.Combat.AimAssistSmoothness = v / 100
end)

AddToggle(CombatPage, "TriggerBot", "Trigger Bot", "Автоматический выстрел/атака при наведении на врага", false, function(v)
    Config.Combat.TriggerBotEnabled = v
end)

AddToggle(CombatPage, "TargetMurdererOnly", "Только Murderer", "Наводить Silent/Aim/Trigger только на убийцу", false, function(v)
    Config.Combat.TargetMurdererOnly = v
end)

-- Populate Visuals Tab
AddToggle(VisualsPage, "EspRoles", "ESP Roles", "Подсветка Murderer, Sheriff, Innocent и упавшего пистолета", false, function(v)
    Config.Visuals.EspEnabled = v
    if not v then ClearAllEsp() end
end)

AddToggle(VisualsPage, "EspGunDrop", "ESP: Упавший пистолет", "Подсвечивать GunDrop на карте", true, function(v)
    Config.Visuals.EspGunDrop = v
end)

AddToggle(VisualsPage, "SpinBot", "SpinBot", "Быстрое вращение персонажа", false, function(v)
    Config.Visuals.SpinBotEnabled = v
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.AutoRotate = not v end
end)

AddSlider(VisualsPage, "Скорость SpinBot", 5, 80, 28, function(v)
    Config.Visuals.SpinSpeed = v
end)

-- Populate Player Tab
AddToggle(PlayerPage, "AutoGunPickup", "Авто подбор пистолета", "Автоматически подбирает упавший пистолет (GunDrop)", false, function(v)
    Config.Player.AutoGunPickup = v
end)

AddToggle(PlayerPage, "WallHop", "WallHop", "Прыжок от стены при касании во время прыжка", false, function(v)
    Config.Player.WallHopEnabled = v
end)

AddToggle(PlayerPage, "SpeedHack", "SpeedHack", "Увеличивает скорость передвижения", false, function(v)
    Config.Player.SpeedEnabled = v
    if not v then
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = 16 end
    end
end)

AddSlider(PlayerPage, "Скорость (WalkSpeed)", 16, 80, 24, function(v)
    Config.Player.WalkSpeed = v
end)

AddToggle(PlayerPage, "JumpPowerToggle", "JumpPower", "Увеличивает высоту прыжка", false, function(v)
    Config.Player.JumpEnabled = v
    if not v then
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.JumpPower = 50 end
    end
end)

AddSlider(PlayerPage, "Сила прыжка (JumpPower)", 50, 180, 65, function(v)
    Config.Player.JumpPower = v
end)

-- Keybind Input Handling (Hover + Middle Mouse Button -> Press Key)
TrackConnection(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if ScriptClosed then return end

    if input.KeyCode == Enum.KeyCode.RightShift then
        SetGuiVisible(not isGuiOpen)
        return
    end

    if input.UserInputType == Enum.UserInputType.MouseButton3 and HoveredFeature then
        BindingTarget = HoveredFeature
        BindingTarget.Badge.Text = "[Press Key...]"
        PlayTween(BindingTarget.Badge, Motion.Snap, { TextColor3 = Theme.Primary })
        return
    end

    if BindingTarget and input.UserInputType == Enum.UserInputType.Keyboard then
        local key = input.KeyCode
        if key == Enum.KeyCode.Escape or key == Enum.KeyCode.Backspace then
            for k, fn in pairs(KeybindCallbacks) do
                if fn == BindingTarget.Toggle then
                    KeybindCallbacks[k] = nil
                end
            end
            BindingTarget.Badge.Text = "[None]"
        else
            for k, fn in pairs(KeybindCallbacks) do
                if fn == BindingTarget.Toggle then
                    KeybindCallbacks[k] = nil
                end
            end
            KeybindCallbacks[key] = BindingTarget.Toggle
            BindingTarget.Badge.Text = "[" .. key.Name .. "]"
        end
        PlayTween(BindingTarget.Badge, Motion.Snap, { TextColor3 = Theme.TextSecondary })
        BindingTarget = nil
        return
    end

    if not gameProcessed and input.UserInputType == Enum.UserInputType.Keyboard then
        local action = KeybindCallbacks[input.KeyCode]
        if action then
            action()
        end
    end
end))

-- ==========================================
-- CORE LOGIC: Roles, Silent Aim, Aim Assist, TriggerBot, Gun Pickup, WallHop, ESP
-- ==========================================

local function PlayerHasItem(plr, itemName)
    if not plr then return false end
    local targetLower = itemName:lower()
    local backpack = plr:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, item in ipairs(backpack:GetChildren()) do
            if item.Name:lower():find(targetLower) then
                return true
            end
        end
    end
    if plr.Character then
        for _, item in ipairs(plr.Character:GetChildren()) do
            if item:IsA("Tool") and item.Name:lower():find(targetLower) then
                return true
            end
        end
    end
    return false
end

local function GetPlayerRole(plr)
    if not plr then return "Innocent" end
    if PlayerHasItem(plr, "Knife") then
        return "Murderer"
    elseif PlayerHasItem(plr, "Gun") then
        return "Sheriff"
    end
    return "Innocent"
end

local function IsValidCombatTarget(plr)
    if not plr or plr == LocalPlayer or not plr.Character then return false end
    local hum = plr.Character:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then return false end
    if Config.Combat.TargetMurdererOnly then
        return GetPlayerRole(plr) == "Murderer"
    end
    return true
end

local function FindTargetPartInModel(model, preferredName)
    if not model then return nil end
    return model:FindFirstChild(preferredName)
        or model:FindFirstChild("HumanoidRootPart")
        or model:FindFirstChild("Head")
        or model:FindFirstChild("UpperTorso")
        or model:FindFirstChildWhichIsA("BasePart")
end

local function GetClosestTargetInFov(fovPx, hitPartName)
    if not Camera then return nil, nil end
    local center = Vector2.new(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y * 0.5)
    local bestPlr = nil
    local bestPart = nil
    local bestDist = fovPx

    for _, plr in ipairs(Players:GetPlayers()) do
        if IsValidCombatTarget(plr) then
            local part = FindTargetPartInModel(plr.Character, hitPartName)
            if part then
                local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen and screenPos.Z > 0 then
                    local d = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                    if d <= bestDist then
                        bestDist = d
                        bestPlr = plr
                        bestPart = part
                    end
                end
            end
        end
    end

    return bestPlr, bestPart
end

-- Silent Aim Hook (Raycast + FindPartOnRay + Mouse.Hit/Target)
local mt = getrawmetatable and getrawmetatable(game)
if mt and newcclosure and checkcaller then
    local oldNamecall = mt.__namecall
    local oldIndex = mt.__index
    if setreadonly then pcall(setreadonly, mt, false) end

    mt.__namecall = newcclosure(function(self, ...)
        local method = getnamecallmethod and getnamecallmethod()
        if not ScriptClosed and Config.Combat.SilentAimEnabled and not checkcaller() then
            local _, targetPart = GetClosestTargetInFov(Config.Combat.SilentAimFov, Config.Combat.SilentAimHitPart)
            if targetPart then
                local args = { ... }
                if method == "Raycast" and typeof(args[1]) == "Vector3" then
                    args[2] = (targetPart.Position - args[1]).Unit * 600
                    return oldNamecall(self, table.unpack(args))
                elseif (method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRayWithWhitelist") and typeof(args[1]) == "Ray" then
                    local r = args[1]
                    args[1] = Ray.new(r.Origin, (targetPart.Position - r.Origin).Unit * 600)
                    return oldNamecall(self, table.unpack(args))
                end
            end
        end
        return oldNamecall(self, ...)
    end)

    if oldIndex then
        mt.__index = newcclosure(function(self, key)
            if not ScriptClosed and Config.Combat.SilentAimEnabled and not checkcaller() and SilentAimTargetPart and SilentAimTargetPart.Parent then
                local okClass, isMouse = pcall(function() return self:IsA("Mouse") end)
                if okClass and isMouse then
                    if key == "Hit" then
                        return CFrame.new(SilentAimTargetPart.Position)
                    elseif key == "Target" then
                        return SilentAimTargetPart
                    end
                end
            end
            return oldIndex(self, key)
        end)
    end

    if setreadonly then pcall(setreadonly, mt, true) end
end

-- WallHop Logic (Triggers when jumping while adjacent to a wall)
local lastWallHop = 0
TrackConnection(UserInputService.JumpRequest:Connect(function()
    if ScriptClosed or not Config.Player.WallHopEnabled then return end
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum or hum.Health <= 0 then return end

    local state = hum:GetState()
    if state ~= Enum.HumanoidStateType.Freefall and state ~= Enum.HumanoidStateType.Jumping then
        return
    end

    local now = os.clock()
    if now - lastWallHop < 0.22 then return end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { char }

    local dirs = {
        root.CFrame.LookVector * 2.6,
        -root.CFrame.LookVector * 2.6,
        root.CFrame.RightVector * 2.6,
        -root.CFrame.RightVector * 2.6
    }

    for _, dir in ipairs(dirs) do
        local hit = Workspace:Raycast(root.Position, dir, params)
        if hit and hit.Instance and hit.Instance.CanCollide then
            lastWallHop = now
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
            local vel = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(vel.X, math.max(hum.JumpPower, 52), vel.Z)
            break
        end
    end
end))

-- Auto Gun Pickup Cache & Loop
local GunDropCache = {}
for _, d in ipairs(Workspace:GetDescendants()) do
    if d.Name == "GunDrop" and (d:IsA("BasePart") or d:IsA("Model")) then
        GunDropCache[d] = true
    end
end

TrackConnection(Workspace.DescendantAdded:Connect(function(d)
    if ScriptClosed then return end
    if d.Name == "GunDrop" and (d:IsA("BasePart") or d:IsA("Model")) then
        GunDropCache[d] = true
    end
end))

TrackConnection(Workspace.DescendantRemoving:Connect(function(d)
    if GunDropCache[d] then
        GunDropCache[d] = nil
        DestroyEspEntry(d)
    end
end))

task.spawn(function()
    while not ScriptClosed and task.wait(0.2) do
        if ScriptClosed then break end
        if not Config.Player.AutoGunPickup then continue end

        local role = GetPlayerRole(LocalPlayer)
        if role == "Murderer" or role == "Sheriff" then continue end

        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then continue end

        for drop in pairs(GunDropCache) do
            if not drop or not drop.Parent then
                GunDropCache[drop] = nil
            else
                local part = drop:IsA("BasePart") and drop or drop:FindFirstChildWhichIsA("BasePart")
                if part then
                    if firetouchinterest then
                        pcall(function()
                            firetouchinterest(root, part, 0)
                            task.wait(0.03)
                            firetouchinterest(root, part, 1)
                        end)
                    else
                        local prevCf = root.CFrame
                        root.CFrame = part.CFrame + Vector3.new(0, 1.5, 0)
                        task.wait(0.12)
                        if root and root.Parent then
                            root.CFrame = prevCf
                        end
                    end
                    break
                end
            end
        end
    end
end)

-- RenderStepped Loop: Silent Target, Aim Assist, TriggerBot, SpinBot, Speed & Jump
local spinAngle = 0
local lastTriggerShot = 0

TrackConnection(RunService.RenderStepped:Connect(function(dt)
    if ScriptClosed then return end

    if Config.Combat.SilentAimEnabled then
        local _, sPart = GetClosestTargetInFov(Config.Combat.SilentAimFov, Config.Combat.SilentAimHitPart)
        SilentAimTargetPart = sPart
    else
        SilentAimTargetPart = nil
    end

    if Config.Combat.AimAssistEnabled and Camera then
        if not ((isGuiOpen or isResizing) and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)) then
            local _, targetPart = GetClosestTargetInFov(Config.Combat.AimAssistFov, Config.Combat.SilentAimHitPart)
            if targetPart then
                local lookAtCf = CFrame.lookAt(Camera.CFrame.Position, targetPart.Position)
                Camera.CFrame = Camera.CFrame:Lerp(lookAtCf, math.clamp(Config.Combat.AimAssistSmoothness, 0.02, 1))
            end
        end
    end

    if Config.Combat.TriggerBotEnabled and Camera and not isGuiOpen then
        local now = os.clock()
        if now - lastTriggerShot >= Config.Combat.TriggerBotDelay then
            local char = LocalPlayer.Character
            local equippedTool = char and char:FindFirstChildOfClass("Tool")
            if equippedTool then
                local ray = Camera:ViewportPointToRay(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y * 0.5)
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                params.FilterDescendantsInstances = { char }
                local hit = Workspace:Raycast(ray.Origin, ray.Direction * 500, params)
                if hit and hit.Instance then
                    local hitModel = hit.Instance:FindFirstAncestorOfClass("Model")
                    local targetPlr = hitModel and Players:GetPlayerFromCharacter(hitModel)
                    if targetPlr and IsValidCombatTarget(targetPlr) then
                        lastTriggerShot = now
                        pcall(function()
                            equippedTool:Activate()
                        end)
                    end
                end
            end
        end
    end

    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")

    if hum then
        if Config.Player.SpeedEnabled then
            hum.WalkSpeed = Config.Player.WalkSpeed
        end
        if Config.Player.JumpEnabled then
            hum.UseJumpPower = true
            hum.JumpPower = Config.Player.JumpPower
        end
    end

    if root and hum and Config.Visuals.SpinBotEnabled then
        hum.AutoRotate = false
        spinAngle = (spinAngle + dt * Config.Visuals.SpinSpeed * 12) % 360
        root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.rad(spinAngle), 0)
    end
end))

-- ESP Roles & GunDrop System
local EspFolder = Instance.new("Folder")
EspFolder.Name = "CoderScripts_MM2_ESP"
pcall(function() EspFolder.Parent = GuiParent end)
if not EspFolder.Parent then
    EspFolder.Parent = ScreenGui
end

local MAX_HIGHLIGHTS = 24
local MAX_ESP_DISTANCE = 650

task.spawn(function()
    while not ScriptClosed and task.wait(0.25) do
        if ScriptClosed then break end
        if not Config.Visuals.EspEnabled then
            ClearAllEsp()
            continue
        end

        local myChar = LocalPlayer.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local myPos = myRoot and myRoot.Position

        local seen = {}
        local ranked = {}

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                local char = plr.Character
                local root = FindTargetPartInModel(char, "HumanoidRootPart")
                local hum = char:FindFirstChildOfClass("Humanoid")
                if root and (not hum or hum.Health > 0) then
                    local dist = myPos and math.floor((myPos - root.Position).Magnitude) or 0
                    if dist <= MAX_ESP_DISTANCE then
                        local role = GetPlayerRole(plr)
                        seen[char] = true
                        table.insert(ranked, {
                            Target = char,
                            Root = root,
                            Color = Theme.Roles[role] or Theme.Roles.Innocent,
                            Text = string.format("%s [%s] [%dm]", plr.Name, role, dist),
                            Dist = dist
                        })
                    end
                end
            end
        end

        if Config.Visuals.EspGunDrop then
            for drop in pairs(GunDropCache) do
                if not drop or not drop.Parent then
                    GunDropCache[drop] = nil
                else
                    local part = drop:IsA("BasePart") and drop or drop:FindFirstChildWhichIsA("BasePart")
                    if part then
                        local dist = myPos and math.floor((myPos - part.Position).Magnitude) or 0
                        if dist <= MAX_ESP_DISTANCE then
                            seen[drop] = true
                            table.insert(ranked, {
                                Target = drop,
                                Root = part,
                                Color = Theme.Roles.Gun,
                                Text = string.format("[GunDrop] [%dm]", dist),
                                Dist = dist
                            })
                        end
                    end
                end
            end
        end

        for target in pairs(ActiveEspObjects) do
            if not seen[target] or not target.Parent then
                DestroyEspEntry(target)
            end
        end

        table.sort(ranked, function(a, b)
            return a.Dist < b.Dist
        end)

        local hlCount = 0
        for _, item in ipairs(ranked) do
            if ScriptClosed then break end
            local target = item.Target
            local entry = ActiveEspObjects[target]

            if not entry then
                local bb = Instance.new("BillboardGui")
                bb.Name = "Mm2EspTag"
                bb.Size = UDim2.new(0, 200, 0, 28)
                bb.StudsOffset = Vector3.new(0, 3.0, 0)
                bb.AlwaysOnTop = true
                bb.MaxDistance = MAX_ESP_DISTANCE
                bb.Adornee = item.Root
                bb.Parent = EspFolder

                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, 0, 1, 0)
                lbl.BackgroundTransparency = 1
                lbl.Font = Enum.Font.GothamBold
                lbl.TextSize = 13
                lbl.TextColor3 = item.Color
                lbl.TextStrokeTransparency = 0.25
                lbl.Text = item.Text
                lbl.Parent = bb

                entry = { Highlight = nil, Billboard = bb, Label = lbl }
                ActiveEspObjects[target] = entry
            else
                entry.Billboard.Adornee = item.Root
                entry.Label.TextColor3 = item.Color
                entry.Label.Text = item.Text
            end

            if hlCount < MAX_HIGHLIGHTS then
                hlCount += 1
                if not entry.Highlight then
                    local hl = Instance.new("Highlight")
                    hl.Name = "Mm2EspHighlight"
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.FillColor = item.Color
                    hl.OutlineColor = Color3.new(1, 1, 1)
                    hl.FillTransparency = 0.55
                    hl.OutlineTransparency = 0.1
                    hl.Adornee = target
                    hl.Parent = EspFolder
                    entry.Highlight = hl
                else
                    entry.Highlight.Adornee = target
                    entry.Highlight.FillColor = item.Color
                end
            elseif entry.Highlight then
                entry.Highlight:Destroy()
                entry.Highlight = nil
            end
        end
    end
end)
