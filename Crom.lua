            go.MouseButton1Click:Connect(function()
                teleportTo(pos)
                -- əvvəlki mövqeyə qayıtmaq üçün saxla
                local char = LP.Character
                if char and char:FindFirstChild("HumanoidRootPart") then
                    LastPosition = char.HumanoidRootPart.CFrame
                end
            end)

            local del = Instance.new("TextButton")
            del.Size = UDim2.new(0, 34, 0, 26)
            del.Position = UDim2.new(1, -34, 0.5, -13)
            del.BackgroundColor3 = Color3.fromRGB(220,60,60)
            del.Text = "✕"
            del.TextColor3 = Color3.fromRGB(255,255,255)
            del.Font = Enum.Font.GothamBold
            del.TextSize = 14
            del.Parent = r
            local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(0,6); dc.Parent = del

            del.MouseButton1Click:Connect(function()
                SavedPositions[idx] = nil
                refreshList()
            end)
        end
        scroll.CanvasSize = UDim2.new(0, 0, 0, #scroll:GetChildren() * 38)
    end

    saveBtn.MouseButton1Click:Connect(function()
        local char = LP.Character
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local name = "Yer " .. tostring(#SavedPositions + 1)
        SavedPositions[name] = hrp.CFrame
        refreshList()
        notify("📌 Məkan", "Mövcud yer saxlanıldı: " .. name)
    end)

    refreshList()
end

--============================================================
-- SPECIAL: "API" (sənin istədiyin xüsusi teleport düyməsi)
-- Məqsəd: bir düymə basanda -> başqa oyunçuya teleport et,
-- sonra tez geri qayıt
--============================================================
local function getNearestPlayer()
    local char = LP.Character
    if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end

    local best, bestDist = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local p = plr.Character:FindFirstChild("HumanoidRootPart")
            if p then
                local d = (p.Position - hrp.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    best = plr
                end
            end
        end
    end
    return best
end

local function stealPlayerOnce(targetPlr)
    local char = LP.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    if not targetPlr or not targetPlr.Character then return end
    local tHrp = targetPlr.Character:FindFirstChild("HumanoidRootPart")
    if not tHrp then return end

    local originalPos = hrp.CFrame
    -- Target oyunçunun yanına (2 stud geri) teleport
    local offset = tHrp.CFrame.LookVector * -3 + Vector3.new(0, 0, 0)
    hrp.CFrame = tHrp.CFrame + offset

    -- Brainrotu götürmək üçün avtomatik E düyməsi (?)
    -- Burada sadə interaksiya:
    task.wait(0.15)
    local vim = game:GetService("VirtualInputManager")
    pcall(function()
        vim:SendKeyEvent(true, Enum.KeyCode.E, false, game)
        task.wait(0.05)
        vim:SendKeyEvent(false, Enum.KeyCode.E, false, game)
    end)

    task.wait(0.2)
    -- Geri qayıt
    hrp.CFrame = originalPos
end

--============================================================
-- PAGES: BRAINROT BİLDİRİŞ
--============================================================
local Brainrot = {
    nodes = {},
    minValue = Config.minValue,
    soundEnabled = Config.soundEnabled,
    scanning = false,
}

local function createBeep()
    if not SoundService:FindFirstChild("RainbowBeep") then
        local snd = Instance.new("Sound")
        snd.Name = "RainbowBeep"
        snd.SoundId = "rbxassetid://12221967" -- ping
        snd.Volume = 0.6
        snd.Parent = SoundService
    end
    return SoundService.RainbowBeep
end

local function parseValue(text)
    if not text or text == "" then return 0 end
    text = text:upper():gsub("%s", "")
    local multipliers = { K = 1e3, M = 1e6, B = 1e9, T = 1e12, QA = 1e15, QI = 1e18 }
    for suffix, mult in pairs(multipliers) do
        local num = text:match("([%d%.]+)" .. suffix)
        if num then return tonumber(num) * mult end
    end
    return tonumber(text) or 0
end

local function scanBrainrots()
    if Brainrot.scanning then return end
    Brainrot.scanning = true
    local found = {}
    local seen = {}

    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") or obj:IsA("Model") then
            -- Model-i götür
            local model = obj:IsA("Model") and obj or obj:FindFirstAncestorOfClass("Model")
            if model and not seen[model] then
                seen[model] = true
                for _, desc in ipairs(model:GetDescendants()) do
                    if desc:IsA("StringValue") or desc:IsA("TextLabel") then
                        local name = desc:IsA("StringValue") and desc.Name or desc.Text
                        -- qiymət axtar
                        local valStr = ""
                        if desc:IsA("StringValue") then
                            valStr = desc.Value
                        end
                        if valStr ~= "" then
                            local val = parseValue(valStr)
                            if val >= Brainrot.minValue then
                                table.insert(found, {
                                    name = name or model.Name,
                                    value = val,
                                    model = model,
                                })
                            end
                        end
                    end
                end
            end
        end
    end

    Brainrot.scanning = false
    return found
end

local function runBrainrotLoop()
    task.spawn(function()
        while true do
            task.wait(1.5)
            local found = scanBrainrots()
            if found and #found > 0 then
                -- Ən yüksək qiyməti tap
                table.sort(found, function(a,b) return a.value > b.value end)
                local top = found[1]
                if top then
                    -- Bildiriş göstər
                    local toast = CoreGui:FindFirstChild("RAINBOT_NOTIFY")
                    if toast then toast:Destroy() end

                    local f = Instance.new("Frame")
                    f.Name = "RAINBOT_NOTIFY"
                    f.Size = UDim2.new(0, 320, 0, 90)
                    f.Position = UDim2.new(1, 340, 0, 100)
                    f.BackgroundColor3 = Color3.fromRGB(20, 22, 35)
                    f.BackgroundTransparency = 0.15
                    f.BorderSizePixel = 0
                    f.Parent = CoreGui

                    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0,12); c.Parent = f
                    local s = Instance.new("UIStroke"); s.Thickness = 2; s.Parent = f

                    local title = Instance.new("TextLabel")
                    title.Size = UDim2.new(1, -16, 0, 24)
                    title.Position = UDim2.new(0, 10, 0, 6)
                    title.BackgroundTransparency = 1
                    title.Text = "🧠 YÜKSƏK DƏYƏR!"
                    title.TextColor3 = Color3.fromRGB(255,220,100)
                    title.Font = Enum.Font.GothamBold
                    title.TextSize = 14
                    title.TextXAlignment = Enum.TextXAlignment.Left
                    title.Parent = f

                    local nm = Instance.new("TextLabel")
                    nm.Size = UDim2.new(1, -16, 0, 22)
                    nm.Position = UDim2.new(0, 10, 0, 30)
                    nm.BackgroundTransparency = 1
                    nm.Text = top.name
                    nm.TextColor3 = Color3.fromRGB(255,255,255)
                    nm.Font = Enum.Font.GothamBold
                    nm.TextSize = 15
                    nm.TextXAlignment = Enum.TextXAlignment.Left
                    nm.Parent = f

                    local val = Instance.new("TextLabel")
                    val.Size = UDim2.new(1, -16, 0, 24)
                    val.Position = UDim2.new(0, 10, 0, 54)
                    val.BackgroundTransparency = 1
                    val.Text = "💰 " .. formatNumber(top.value)
                    val.TextColor3 = Color3.fromRGB(80,255,140)
                    val.Font = Enum.Font.GothamBold
                    val.TextSize = 16
                    val.TextXAlignment = Enum.TextXAlignment.Left
                    val.Parent = f

                    -- RGB stroke
                    RunService.RenderStepped:Connect(function()
                        if not f.Parent then return end
                        if Config.rgbEnabled then
                            s.Color = Color3.fromHSV((tick()*0.5)%1, 0.9, 1)
                        else
                            s.Color = Color3.fromRGB(80, 255, 140)
                        end
                    end)

                    -- Slayd animasiya
                    tween(f, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                        Position = UDim2.new(1, -340, 0, 100)
                    })
                    task.delay(4, function()
                        if f.Parent then
                            tween(f, TweenInfo.new(0.3), {
                                Position = UDim2.new(1, 340, 0, 100)
                            }).Completed:Connect(function() f:Destroy() end)
                        end
                    end)

                    -- Səs
                    if Brainrot.soundEnabled then
                        pcall(function()
                            local beep = createBeep()
                            beep:Play()
                        end)
                    end
                end
            end
        end
    end)
end

Pages.Brainrot = function()
    section("BRAINROT BİLDİRİŞ")

    -- Minimum qiymət slider
    makeSlider("Min. Qiymət (M)", 1, 1000, Brainrot.minValue / 1e6, function(v)
        Brainrot.minValue = v * 1e6
        Config.minValue = Brainrot.minValue
        saveConfig()
    end)

    toggleRow("🔔 Bildiriş səsi", Brainrot.soundEnabled, function(state)
        Brainrot.soundEnabled = state
        Config.soundEnabled = state
        saveConfig()
    end)

    section("🧠 DƏYƏRLİ PERSONAJLAR")

    local scanBtn = Instance.new("TextButton")
    scanBtn.Size = UDim2.new(1, 0, 0, 40)
    scanBtn.BackgroundColor3 = Color3.fromRGB(40,120,255)
    scanBtn.Text = "🔍 YENİDƏN SKAN ET"
    scanBtn.TextColor3 = Color3.fromRGB(255,255,255)
    scanBtn.Font = Enum.Font.GothamBold
    scanBtn.TextSize = 14
    scanBtn.Parent = Hub.Content
    local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0,8); sc.Parent = scanBtn

    local listFrame = Instance.new("Frame")
    listFrame.Size = UDim2.new(1, 0, 0, 200)
    listFrame.BackgroundColor3 = Color3.fromRGB(15,20,35)
    listFrame.BorderSizePixel = 0
    listFrame.Parent = Hub.Content
    local lfc = Instance.new("UICorner"); lfc.CornerRadius = UDim.new(0,8); lfc.Parent = listFrame

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -10, 1, -10)
    scroll.Position = UDim2.new(0, 5, 0, 5)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.Parent = listFrame

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll

    local function refreshBrainrotList()
        for _, c in ipairs(scroll:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        local found = scanBrainrots() or {}
        table.sort(found, function(a,b) return a.value > b.value end)

        for i, entry in ipairs(found) do
            local r = Instance.new("Frame")
            r.Size = UDim2.new(1, -8, 0, 34)
            r.BackgroundColor3 = Color3.fromRGB(25,30,48)
            r.BorderSizePixel = 0
            r.LayoutOrder = i
            r.Parent = scroll
            local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0,6); rc.Parent = r

            local nm = Instance.new("TextLabel")
            nm.Size = UDim2.new(1, -100, 1, 0)
            nm.Position = UDim2.new(0, 10, 0, 0)
            nm.BackgroundTransparency = 1
            nm.Text = entry.name
            nm.TextColor3 = Color3.fromRGB(220,230,255)
            nm.Font = Enum.Font.GothamSemibold
            nm.TextSize = 13
            nm.TextXAlignment = Enum.TextXAlignment.Left
            nm.Parent = r

            local vl = Instance.new("TextLabel")
            vl.Size = UDim2.new(0, 90, 1, 0)
            vl.Position = UDim2.new(1, -95, 0, 0)
            vl.BackgroundTransparency = 1
            vl.Text = "💰 " .. formatNumber(entry.value)
            vl.TextColor3 = entry.value >= 100e6 and Color3.fromRGB(255,215,0) or Color3.fromRGB(80,255,140)
            vl.Font = Enum.Font.GothamBold
            vl.TextSize = 13
            vl.TextXAlignment = Enum.TextXAlignment.Right
            vl.Parent = r
        end
        scroll.CanvasSize = UDim2.new(0, 0, 0, #found * 38)
    end

    scanBtn.MouseButton1Click:Connect(refreshBrainrotList)
    refreshBrainrotList()

    -- İlk loop başlat
    runBrainrotLoop()
end

--============================================================
-- PAGES: STATS / PERFORMANS
--============================================================
local Stats = { frames = 0, lastTime = tick(), fps = 0, ping = 0 }

RunService.RenderStepped:Connect(function()
    Stats.frames += 1
    local now = tick()
    if now - Stats.lastTime >= 1 then
        Stats.fps = Stats.frames
        Stats.frames = 0
        Stats.lastTime = now
        -- Ping
        local ok, p = pcall(function()
            return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
        end)
        if ok then Stats.ping = p end
    end
end)

Pages.Stats = function()
    section("📊 PERFORMANS")

    local fpsFrame = Instance.new("Frame")
    fpsFrame.Size = UDim2.new(1, 0, 0, 60)
    fpsFrame.BackgroundColor3 = Color3.fromRGB(25,30,48)
    fpsFrame.BorderSizePixel = 0
    fpsFrame.Parent = Hub.Content
    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0,8); fc.Parent = fpsFrame

    local fpsLbl = Instance.new("TextLabel")
    fpsLbl.Size = UDim2.new(0.5, 0, 1, 0)
    fpsLbl.Position = UDim2.new(0, 12, 0, 0)
    fpsLbl.BackgroundTransparency = 1
    fpsLbl.Text = "🎮 FPS: --"
    fpsLbl.TextColor3 = Color3.fromRGB(120,255,180)
    fpsLbl.Font = Enum.Font.GothamBold
    fpsLbl.TextSize = 18
    fpsLbl.TextXAlignment = Enum.TextXAlignment.Left
    fpsLbl.Parent = fpsFrame

    local pingLbl = Instance.new("TextLabel")
    pingLbl.Size = UDim2.new(0.5, -12, 1, 0)
    pingLbl.Position = UDim2.new(0.5, 0, 0, 0)
    pingLbl.BackgroundTransparency = 1
    pingLbl.Text = "📡 PING: --"
    pingLbl.TextColor3 = Color3.fromRGB(255,200,120)
    pingLbl.Font = Enum.Font.GothamBold
    pingLbl.TextSize = 18
    pingLbl.TextXAlignment = Enum.TextXAlignment.Right
    pingLbl.Parent = fpsFrame

    RunService.RenderStepped:Connect(function()
        if fpsLbl.Parent then
            fpsLbl.Text = "🎮 FPS: " .. Stats.fps
            pingLbl.Text = "📡 PING: " .. math.floor(Stats.ping) .. " ms"
        end
    end)

    section("⚡ PERFORMANS REJİMİ")
    toggleRow("🚀 Performans rejimi", Config.perfMode, function(state)
        Config.perfMode = state
        saveConfig()
    end)
end

--============================================================
-- PAGES: SETTINGS
--============================================================
Pages.Settings = function()
    section("🎨 RGB MÖVZUSU")

    toggleRow("🌈 RGB aktiv", Config.rgbEnabled, function(state)
        Config.rgbEnabled = state
        saveConfig()
    end)

    makeSlider("RGB Sürəti", 0.2, 3.0, Config.rgbSpeed, function(v)
        Config.rgbSpeed = v
        saveConfig()
    end)

    makeSlider("RGB Doyma", 0.2, 1.0, Config.rgbSaturation, function(v)
        Config.rgbSaturation = v
        saveConfig()
    end)

    section("📐 MENYU ÖLÇÜSÜ")
    makeSlider("Ölçü", 0.6, 1.4, Config.sizeScale, function(v)
        Config.sizeScale = v
        saveConfig()
        if Hub.applySize then Hub.applySize() end
    end)

    section("💾 PARAMETRLƏR")
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 44)
    row.BackgroundTransparency = 1
    row.Parent = Hub.Content

    local saveBtn = Instance.new("TextButton")
    saveBtn.Size = UDim2.new(0.5, -6, 0, 40)
    saveBtn.BackgroundColor3 = Color3.fromRGB(0,200,120)
    saveBtn.Text = "💾 SAXLA"
    saveBtn.TextColor3 = Color3.fromRGB(255,255,255)
    saveBtn.Font = Enum.Font.GothamBold
    saveBtn.TextSize = 14
    saveBtn.Parent = row
    local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0,8); sc.Parent = saveBtn

    local resetBtn = Instance.new("TextButton")
    resetBtn.Size = UDim2.new(0.5, -6, 0, 40)
    resetBtn.Position = UDim2.new(0.5, 6, 0, 0)
    resetBtn.BackgroundColor3 = Color3.fromRGB(200,100,60)
    resetBtn.Text = "↺ SIFIRLA"
    resetBtn.TextColor3 = Color3.fromRGB(255,255,255)
    resetBtn.Font = Enum.Font.GothamBold
    resetBtn.TextSize = 14
    resetBtn.Parent = row
    local rsc = Instance.new("UICorner"); rsc.CornerRadius = UDim.new(0,8); rsc.Parent = resetBtn

    saveBtn.MouseButton1Click:Connect(function()
        saveConfig()
        notify("💾 Parametrlər", "Yadda saxlanıldı")
    end)

    resetBtn.MouseButton1Click:Connect(function()
        for k, v in pairs(defaultConfig) do
            Config[k] = v
        end
        saveConfig()
        if Hub.applySize then Hub.applySize() end
        notify("↺ Sıfırlandı", "Parametrlər default vəziyyətə qaytarıldı")
    end)
end

--============================================================
-- XÜSUSİ "QOŞUL" DÜYMƏSİ (istədiyin xüsusi funksiya)
-- Bir düymə basanda: ən yaxın oyunçuya teleport et → E → geri qayıt
--============================================================
local function addStealButton()
    -- Fly tab-ının altına əlavə et
    local old = CoreGui:FindFirstChild("StealSpecialBtn")
    if old then old:Destroy() end

    local btn = Instance.new("TextButton")
    btn.Name = "StealSpecialBtn"
    btn.Size = UDim2.new(0, 70, 0, 70)
    btn.Position = UDim2.new(0, 20, 1, -100)
    btn.BackgroundColor3 = Color3.fromRGB(255, 40, 120)
    btn.BorderSizePixel = 0
    btn.Text = "⚡"
    btn.TextColor3 = Color3.fromRGB(255,255,255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 28
    btn.Parent = CoreGui

    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0,16); c.Parent = btn
    local s = Instance.new("UIStroke"); s.Thickness = 2; s.Parent = btn

    RunService.RenderStepped:Connect(function()
        if not btn.Parent then return end
        s.Color = Color3.fromHSV((tick()*0.7)%1, 0.9, 1)
    end)

    btn.MouseButton1Click:Connect(function()
        local target = getNearestPlayer()
        if target then
            notify("⚡ Xüsusi", "Teleport olunur: " .. target.Name)
            stealPlayerOnce(target)
        else
            notify("⚡ Xüsusi", "Yaxında başqa oyunçu yoxdur")
        end
    end)
end

addStealButton()

--============================================================
-- İLK TAB
--============================================================
task.wait(0.3)
switchTab("Fly")

--============================================================
-- CHARACTER RESPAWN (fly-ı yenidən qur)
--============================================================
LP.CharacterAdded:Connect(function(char)
    task.wait(1)
    if Fly.enabled then
        createFlyParts()
        local hum = char:FindFirstChild("Humanoid")
        if hum then hum.PlatformStand = true end
    end
end)

--============================================================
-- STARTUP BİLDİRİŞ
--============================================================
task.wait(1)
notify("🌈 RAINBOW ULTIMATE HUB", "Hazırdır! Açar: " .. VALID_KEY, 5)
