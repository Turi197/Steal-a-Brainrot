-- CoderScripts Hub | Steal a Brainrot (Place ID: 109983668079237)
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
    Main = {
        AutoStealEnabled = false,
        StealRange = 28,
        StealCooldown = 0.25,
        AutoReturnToBase = true,
        InvisibilityEnabled = false,
        HideCarriedBrainrot = true
    },
    Visuals = {
        EspEnabled = false,
        EspPlayers = true,
        EspBrainrots = true,
        MaxEspDistance = 550
    }
}

-- Window Size Constraints (Expand & Shrink)
local WindowLimits = {
    DefaultWidth = 520,
    DefaultHeight = 360,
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
    Colors = {
        Player = Color3.fromRGB(239, 83, 80),
        Brainrot = Color3.fromRGB(255, 193, 7)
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
if GuiParent:FindFirstChild("CoderScripts_Brainrot") then
    GuiParent:FindFirstChild("CoderScripts_Brainrot"):Destroy()
end
if GuiParent:FindFirstChild("CoderScripts_BR_ESP") then
    GuiParent:FindFirstChild("CoderScripts_BR_ESP"):Destroy()
end

-- Create ScreenGui
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "CoderScripts_Brainrot"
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
local SavedPartStates = {}
local SavedGuiStates = {}
local SavedBrainrotStates = {}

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

local function RestoreBrainrotConcealment()
    for part, saved in pairs(SavedBrainrotStates) do
        if part and part.Parent then
            pcall(function()
                if part:IsA("BasePart") then
                    part.LocalTransparencyModifier = 0
                    part.Transparency = saved.Transparency
                elseif saved.HadOffset and part:IsA("Motor6D") then
                    part.C0 = saved.C0
                end
            end)
        end
    end
    table.clear(SavedBrainrotStates)
end

local function RestoreInvisibility()
    for part, props in pairs(SavedPartStates) do
        if part and part.Parent and part:IsA("BasePart") then
            pcall(function()
                part.LocalTransparencyModifier = 0
                part.Transparency = props.Transparency
            end)
        end
    end
    table.clear(SavedPartStates)

    for gui, wasEnabled in pairs(SavedGuiStates) do
        if gui and gui.Parent and gui:IsA("BillboardGui") then
            pcall(function()
                gui.Enabled = wasEnabled
            end)
        end
    end
    table.clear(SavedGuiStates)

    RestoreBrainrotConcealment()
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

    Config.Main.AutoStealEnabled = false
    Config.Main.InvisibilityEnabled = false
    Config.Visuals.EspEnabled = false

    HoveredFeature = nil
    BindingTarget = nil
    table.clear(KeybindCallbacks)

    for _, conn in ipairs(Connections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(Connections)

    ClearAllEsp()
    RestoreInvisibility()

    local espFolder = GuiParent:FindFirstChild("CoderScripts_BR_ESP")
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
SubTitleLabel.Text = "Steal a Brainrot • RightShift"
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
NavLayout.Padding = UDim.new(0, 12)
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
local TabOrder = { "Main", "Visuals" }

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
    local direction = (GetTabIndex(targetName) >= GetTabIndex(prevName or "Main")) and 1 or -1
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
    btn.Size = UDim2.new(0.45, 0, 0, 38)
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

-- Build Pages & Bottom Navigation
local MainPage = CreatePage("Main")
local VisualsPage = CreatePage("Visuals")

CreateNavTab("Main", true)
CreateNavTab("Visuals", false)

-- Populate Main Tab: Auto Steal, Walk to Base & Invisibility
AddToggle(MainPage, "AutoSteal", "Auto Steal", "Крадёт рядом и идёт на свою базу (без фризов и телепорта)", false, function(v)
    Config.Main.AutoStealEnabled = v
end)

AddToggle(MainPage, "AutoReturnBase", "Идти на свою базу", "Автоматически направляет персонажа к своей базе после кражи", true, function(v)
    Config.Main.AutoReturnToBase = v
end)

AddSlider(MainPage, "Дистанция Auto Steal (studs)", 5, 80, 28, function(v)
    Config.Main.StealRange = v
end)

AddToggle(MainPage, "Invisibility", "Invisibility", "Скрывает персонажа и опускает украденного браинрота вниз", false, function(v)
    Config.Main.InvisibilityEnabled = v
    if not v then
        RestoreInvisibility()
    end
end)

AddToggle(MainPage, "HideCarriedBrainrot", "Прятать браинрота под моделью", "Опускает украденного браинрота под персонажа/карту в невидимости", true, function(v)
    Config.Main.HideCarriedBrainrot = v
    if not v then
        RestoreBrainrotConcealment()
    end
end)

-- Populate Visuals Tab: ESP
AddToggle(VisualsPage, "EspMaster", "ESP", "Подсветка игроков и Brainrot-целей", false, function(v)
    Config.Visuals.EspEnabled = v
    if not v then ClearAllEsp() end
end)

AddToggle(VisualsPage, "EspBrainrots", "ESP: Brainrots", "Подсветка Brainrot-объектов и дистанции", true, function(v)
    Config.Visuals.EspBrainrots = v
end)

AddToggle(VisualsPage, "EspPlayers", "ESP: Игроки", "Подсветка других игроков", true, function(v)
    Config.Visuals.EspPlayers = v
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
-- CORE LOGIC: Cached Auto Steal + Base Walk, Invisibility, Fixed ESP
-- ==========================================

local SpawnBasePosition = nil
local CachedBasePosition = nil
local lastBaseScan = 0

local function RefreshSpawnBase()
    local char = LocalPlayer.Character
    local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChildWhichIsA("BasePart"))
    if root then
        SpawnBasePosition = root.Position
        if not CachedBasePosition then
            CachedBasePosition = root.Position
        end
    end
end

if LocalPlayer.Character then
    RefreshSpawnBase()
end

TrackConnection(LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(0.4)
    if not ScriptClosed then
        RefreshSpawnBase()
    end
end))

local function GetRootPart(model)
    if not model or not model.Parent then return nil end
    if model:IsA("BasePart") then return model end
    return model:FindFirstChild("HumanoidRootPart")
        or model:FindFirstChild("Head")
        or model.PrimaryPart
        or model:FindFirstChildWhichIsA("BasePart")
end

local function FindOwnBasePosition()
    local now = os.clock()
    if CachedBasePosition and (now - lastBaseScan < 3.0) then
        return CachedBasePosition
    end
    lastBaseScan = now

    local myName = LocalPlayer.Name:lower()
    local myDisplay = (LocalPlayer.DisplayName or ""):lower()

    for _, obj in ipairs(Workspace:GetChildren()) do
        if obj:IsA("BasePart") or obj:IsA("Model") or obj:IsA("Folder") then
            local n = obj.Name:lower()
            local ownerAttr = tostring(obj:GetAttribute("Owner") or obj:GetAttribute("Player") or obj:GetAttribute("OwnerName") or ""):lower()
            local isMyBase = (ownerAttr ~= "" and (ownerAttr == myName or ownerAttr == myDisplay))
                or ((n:find("base") or n:find("plot") or n:find("home") or n:find("slot") or n:find("pad")) and (n:find(myName) or (myDisplay ~= "" and n:find(myDisplay))))

            if isMyBase then
                local part = obj:IsA("BasePart") and obj or GetRootPart(obj)
                if part then
                    CachedBasePosition = part.Position
                    return CachedBasePosition
                end
            end
        end
    end

    CachedBasePosition = SpawnBasePosition
    return CachedBasePosition
end

local function IsStealPrompt(prompt)
    if not prompt or not prompt:IsA("ProximityPrompt") or not prompt.Enabled then
        return false
    end
    local actionText = (prompt.ActionText or ""):lower()
    local objText = (prompt.ObjectText or ""):lower()
    local parentName = (prompt.Parent and prompt.Parent.Name:lower()) or ""
    local grandParentName = (prompt.Parent and prompt.Parent.Parent and prompt.Parent.Parent.Name:lower()) or ""

    if actionText:find("steal") or actionText:find("укра") or actionText:find("grab") or actionText:find("take") then
        return true
    end
    if objText:find("brainrot") or parentName:find("brainrot") or grandParentName:find("brainrot") or parentName:find("steal") then
        return true
    end
    return false
end

-- Maintain a lightweight cache of ProximityPrompts without full-workspace scans every tick
local PromptCache = {}
for _, d in ipairs(Workspace:GetDescendants()) do
    if d:IsA("ProximityPrompt") and IsStealPrompt(d) then
        PromptCache[d] = true
    end
end

TrackConnection(Workspace.DescendantAdded:Connect(function(d)
    if ScriptClosed then return end
    if d:IsA("ProximityPrompt") and IsStealPrompt(d) then
        PromptCache[d] = true
    end
end))

TrackConnection(Workspace.DescendantRemoving:Connect(function(d)
    if d:IsA("ProximityPrompt") then
        PromptCache[d] = nil
    end
end))

local function GetPromptPart(prompt)
    local p = prompt.Parent
    if not p then return nil end
    if p:IsA("BasePart") then return p end
    if p:IsA("Attachment") and p.Parent and p.Parent:IsA("BasePart") then return p.Parent end
    return p:FindFirstChildWhichIsA("BasePart")
end

local function TriggerPromptSafely(prompt)
    if not prompt or not prompt.Parent then return end
    pcall(function()
        if fireproximityprompt then
            fireproximityprompt(prompt)
        else
            prompt:InputHoldBegin()
            task.delay(math.max(prompt.HoldDuration or 0, 0.04), function()
                if prompt and prompt.Parent then
                    prompt:InputHoldEnd()
                end
            end)
        end
    end)
end

local function HasBrainrotInCharacter(char)
    if not char then return false end
    for _, obj in ipairs(char:GetChildren()) do
        local n = obj.Name:lower()
        if n:find("brainrot") or obj:GetAttribute("Brainrot") ~= nil or obj:GetAttribute("IsBrainrot") ~= nil then
            return true
        end
    end
    return false
end

-- 1. Smooth, Lag-Free Auto Steal + Base Walk (uses cached prompts + throttled MoveTo)
task.spawn(function()
    local lastSteal = 0
    local lastMoveCommand = 0
    local returningToBase = false
    local returnUntil = 0

    while not ScriptClosed and task.wait(0.15) do
        if ScriptClosed then break end
        if not Config.Main.AutoStealEnabled then
            returningToBase = false
            continue
        end

        local myChar = LocalPlayer.Character
        local myRoot = GetRootPart(myChar)
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        if not myRoot or not myHum or myHum.Health <= 0 then continue end

        local now = os.clock()
        local carrying = HasBrainrotInCharacter(myChar)

        if carrying and Config.Main.AutoReturnToBase then
            returningToBase = true
            returnUntil = math.max(returnUntil, now + 4.5)
        end

        if returningToBase then
            local basePos = FindOwnBasePosition()
            if basePos and now < returnUntil then
                local flatDist = (Vector3.new(basePos.X, myRoot.Position.Y, basePos.Z) - myRoot.Position).Magnitude
                if flatDist > 5 then
                    if now - lastMoveCommand >= 0.35 then
                        lastMoveCommand = now
                        pcall(function()
                            myHum:MoveTo(basePos)
                        end)
                    end
                    continue
                else
                    returningToBase = false
                end
            else
                returningToBase = false
            end
        end

        if now - lastSteal >= Config.Main.StealCooldown then
            local bestPrompt = nil
            local bestDist = Config.Main.StealRange

            for prompt in pairs(PromptCache) do
                if not prompt or not prompt.Parent or not prompt.Enabled then
                    PromptCache[prompt] = nil
                else
                    local part = GetPromptPart(prompt)
                    if part then
                        local dist = (myRoot.Position - part.Position).Magnitude
                        if dist <= bestDist then
                            bestDist = dist
                            bestPrompt = prompt
                        end
                    end
                end
            end

            if bestPrompt then
                lastSteal = now
                TriggerPromptSafely(bestPrompt)
                if Config.Main.AutoReturnToBase then
                    returningToBase = true
                    returnUntil = now + 4.5
                end
            end
        end
    end
end)

-- 2. Invisibility + Lowering Carried Brainrot Under Character / Map
local function ConcealCarriedBrainrot(char, root)
    if not char or not root then return end

    for _, obj in ipairs(char:GetDescendants()) do
        local ancestorModel = obj:FindFirstAncestorWhichIsA("Model")
        local ancestorTool = obj:FindFirstAncestorOfClass("Tool")
        local isBrainrotItem = obj.Name:lower():find("brainrot")
            or (ancestorModel and ancestorModel.Name:lower():find("brainrot"))
            or (ancestorTool and ancestorTool.Name:lower():find("brainrot"))

        if isBrainrotItem then
            if obj:IsA("BasePart") then
                if not SavedBrainrotStates[obj] then
                    SavedBrainrotStates[obj] = { Transparency = obj.Transparency, HadOffset = false }
                end
                obj.LocalTransparencyModifier = 1
                if obj.Transparency < 1 then
                    obj.Transparency = 1
                end
            elseif obj:IsA("Motor6D") and Config.Main.HideCarriedBrainrot then
                if not SavedBrainrotStates[obj] then
                    SavedBrainrotStates[obj] = { C0 = obj.C0, HadOffset = true }
                end
                obj.C0 = CFrame.new(0, -14, 0)
            end
        end
    end

    if Config.Main.HideCarriedBrainrot then
        for _, obj in ipairs(char:GetChildren()) do
            if obj:IsA("Model") or obj:IsA("Tool") then
                local n = obj.Name:lower()
                if n:find("brainrot") or obj:GetAttribute("Brainrot") ~= nil or obj:GetAttribute("IsBrainrot") ~= nil then
                    for _, part in ipairs(obj:GetDescendants()) do
                        if part:IsA("BasePart") then
                            if not SavedBrainrotStates[part] then
                                SavedBrainrotStates[part] = { Transparency = part.Transparency, HadOffset = false }
                            end
                            part.LocalTransparencyModifier = 1
                            if part.Transparency < 1 then
                                part.Transparency = 1
                            end
                            pcall(function()
                                part.CFrame = CFrame.new(root.Position.X, root.Position.Y - 14, root.Position.Z)
                            end)
                        end
                    end
                end
            end
        end
    end
end

TrackConnection(RunService.RenderStepped:Connect(function()
    if ScriptClosed then return end
    local char = LocalPlayer.Character
    if not char then return end

    if Config.Main.InvisibilityEnabled then
        for _, obj in ipairs(char:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Name ~= "HumanoidRootPart" then
                if not SavedPartStates[obj] then
                    SavedPartStates[obj] = { Transparency = obj.Transparency }
                end
                obj.LocalTransparencyModifier = 1
                if obj.Transparency < 1 then
                    obj.Transparency = 1
                end
            elseif obj:IsA("Decal") or obj:IsA("Texture") then
                if not SavedPartStates[obj] then
                    SavedPartStates[obj] = { Transparency = obj.Transparency }
                end
                obj.Transparency = 1
            elseif obj:IsA("BillboardGui") then
                if SavedGuiStates[obj] == nil then
                    SavedGuiStates[obj] = obj.Enabled
                end
                obj.Enabled = false
            end
        end

        local root = GetRootPart(char)
        ConcealCarriedBrainrot(char, root)
    end
end))

-- 3. Fixed ESP System (Players & Cached Brainrot Targets)
local EspFolder = Instance.new("Folder")
EspFolder.Name = "CoderScripts_BR_ESP"
pcall(function() EspFolder.Parent = GuiParent end)
if not EspFolder.Parent then
    EspFolder.Parent = ScreenGui
end

local MAX_HIGHLIGHTS = 24

local function IsBrainrotCandidate(inst)
    if not inst or not inst.Parent then return false end
    if Players:GetPlayerFromCharacter(inst) then return false end
    local n = inst.Name:lower()
    if n:find("brainrot") then return true end
    for _, attrName in ipairs({ "Brainrot", "IsBrainrot", "Rarity", "Income", "Value" }) do
        if inst:GetAttribute(attrName) ~= nil then
            return true
        end
    end
    return false
end

local BrainrotCache = {}
for _, d in ipairs(Workspace:GetDescendants()) do
    if (d:IsA("Model") or d:IsA("BasePart")) and IsBrainrotCandidate(d) then
        BrainrotCache[d] = true
    end
end

TrackConnection(Workspace.DescendantAdded:Connect(function(d)
    if ScriptClosed then return end
    if (d:IsA("Model") or d:IsA("BasePart")) and IsBrainrotCandidate(d) then
        BrainrotCache[d] = true
    end
end))

TrackConnection(Workspace.DescendantRemoving:Connect(function(d)
    if BrainrotCache[d] then
        BrainrotCache[d] = nil
        DestroyEspEntry(d)
    end
end))

task.spawn(function()
    while not ScriptClosed and task.wait(0.25) do
        if ScriptClosed then break end
        if not Config.Visuals.EspEnabled then
            ClearAllEsp()
            continue
        end

        local myChar = LocalPlayer.Character
        local myRoot = GetRootPart(myChar)
        local myPos = myRoot and myRoot.Position

        local seen = {}
        local ranked = {}

        if Config.Visuals.EspPlayers then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and plr.Character then
                    local char = plr.Character
                    local root = GetRootPart(char)
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if root and (not hum or hum.Health > 0) then
                        local dist = myPos and math.floor((myPos - root.Position).Magnitude) or 0
                        if dist <= Config.Visuals.MaxEspDistance then
                            seen[char] = true
                            table.insert(ranked, {
                                Target = char,
                                Root = root,
                                Category = "Player",
                                Label = plr.Name,
                                Dist = dist
                            })
                        end
                    end
                end
            end
        end

        if Config.Visuals.EspBrainrots then
            for obj in pairs(BrainrotCache) do
                if not obj or not obj.Parent then
                    BrainrotCache[obj] = nil
                elseif not seen[obj] then
                    local root = GetRootPart(obj)
                    if root and root.Parent then
                        local dist = myPos and math.floor((myPos - root.Position).Magnitude) or 0
                        if dist <= Config.Visuals.MaxEspDistance then
                            seen[obj] = true
                            table.insert(ranked, {
                                Target = obj,
                                Root = root,
                                Category = "Brainrot",
                                Label = obj.Name,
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
            local color = (item.Category == "Brainrot") and Theme.Colors.Brainrot or Theme.Colors.Player
            local tagText = string.format("[%s] %s [%dm]", item.Category, item.Label, item.Dist)
            local entry = ActiveEspObjects[target]

            if not entry then
                local bb = Instance.new("BillboardGui")
                bb.Name = "BrEspTag"
                bb.Size = UDim2.new(0, 200, 0, 28)
                bb.StudsOffset = Vector3.new(0, 3.0, 0)
                bb.AlwaysOnTop = true
                bb.MaxDistance = Config.Visuals.MaxEspDistance
                bb.Adornee = item.Root
                bb.Parent = EspFolder

                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, 0, 1, 0)
                lbl.BackgroundTransparency = 1
                lbl.Font = Enum.Font.GothamBold
                lbl.TextSize = 13
                lbl.TextColor3 = color
                lbl.TextStrokeTransparency = 0.25
                lbl.Text = tagText
                lbl.Parent = bb

                entry = { Highlight = nil, Billboard = bb, Label = lbl }
                ActiveEspObjects[target] = entry
            else
                entry.Billboard.Adornee = item.Root
                entry.Label.TextColor3 = color
                entry.Label.Text = tagText
            end

            if hlCount < MAX_HIGHLIGHTS then
                hlCount += 1
                if not entry.Highlight then
                    local hl = Instance.new("Highlight")
                    hl.Name = "BrEspHighlight"
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.FillColor = color
                    hl.OutlineColor = Color3.new(1, 1, 1)
                    hl.FillTransparency = 0.55
                    hl.OutlineTransparency = 0.1
                    hl.Adornee = target
                    hl.Parent = EspFolder
                    entry.Highlight = hl
                else
                    entry.Highlight.Adornee = target
                    entry.Highlight.FillColor = color
                end
            elseif entry.Highlight then
                entry.Highlight:Destroy()
                entry.Highlight = nil
            end
        end
    end
end)
