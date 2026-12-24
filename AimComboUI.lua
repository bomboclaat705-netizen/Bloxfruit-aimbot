--[[
    Aimbot + Combo Builder for Blox Fruits — Tabbed UI + Minimize
    Works on Medium / any full UNC executor

    UI:
      • Minimize button (pixel cat) — click to shrink to circle, click again to restore
      • AIMBOT tab — aim toggle
      • MACRO tab — combos, play/auto, editor
    KEYBINDS:
      G = fire combo    H = toggle auto combo
]]--

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local HttpService      = game:GetService("HttpService")

local lp  = Players.LocalPlayer
local cam = workspace.CurrentCamera

-- ── CONFIG ─────────────────────────────────────────────────────
local CFG = {
    CursorRadius = 140,
    MaxRange     = 400,
    AimSpeed     = 0.35,
    AimEnabled   = false,
    AutoCombo    = false,

    SaveFile = "aimcombo_combos.json",
    EquipWait = 0.15,

    KeyPlay = Enum.KeyCode.G,
    KeyAuto = Enum.KeyCode.H,
}
-- ──────────────────────────────────────────────────────────────

-- ══ SAVE / LOAD ═══════════════════════════════════════════════
local Combos = {}
local selectedCombo = nil

local function saveCombos()
    if writefile then
        pcall(function() writefile(CFG.SaveFile, HttpService:JSONEncode(Combos)) end)
    end
end

local function loadCombos()
    if readfile and isfile and isfile(CFG.SaveFile) then
        pcall(function() Combos = HttpService:JSONDecode(readfile(CFG.SaveFile)) end)
    end
    if not next(Combos) then
        Combos["Default (Melee>Fruit)"] = {
            {weapon = "Melee",      key = "C", delay = 0.30},
            {weapon = "Melee",      key = "Z", delay = 0.25},
            {weapon = "Blox Fruit", key = "F", delay = 0.40},
            {weapon = "Blox Fruit", key = "C", delay = 0.35},
            {weapon = "Melee",      key = "X", delay = 0.25},
        }
        saveCombos()
    end
end

local comboNames = {}
local function refreshComboNames()
    comboNames = {}
    for name in pairs(Combos) do table.insert(comboNames, name) end
    table.sort(comboNames)
end

loadCombos()
refreshComboNames()
selectedCombo = comboNames[1]

-- ══ WEAPON EQUIP ══════════════════════════════════════════════
local WEAPON_TYPES = { "None", "Melee", "Blox Fruit", "Sword", "Gun" }
local currentEquipped = nil

local function findToolByType(weaponType)
    local bp = lp:FindFirstChildOfClass("Backpack")
    local char = lp.Character
    local candidates = {}
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and t.ToolTip == weaponType then
                table.insert(candidates, t)
            end
        end
    end
    if char then
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") and t.ToolTip == weaponType then
                return t, true
            end
        end
    end
    return candidates[1], false
end

local function equipWeaponType(weaponType)
    if weaponType == "None" then return true end
    if currentEquipped == weaponType then return true end
    local tool, alreadyHeld = findToolByType(weaponType)
    if alreadyHeld then
        currentEquipped = weaponType
        return true
    end
    if not tool then return false end
    local char = lp.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum:EquipTool(tool)
        currentEquipped = weaponType
        return true
    end
    return false
end

lp.CharacterAdded:Connect(function()
    task.wait(0.5)
    currentEquipped = nil
end)

-- ══ ROOT GUI ══════════════════════════════════════════════════
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AimMacroUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = lp:WaitForChild("PlayerGui")

-- ── MINIMIZED: floating pixel-cat circle ──────────────────────
local MiniBtn = Instance.new("TextButton")
MiniBtn.Name = "MiniBtn"
MiniBtn.Size = UDim2.fromOffset(48, 48)
MiniBtn.Position = UDim2.new(0, 20, 0.5, -24)
MiniBtn.Text = ""
MiniBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
MiniBtn.Visible = false
MiniBtn.Active = true
MiniBtn.Draggable = true
MiniBtn.Parent = ScreenGui
Instance.new("UICorner", MiniBtn).CornerRadius = UDim.new(1, 0)

local MiniStroke = Instance.new("UIStroke")
MiniStroke.Thickness = 2
MiniStroke.Color = Color3.fromRGB(200, 150, 60)
MiniStroke.Parent = MiniBtn

-- pixel cat art (your logo, drawn frame-by-frame)
local PIX = {
    "O......O..",
    "OO....OO..",
    "OOOOOOOOO.",
    "OKOOOOOKO.",
    "OOOWWWOOO.",
    "OOOOOOOOO.",
    ".OOOOOOO..",
    ".KKKKKKKK.",
}
local PIXCOLORS = {
    O = Color3.fromRGB(230, 140, 60),  -- cat orange
    K = Color3.fromRGB(30, 30, 30),    -- eyes / dark
    W = Color3.fromRGB(240, 240, 240), -- muzzle
}
local PIXSIZE = 4

local PixelCat = Instance.new("Frame")
PixelCat.Size = UDim2.fromOffset(#PIX[1] * PIXSIZE, #PIX * PIXSIZE)
PixelCat.Position = UDim2.new(0.5, -#PIX[1] * PIXSIZE / 2, 0.5, -#PIX * PIXSIZE / 2)
PixelCat.BackgroundTransparency = 1
PixelCat.Parent = MiniBtn

for row, line in ipairs(PIX) do
    for col = 1, #line do
        local ch = line:sub(col, col)
        local color = PIXCOLORS[ch]
        if color then
            local px = Instance.new("Frame")
            px.Size = UDim2.fromOffset(PIXSIZE, PIXSIZE)
            px.Position = UDim2.fromOffset((col - 1) * PIXSIZE, (row - 1) * PIXSIZE)
            px.BorderSizePixel = 0
            px.BackgroundColor3 = color
            px.Parent = PixelCat
        end
    end
end

-- ── MAXIMIZED: main tabbed panel ──────────────────────────────
local Panel = Instance.new("Frame")
Panel.Size = UDim2.fromOffset(210, 300)
Panel.Position = UDim2.new(0, 20, 0.5, -150)
Panel.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
Panel.BackgroundTransparency = 0.15
Panel.Active = true
Panel.Draggable = true
Panel.Parent = ScreenGui
Instance.new("UICorner", Panel).CornerRadius = UDim.new(0, 10)

local PanelStroke = Instance.new("UIStroke")
PanelStroke.Thickness = 2
PanelStroke.Color = Color3.fromRGB(90, 90, 100)
PanelStroke.Parent = Panel

-- header: mini cat + title + minimize button
local HeaderCat = PixelCat:Clone()
HeaderCat.Parent = Panel
HeaderCat.Visible = false -- clone shares parent tricks; we rebuild smaller below
HeaderCat:Destroy()

local function buildPixelCat(parent, size)
    local f = Instance.new("Frame")
    f.Size = UDim2.fromOffset(#PIX[1] * size, #PIX * size)
    f.Position = UDim2.new(0.5, -#PIX[1] * size / 2, 0.5, -#PIX * size / 2)
    f.BackgroundTransparency = 1
    f.Parent = parent
    for row, line in ipairs(PIX) do
        for col = 1, #line do
            local ch = line:sub(col, col)
            local color = PIXCOLORS[ch]
            if color then
                local px = Instance.new("Frame")
                px.Size = UDim2.fromOffset(size, size)
                px.Position = UDim2.fromOffset((col - 1) * size, (row - 1) * size)
                px.BorderSizePixel = 0
                px.BackgroundColor3 = color
                px.Parent = f
            end
        end
    end
    return f
end

buildPixelCat(Panel, 2) -- small cat next to title (decorative, sits at top-left area)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -40, 0, 26)
Title.Position = UDim2.new(0, 0, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "AIM + COMBO"
Title.TextColor3 = Color3.fromRGB(230, 230, 235)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.Parent = Panel

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.fromOffset(26, 26)
MinBtn.Position = UDim2.new(1, -30, 0, 4)
MinBtn.Text = "–"
MinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 16
MinBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 75)
MinBtn.Parent = Panel
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 6)

-- tab bar
local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -16, 0, 26)
TabBar.Position = UDim2.new(0, 8, 0, 30)
TabBar.BackgroundTransparency = 1
TabBar.Parent = Panel

local function makeTab(name, x, w)
    local b = Instance.new("TextButton")
    b.Name = "Tab_" .. name
    b.Size = UDim2.new(0, w, 1, 0)
    b.Position = UDim2.new(0, x, 0, 0)
    b.Text = name
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    b.BackgroundColor3 = Color3.fromRGB(55, 55, 62)
    b.Parent = TabBar
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local TabAim   = makeTab("AIMBOT", 0, 92)
local TabMacro = makeTab("MACRO", 96, 92)

-- content pages
local AimPage = Instance.new("Frame")
AimPage.Size = UDim2.new(1, -16, 1, -70)
AimPage.Position = UDim2.new(0, 8, 0, 62)
AimPage.BackgroundTransparency = 1
AimPage.Parent = Panel

local MacroPage = Instance.new("Frame")
MacroPage.Size = UDim2.new(1, -16, 1, -70)
MacroPage.Position = UDim2.new(0, 8, 0, 62)
MacroPage.BackgroundTransparency = 1
MacroPage.Visible = false
MacroPage.Parent = Panel

local function showTab(tab)
    TabAim.BackgroundColor3   = tab == "aim"   and Color3.fromRGB(40, 160, 70) or Color3.fromRGB(55, 55, 62)
    TabMacro.BackgroundColor3 = tab == "macro" and Color3.fromRGB(40, 160, 70) or Color3.fromRGB(55, 55, 62)
    AimPage.Visible   = tab == "aim"
    MacroPage.Visible = tab == "macro"
end
TabAim.MouseButton1Click:Connect(function() showTab("aim") end)
TabMacro.MouseButton1Click:Connect(function() showTab("macro") end)

-- ══ AIMBOT TAB ════════════════════════════════════════════════
local AimBtn = Instance.new("TextButton")
AimBtn.Size = UDim2.new(1, 0, 0, 34)
AimBtn.Position = UDim2.new(0, 0, 0, 0)
AimBtn.Text = "AIM: OFF"
AimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
AimBtn.Font = Enum.Font.GothamBold
AimBtn.TextSize = 14
AimBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 75)
AimBtn.Parent = AimPage
Instance.new("UICorner", AimBtn).CornerRadius = UDim.new(0, 8)

local AimInfo = Instance.new("TextLabel")
AimInfo.Size = UDim2.new(1, 0, 0, 60)
AimInfo.Position = UDim2.new(0, 0, 0, 44)
AimInfo.BackgroundTransparency = 1
AimInfo.Text = "Hover your cursor on an enemy\n— camera locks to them.\nRange: 400 studs"
AimInfo.TextColor3 = Color3.fromRGB(180, 180, 190)
AimInfo.Font = Enum.Font.Gotham
AimInfo.TextSize = 12
AimInfo.TextWrapped = true
AimInfo.Parent = AimPage

-- ══ MACRO TAB ═════════════════════════════════════════════════
local function makeBtn(parent, name, text, y, h)
    local b = Instance.new("TextButton")
    b.Name = name
    b.Size = UDim2.new(1, 0, 0, h or 28)
    b.Position = UDim2.new(0, 0, 0, y)
    b.Text = text
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.BackgroundColor3 = Color3.fromRGB(70, 70, 75)
    b.AutoButtonColor = true
    b.Parent = parent
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    return b
end

local ComboLbl = Instance.new("TextLabel")
ComboLbl.Size = UDim2.new(1, 0, 0, 16)
ComboLbl.Position = UDim2.new(0, 0, 0, 0)
ComboLbl.BackgroundTransparency = 1
ComboLbl.Text = "combo: " .. tostring(selectedCombo)
ComboLbl.TextColor3 = Color3.fromRGB(180, 180, 190)
ComboLbl.Font = Enum.Font.Gotham
ComboLbl.TextSize = 11
ComboLbl.TextXAlignment = Enum.TextXAlignment.Left
ComboLbl.Parent = MacroPage

local PrevBtn = makeBtn(MacroPage, "PrevBtn", "<", 20, 26)
PrevBtn.Size = UDim2.new(0, 28, 0, 26)
local NextBtn = makeBtn(MacroPage, "NextBtn", ">", 20, 26)
NextBtn.Size = UDim2.new(0, 28, 0, 26)
NextBtn.Position = UDim2.new(1, -28, 0, 20)
local ComboMid = Instance.new("TextLabel")
ComboMid.Size = UDim2.new(1, -60, 0, 26)
ComboMid.Position = UDim2.new(0, 32, 0, 20)
ComboMid.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
ComboMid.TextColor3 = Color3.fromRGB(220, 220, 225)
ComboMid.Font = Enum.Font.Gotham
ComboMid.TextSize = 11
ComboMid.Text = tostring(selectedCombo)
ComboMid.Parent = MacroPage
Instance.new("UICorner", ComboMid).CornerRadius = UDim.new(0, 6)

local PlayBtn = makeBtn(MacroPage, "PlayBtn", "PLAY (G)", 52)
local AutoBtn = makeBtn(MacroPage, "AutoBtn", "AUTO: OFF (H)", 84)
local EditBtn = makeBtn(MacroPage, "EditBtn", "+ NEW COMBO", 116)
local DelBtn  = makeBtn(MacroPage, "DelBtn",  "DELETE COMBO", 148)
DelBtn.BackgroundColor3 = Color3.fromRGB(110, 45, 45)

local StatusLbl = Instance.new("TextLabel")
StatusLbl.Size = UDim2.new(1, 0, 0, 16)
StatusLbl.Position = UDim2.new(0, 0, 1, -18)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Text = ""
StatusLbl.TextColor3 = Color3.fromRGB(150, 220, 150)
StatusLbl.Font = Enum.Font.Gotham
StatusLbl.TextSize = 10
StatusLbl.Parent = Panel

local function setState(btn, on, onText, offText)
    btn.Text = on and onText or offText
    btn.BackgroundColor3 = on and Color3.fromRGB(40, 160, 70) or Color3.fromRGB(70, 70, 75)
end

-- ══ COMBO EDITOR (overlay, independent of tabs) ═══════════════
local Editor = Instance.new("Frame")
Editor.Size = UDim2.fromOffset(260, 340)
Editor.Position = UDim2.new(0, 220, 0, 0)
Editor.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
Editor.Visible = false
Editor.Active = true
Editor.Draggable = true
Editor.Parent = Panel
Instance.new("UICorner", Editor).CornerRadius = UDim.new(0, 10)

local ETitle = Instance.new("TextLabel")
ETitle.Size = UDim2.new(1, 0, 0, 22)
ETitle.BackgroundTransparency = 1
ETitle.Text = "COMBO EDITOR"
ETitle.TextColor3 = Color3.fromRGB(230, 230, 235)
ETitle.Font = Enum.Font.GothamBold
ETitle.TextSize = 12
ETitle.Parent = Editor

local NameBox = Instance.new("TextBox")
NameBox.Size = UDim2.new(1, -16, 0, 24)
NameBox.Position = UDim2.new(0, 8, 0, 24)
NameBox.PlaceholderText = "combo name (e.g. Godhuman build)"
NameBox.Text = ""
NameBox.TextColor3 = Color3.fromRGB(255, 255, 255)
NameBox.PlaceholderColor3 = Color3.fromRGB(130, 130, 140)
NameBox.Font = Enum.Font.Gotham
NameBox.TextSize = 12
NameBox.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
NameBox.Parent = Editor
Instance.new("UICorner", NameBox).CornerRadius = UDim.new(0, 6)

local StepsFrame = Instance.new("ScrollingFrame")
StepsFrame.Size = UDim2.new(1, -16, 1, -172)
StepsFrame.Position = UDim2.new(0, 8, 0, 54)
StepsFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
StepsFrame.BorderSizePixel = 0
StepsFrame.ScrollBarThickness = 4
StepsFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
StepsFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
StepsFrame.Parent = Editor
Instance.new("UICorner", StepsFrame).CornerRadius = UDim.new(0, 6)

local stepsLayout = Instance.new("UIListLayout")
stepsLayout.Padding = UDim.new(0, 4)
stepsLayout.Parent = StepsFrame

local KEY_LIST = {"Z","X","C","V","F","T","Q","E","R"}
local DELAYS   = {0.1, 0.15, 0.2, 0.25, 0.3, 0.4, 0.5, 0.75, 1.0}
local draftSteps = {}

local WColors = {
    ["None"]      = Color3.fromRGB(90, 90, 100),
    ["Melee"]     = Color3.fromRGB(200, 150, 60),
    ["Blox Fruit"]= Color3.fromRGB(150, 80, 200),
    ["Sword"]     = Color3.fromRGB(80, 160, 220),
    ["Gun"]       = Color3.fromRGB(80, 200, 120),
}

local function refreshStepsList()
    for _, c in ipairs(StepsFrame:GetChildren()) do
        if c:IsA("Frame") then c:Destroy() end
    end
    for i, step in ipairs(draftSteps) do
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -8, 0, 24)
        row.BackgroundColor3 = Color3.fromRGB(50, 50, 58)
        row.Parent = StepsFrame
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 5)

        local wBtn = Instance.new("TextButton")
        wBtn.Size = UDim2.new(0, 72, 1, -6)
        wBtn.Position = UDim2.new(0, 4, 0, 3)
        wBtn.Text = step.weapon
        wBtn.TextColor3 = Color3.fromRGB(255,255,255)
        wBtn.Font = Enum.Font.GothamBold
        wBtn.TextSize = 10
        wBtn.BackgroundColor3 = WColors[step.weapon] or Color3.fromRGB(90,90,100)
        wBtn.Parent = row
        Instance.new("UICorner", wBtn).CornerRadius = UDim.new(0, 5)
        local wi = table.find(WEAPON_TYPES, step.weapon) or 1
        wBtn.MouseButton1Click:Connect(function()
            wi = (wi % #WEAPON_TYPES) + 1
            step.weapon = WEAPON_TYPES[wi]
            wBtn.Text = step.weapon
            wBtn.BackgroundColor3 = WColors[step.weapon]
        end)

        local keyBtn = Instance.new("TextButton")
        keyBtn.Size = UDim2.new(0, 32, 1, -6)
        keyBtn.Position = UDim2.new(0, 80, 0, 3)
        keyBtn.Text = step.key
        keyBtn.TextColor3 = Color3.fromRGB(255,255,255)
        keyBtn.Font = Enum.Font.GothamBold
        keyBtn.TextSize = 12
        keyBtn.BackgroundColor3 = Color3.fromRGB(80, 80, 90)
        keyBtn.Parent = row
        Instance.new("UICorner", keyBtn).CornerRadius = UDim.new(0, 5)
        local ki = table.find(KEY_LIST, step.key) or 1
        keyBtn.MouseButton1Click:Connect(function()
            ki = (ki % #KEY_LIST) + 1
            step.key = KEY_LIST[ki]
            keyBtn.Text = step.key
        end)

        local dBtn = Instance.new("TextButton")
        dBtn.Size = UDim2.new(0, 48, 1, -6)
        dBtn.Position = UDim2.new(0, 116, 0, 3)
        dBtn.Text = "+" .. step.delay .. "s"
        dBtn.TextColor3 = Color3.fromRGB(255,255,255)
        dBtn.Font = Enum.Font.Gotham
        dBtn.TextSize = 11
        dBtn.BackgroundColor3 = Color3.fromRGB(80, 80, 90)
        dBtn.Parent = row
        Instance.new("UICorner", dBtn).CornerRadius = UDim.new(0, 5)
        local di = table.find(DELAYS, step.delay) or 5
        dBtn.MouseButton1Click:Connect(function()
            di = (di % #DELAYS) + 1
            step.delay = DELAYS[di]
            dBtn.Text = "+" .. step.delay .. "s"
        end)

        local del = Instance.new("TextButton")
        del.Size = UDim2.new(0, 24, 1, -6)
        del.Position = UDim2.new(1, -28, 0, 3)
        del.Text = "X"
        del.TextColor3 = Color3.fromRGB(255,120,120)
        del.Font = Enum.Font.GothamBold
        del.TextSize = 11
        del.BackgroundColor3 = Color3.fromRGB(90, 40, 40)
        del.Parent = row
        Instance.new("UICorner", del).CornerRadius = UDim.new(0, 5)
        del.MouseButton1Click:Connect(function()
            table.remove(draftSteps, i)
            refreshStepsList()
        end)
    end
end

local AddStepBtn = Instance.new("TextButton")
AddStepBtn.Size = UDim2.new(1, -16, 0, 26)
AddStepBtn.Position = UDim2.new(0, 8, 1, -104)
AddStepBtn.Text = "+ ADD STEP"
AddStepBtn.TextColor3 = Color3.fromRGB(255,255,255)
AddStepBtn.Font = Enum.Font.GothamBold
AddStepBtn.TextSize = 12
AddStepBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
AddStepBtn.Parent = Editor
Instance.new("UICorner", AddStepBtn).CornerRadius = UDim.new(0, 6)
AddStepBtn.MouseButton1Click:Connect(function()
    table.insert(draftSteps, {weapon = "Melee", key = "Z", delay = 0.25})
    refreshStepsList()
end)

local SaveBtn = Instance.new("TextButton")
SaveBtn.Size = UDim2.new(1, -16, 0, 28)
SaveBtn.Position = UDim2.new(0, 8, 1, -68)
SaveBtn.Text = "SAVE COMBO"
SaveBtn.TextColor3 = Color3.fromRGB(255,255,255)
SaveBtn.Font = Enum.Font.GothamBold
SaveBtn.TextSize = 13
SaveBtn.BackgroundColor3 = Color3.fromRGB(40, 160, 70)
SaveBtn.Parent = Editor
Instance.new("UICorner", SaveBtn).CornerRadius = UDim.new(0, 6)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(1, -16, 0, 26)
CloseBtn.Position = UDim2.new(0, 8, 1, -34)
CloseBtn.Text = "CLOSE"
CloseBtn.TextColor3 = Color3.fromRGB(255,255,255)
CloseBtn.Font = Enum.Font.Gotham
CloseBtn.TextSize = 12
CloseBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 75)
CloseBtn.Parent = Editor
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

local function refreshComboLabel()
    ComboLbl.Text = "combo: " .. tostring(selectedCombo)
    ComboMid.Text = tostring(selectedCombo)
end

SaveBtn.MouseButton1Click:Connect(function()
    local name = NameBox.Text
    if name == "" or #draftSteps == 0 then return end
    local saved = {}
    for _, s in ipairs(draftSteps) do
        saved[#saved + 1] = {weapon = s.weapon, key = s.key, delay = s.delay}
    end
    Combos[name] = saved
    refreshComboNames()
    selectedCombo = name
    refreshComboLabel()
    saveCombos()
    Editor.Visible = false
end)

CloseBtn.MouseButton1Click:Connect(function()
    Editor.Visible = false
end)

EditBtn.MouseButton1Click:Connect(function()
    draftSteps = {}
    if selectedCombo and Combos[selectedCombo] then
        for _, s in ipairs(Combos[selectedCombo]) do
            draftSteps[#draftSteps + 1] = {
                weapon = s.weapon or "None",
                key = s.key,
                delay = s.delay,
            }
        end
        NameBox.Text = selectedCombo
    else
        NameBox.Text = ""
    end
    refreshStepsList()
    Editor.Visible = true
end)

local function cycleCombo(dir)
    if #comboNames == 0 then return end
    local idx = table.find(comboNames, selectedCombo) or 1
    idx = idx + dir
    if idx > #comboNames then idx = 1 end
    if idx < 1 then idx = #comboNames end
    selectedCombo = comboNames[idx]
    refreshComboLabel()
end
PrevBtn.MouseButton1Click:Connect(function() cycleCombo(-1) end)
NextBtn.MouseButton1Click:Connect(function() cycleCombo(1) end)

DelBtn.MouseButton1Click:Connect(function()
    if selectedCombo and Combos[selectedCombo] then
        Combos[selectedCombo] = nil
        refreshComboNames()
        selectedCombo = comboNames[1]
        refreshComboLabel()
        saveCombos()
    end
end)

-- ══ AIMBOT ════════════════════════════════════════════════════
local locked = nil

local function aliveRoot(p)
    if p == lp then return nil end
    local c = p.Character
    if not c then return nil end
    local hrp = c:FindFirstChild("HumanoidRootPart")
    local hum = c:FindFirstChildOfClass("Humanoid")
    if hrp and hum and hum.Health > 0 then return hrp end
    return nil
end

local function myRoot()
    local c = lp.Character
    if not c then return nil end
    return c:FindFirstChild("HumanoidRootPart")
end

local function pickByCursorRay()
    local mousePos = UserInputService:GetMouseLocation()
    local ray = cam:ViewportPointToRay(mousePos.X, mousePos.Y)
    local exclude = {}
    if lp.Character then exclude[#exclude + 1] = lp.Character end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = exclude
    local hit = workspace:Raycast(ray.Origin, ray.Direction * CFG.MaxRange, params)
    if hit then
        local model = hit.Instance:FindFirstAncestorOfClass("Model")
        if model then
            local p = Players:GetPlayerFromCharacter(model)
            if p and aliveRoot(p) then return p end
        end
    end
    return nil
end

local function pickByScreenDistance()
    local mousePos = UserInputService:GetMouseLocation()
    local mr = myRoot()
    if not mr then return nil end
    local best, bestPx
    for _, p in ipairs(Players:GetPlayers()) do
        local hrp = aliveRoot(p)
        if hrp then
            local dist = (hrp.Position - mr.Position).Magnitude
            if dist <= CFG.MaxRange then
                local screenPos, onScreen = cam:WorldToViewportPoint(hrp.Position)
                if onScreen then
                    local radius = math.clamp(
                        CFG.CursorRadius * (40 / math.max(dist, 1)),
                        35, CFG.CursorRadius
                    )
                    local dx, dy = screenPos.X - mousePos.X, screenPos.Y - mousePos.Y
                    local px = math.sqrt(dx * dx + dy * dy)
                    if px <= radius and (not bestPx or px < bestPx) then
                        best, bestPx = p, px
                    end
                end
            end
        end
    end
    return best
end

AimBtn.MouseButton1Click:Connect(function()
    CFG.AimEnabled = not CFG.AimEnabled
    if not CFG.AimEnabled then locked = nil end
    setState(AimBtn, CFG.AimEnabled, "AIM: ON", "AIM: OFF")
end)

-- ══ COMBO PLAYER ══════════════════════════════════════════════
local macroToken = 0

local function pressKey(keyName)
    local kc = Enum.KeyCode[keyName]
    if not kc then return end
    VirtualInputManager:SendKeyEvent(true, kc, false, game)
    task.wait(0.05)
    VirtualInputManager:SendKeyEvent(false, kc, false, game)
end

local function playCombo(name, token)
    local steps = Combos[name]
    if not steps then return end
    currentEquipped = nil

    for i, step in ipairs(steps) do
        if token ~= macroToken then return end

        if step.weapon and step.weapon ~= "None" then
            local ok = equipWeaponType(step.weapon)
            if ok then
                StatusLbl.Text = step.weapon .. " equipped"
                task.wait(CFG.EquipWait)
            else
                StatusLbl.Text = "no " .. step.weapon .. " in backpack!"
            end
        end

        if token ~= macroToken then return end

        pressKey(step.key)
        task.wait(step.delay)
    end

    StatusLbl.Text = "combo done"
end

local function fireCombo()
    macroToken = macroToken + 1
    task.spawn(playCombo, selectedCombo, macroToken)
end

local function toggleAuto()
    CFG.AutoCombo = not CFG.AutoCombo
    setState(AutoBtn, CFG.AutoCombo, "AUTO: ON (H)", "AUTO: OFF (H)")
    if CFG.AutoCombo then
        macroToken = macroToken + 1
        local myToken = macroToken
        local name = selectedCombo
        task.spawn(function()
            while CFG.AutoCombo and myToken == macroToken do
                playCombo(name, myToken)
                task.wait(0.1)
            end
        end)
    else
        macroToken = macroToken + 1
        StatusLbl.Text = ""
    end
end

PlayBtn.MouseButton1Click:Connect(fireCombo)
AutoBtn.MouseButton1Click:Connect(toggleAuto)

-- ══ KEYBINDS ══════════════════════════════════════════════════
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == CFG.KeyPlay then
        fireCombo()
    elseif input.KeyCode == CFG.KeyAuto then
        toggleAuto()
    end
end)

-- ══ MINIMIZE / MAXIMIZE ═══════════════════════════════════════
local isMinimized = false
local EditorWasOpen = false

MinBtn.MouseButton1Click:Connect(function()
    isMinimized = true
    EditorWasOpen = Editor.Visible
    Panel.Visible = false
    MiniBtn.Visible = true
end)

MiniBtn.MouseButton1Click:Connect(function()
    isMinimized = false
    MiniBtn.Visible = false
    Panel.Visible = true
    Editor.Visible = EditorWasOpen
end)

-- ══ AIM LOOP ══════════════════════════════════════════════════
RunService.RenderStepped:Connect(function()
    if not CFG.AimEnabled then return end
    local mr = myRoot()
    if not mr then locked = nil return end

    if locked then
        local hrp = aliveRoot(locked)
        if not hrp or (hrp.Position - mr.Position).Magnitude > CFG.MaxRange then
            locked = nil
        end
    end

    locked = pickByCursorRay() or pickByScreenDistance()
    if not locked then return end
    local hrp = aliveRoot(locked)
    if not hrp then return end

    local goal = CFrame.lookAt(cam.CFrame.Position, hrp.Position)
    cam.CFrame = cam.CFrame:Lerp(goal, CFG.AimSpeed)
end)

showTab("aim")
print("[Aim+Combo] tabbed UI loaded — G = combo, H = auto — " .. #comboNames .. " combo(s)")
