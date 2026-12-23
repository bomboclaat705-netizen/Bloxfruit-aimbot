--[[
    Aimbot + Custom Combo Builder for Blox Fruits
    Works on Medium / any full UNC executor

    UI:
      • AIM: ON/OFF       — cursor-locked camera aim
      • PLAY              — runs the selected combo once
      • AUTO: ON/OFF      — loops the selected combo
      • COMBO LIST        — dropdown of your saved combos
      • [+ NEW COMBO]     — opens the editor to build a new one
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
    -- aimbot
    CursorRadius = 140,
    MaxRange     = 400,
    AimSpeed     = 0.35,
    AimEnabled   = false,

    -- where saved combos persist (most executors allow writefile)
    SaveFile = "aimcombo_combos.json",
}
-- ──────────────────────────────────────────────────────────────

-- ══ SAVE / LOAD ═══════════════════════════════════════════════
-- combos[name] = { {key="Z", delay=0.25, hold=0.05}, ... }
local Combos = {}
local selectedCombo = nil

local function saveCombos()
    if writefile then
        pcall(function()
            writefile(CFG.SaveFile, HttpService:JSONEncode(Combos))
        end)
    end
end

local function loadCombos()
    if readfile and isfile and isfile(CFG.SaveFile) then
        pcall(function()
            Combos = HttpService:JSONDecode(readfile(CFG.SaveFile))
        end)
    end
    -- starter combo so there's something to play out of the box
    if not next(Combos) then
        Combos["Default Z-X-C-V"] = {
            {key = "Z", delay = 0.25, hold = 0.05},
            {key = "X", delay = 0.35, hold = 0.05},
            {key = "C", delay = 0.30, hold = 0.05},
            {key = "V", delay = 0.50, hold = 0.05},
        }
        saveCombos()
    end
end

local comboNames = {}
local function refreshComboNames()
    comboNames = {}
    for name in pairs(Combos) do
        table.insert(comboNames, name)
    end
    table.sort(comboNames)
end

loadCombos()
refreshComboNames()
selectedCombo = comboNames[1]

-- ══ UI ════════════════════════════════════════════════════════
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AimMacroUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = lp:WaitForChild("PlayerGui")

local Panel = Instance.new("Frame")
Panel.Size = UDim2.fromOffset(190, 262)
Panel.Position = UDim2.new(0, 20, 0.5, -131)
Panel.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
Panel.BackgroundTransparency = 0.15
Panel.Active = true
Panel.Draggable = true
Panel.Parent = ScreenGui
Instance.new("UICorner", Panel).CornerRadius = UDim.new(0, 10)

local Stroke = Instance.new("UIStroke")
Stroke.Thickness = 2
Stroke.Color = Color3.fromRGB(90, 90, 100)
Stroke.Parent = Panel

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 24)
Title.BackgroundTransparency = 1
Title.Text = "AIM + COMBO"
Title.TextColor3 = Color3.fromRGB(230, 230, 235)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.Parent = Panel

local function makeButton(name, text, y, h)
    local b = Instance.new("TextButton")
    b.Name = name
    b.Size = UDim2.new(1, -16, 0, h or 30)
    b.Position = UDim2.new(0, 8, 0, y)
    b.Text = text
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.BackgroundColor3 = Color3.fromRGB(70, 70, 75)
    b.AutoButtonColor = true
    b.Parent = Panel
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    return b
end

local AimBtn   = makeButton("AimBtn",   "AIM: OFF", 28)
local ComboLbl = Instance.new("TextLabel")
ComboLbl.Size = UDim2.new(1, -16, 0, 18)
ComboLbl.Position = UDim2.new(0, 8, 0, 62)
ComboLbl.BackgroundTransparency = 1
ComboLbl.Text = "combo: " .. tostring(selectedCombo)
ComboLbl.TextColor3 = Color3.fromRGB(180, 180, 190)
ComboLbl.Font = Enum.Font.Gotham
ComboLbl.TextSize = 11
ComboLbl.TextXAlignment = Enum.TextXAlignment.Left
ComboLbl.Parent = Panel

local PrevBtn = makeButton("PrevBtn", "<", 84, 28)
PrevBtn.Size = UDim2.new(0, 30, 0, 28)
local NextBtn = makeButton("NextBtn", ">", 84, 28)
NextBtn.Size = UDim2.new(0, 30, 0, 28)
NextBtn.Position = UDim2.new(1, -38, 0, 84)

local PlayBtn = makeButton("PlayBtn", "PLAY", 118)
local AutoBtn = makeButton("AutoBtn", "AUTO: OFF", 152)
local EditBtn = makeButton("EditBtn", "+ NEW COMBO", 186)
local DelBtn  = makeButton("DelBtn",  "DELETE COMBO", 220)
DelBtn.BackgroundColor3 = Color3.fromRGB(110, 45, 45)

-- ══ COMBO EDITOR (overlay) ════════════════════════════════════
local Editor = Instance.new("Frame")
Editor.Size = UDim2.fromOffset(240, 330)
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

-- name field
local NameBox = Instance.new("TextBox")
NameBox.Size = UDim2.new(1, -16, 0, 24)
NameBox.Position = UDim2.new(0, 8, 0, 24)
NameBox.PlaceholderText = "combo name (e.g. Kitsune build)"
NameBox.Text = ""
NameBox.TextColor3 = Color3.fromRGB(255, 255, 255)
NameBox.PlaceholderColor3 = Color3.fromRGB(130, 130, 140)
NameBox.Font = Enum.Font.Gotham
NameBox.TextSize = 12
NameBox.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
NameBox.Parent = Editor
Instance.new("UICorner", NameBox).CornerRadius = UDim.new(0, 6)

-- steps list
local StepsFrame = Instance.new("ScrollingFrame")
StepsFrame.Size = UDim2.new(1, -16, 1, -160)
StepsFrame.Position = UDim2.new(0, 8, 0, 54)
StepsFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
StepsFrame.BorderSizePixel = 0
StepsFrame.ScrollBarThickness = 4
StepsFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
StepsFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
StepsFrame.Parent = Editor
Instance.new("UICorner", StepsFrame).CornerRadius = UDim.new(0, 6)

local stepsLayout = Instance.new("UIListLayout")
stepsLayout.Padding = UDim.new(0, 4)
stepsLayout.Parent = StepsFrame

local KEY_LIST = {"Z","X","C","V","F","T","Q","E","R","M1"}
local DELAYS   = {0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.4, 0.5, 0.75, 1.0}

local draftSteps = {}  -- while editing: {key="Z", delay=0.25}

local function refreshStepsList()
    for _, c in ipairs(StepsFrame:GetChildren()) do
        if c:IsA("TextButton") or c:IsA("Frame") then c:Destroy() end
    end
    for i, step in ipairs(draftSteps) do
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -8, 0, 24)
        row.BackgroundColor3 = Color3.fromRGB(50, 50, 58)
        row.Parent = StepsFrame
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 5)

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(0, 60, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = "Step " .. i
        lbl.TextColor3 = Color3.fromRGB(180,180,190)
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 11
        lbl.Parent = row

        local keyBtn = Instance.new("TextButton")
        keyBtn.Size = UDim2.new(0, 34, 1, -6)
        keyBtn.Position = UDim2.new(0, 62, 0, 3)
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
        dBtn.Size = UDim2.new(0, 52, 1, -6)
        dBtn.Position = UDim2.new(0, 100, 0, 3)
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
AddStepBtn.Position = UDim2.new(0, 8, 1, -100)
AddStepBtn.Text = "+ ADD STEP"
AddStepBtn.TextColor3 = Color3.fromRGB(255,255,255)
AddStepBtn.Font = Enum.Font.GothamBold
AddStepBtn.TextSize = 12
AddStepBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
AddStepBtn.Parent = Editor
Instance.new("UICorner", AddStepBtn).CornerRadius = UDim.new(0, 6)
AddStepBtn.MouseButton1Click:Connect(function()
    table.insert(draftSteps, {key = "Z", delay = 0.25})
    refreshStepsList()
end)

local SaveBtn = Instance.new("TextButton")
SaveBtn.Size = UDim2.new(1, -16, 0, 28)
SaveBtn.Position = UDim2.new(0, 8, 1, -66)
SaveBtn.Text = "SAVE COMBO"
SaveBtn.TextColor3 = Color3.fromRGB(255,255,255)
SaveBtn.Font = Enum.Font.GothamBold
SaveBtn.TextSize = 13
SaveBtn.BackgroundColor3 = Color3.fromRGB(40, 160, 70)
SaveBtn.Parent = Editor
Instance.new("UICorner", SaveBtn).CornerRadius = UDim.new(0, 6)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(1, -16, 0, 26)
CloseBtn.Position = UDim2.new(0, 8, 1, -32)
CloseBtn.Text = "CLOSE"
CloseBtn.TextColor3 = Color3.fromRGB(255,255,255)
CloseBtn.Font = Enum.Font.Gotham
CloseBtn.TextSize = 12
CloseBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 75)
CloseBtn.Parent = Editor
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

local function refreshComboLabel()
    ComboLbl.Text = "combo: " .. tostring(selectedCombo)
end

SaveBtn.MouseButton1Click:Connect(function()
    local name = NameBox.Text
    if name == "" or #draftSteps == 0 then return end
    if Combos[name] then
        -- appending to existing? just overwrite
    end
    local saved = {}
    for _, s in ipairs(draftSteps) do
        saved[#saved + 1] = {key = s.key, delay = s.delay, hold = 0.05}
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
    -- if a combo is selected, load it for editing (rename to edit)
    draftSteps = {}
    if selectedCombo and Combos[selectedCombo] then
        for _, s in ipairs(Combos[selectedCombo]) do
            draftSteps[#draftSteps + 1] = {key = s.key, delay = s.delay}
        end
        NameBox.Text = selectedCombo
    else
        NameBox.Text = ""
    end
    refreshStepsList()
    Editor.Visible = true
end)

-- combo cycling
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

local function setState(btn, on, onText, offText)
    if on then
        btn.Text = onText
        btn.BackgroundColor3 = Color3.fromRGB(40, 160, 70)
    else
        btn.Text = offText
        btn.BackgroundColor3 = Color3.fromRGB(70, 70, 75)
    end
end

AimBtn.MouseButton1Click:Connect(function()
    CFG.AimEnabled = not CFG.AimEnabled
    if not CFG.AimEnabled then locked = nil end
    setState(AimBtn, CFG.AimEnabled, "AIM: ON", "AIM: OFF")
end)

-- ══ COMBO PLAYER ══════════════════════════════════════════════
local macroToken = 0

local function keyNameToKeyCode(name)
    if name == "M1" then return nil end  -- handled separately
    local kc = Enum.KeyCode[name]
    return kc
end

local function pressStep(step)
    if step.key == "M1" then
        -- mouse click
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
        task.wait(step.hold or 0.05)
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
    else
        local kc = keyNameToKeyCode(step.key)
        if kc then
            VirtualInputManager:SendKeyEvent(true, kc, false, game)
            task.wait(step.hold or 0.05)
            VirtualInputManager:SendKeyEvent(false, kc, false, game)
        end
    end
end

local function playCombo(name, token)
    local steps = Combos[name]
    if not steps then return end
    for _, step in ipairs(steps) do
        if token ~= macroToken then return end
        pressStep(step)
        task.wait(step.delay)
    end
end

PlayBtn.MouseButton1Click:Connect(function()
    macroToken = macroToken + 1
    task.spawn(playCombo, selectedCombo, macroToken)
end)

AutoBtn.MouseButton1Click:Connect(function()
    CFG.AutoCombo = not CFG.AutoCombo
    setState(AutoBtn, CFG.AutoCombo, "AUTO: ON", "AUTO: OFF")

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
    end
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

print("[Aim+Combo] loaded — " .. #comboNames .. " combo(s) available")
