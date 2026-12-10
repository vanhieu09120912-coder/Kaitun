--=====================================================================
--  KAITUN BLOX FRUITS  •  ALL IN ONE   (standalone, v1.3)
--  Farm level / quest / fruit / stat / haki / chest / anti-afk
--  Không cần key, không load file ngoài. Chỉnh hết ở bảng Config.
--=====================================================================

if type(getgenv().KaitunDestroy) == "function" then
    pcall(getgenv().KaitunDestroy)
end

local Players            = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local StarterGui         = game:GetService("StarterGui")
local VirtualUser        = game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")
local TeleportService    = game:GetService("TeleportService")
local Workspace          = game:GetService("Workspace")
local TweenService       = game:GetService("TweenService")
local RunService         = game:GetService("RunService")

local LP   = Players.LocalPlayer
local unpackFn = table.unpack or unpack

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
local CommF   = Remotes and Remotes:WaitForChild("CommF_", 20)

--========================= CONFIG =========================
local Config = {
    Team              = "Pirates",     -- "Pirates" | "Marines"
    FucusOnLevel      = true,

    AutoFarm          = true,
    AutoQuest         = true,
    AutoAttack        = true,
    AutoStats         = true,
    AutoHaki          = true,
    AutoFightingStyle = true,
    AutoFruitSniper   = false,
    AutoChest         = false,
    AntiAFK           = true,
    AutoRejoin        = true,

    AutoReset         = true,          -- rơi khỏi map thì tự chết để hồi sinh
    FruitSniperDelay  = 8,             -- giây giữa 2 lượt quét trái
    AttackSpeed       = 0.05,          -- giây giữa 2 lần đánh (nhỏ hơn = nhanh hơn, quá nhỏ dễ bị kick)
    FastAttack        = true,          -- đánh nhanh qua remote của game (tự tắt nếu game không có)
    AttackRange       = 2,             -- lùi ra sau đám quái (stud)
    FarmHeight        = 5,             -- đứng cao hơn đám quái (stud), cao quá sẽ đánh hụt
    HitboxSize        = 40,            -- phóng to hitbox quái NPC (0 = tắt)
    HitRadius         = 60,            -- quái trong bán kính này đều bị đánh cùng lúc
    AutoBuso          = true,          -- tự bật Haki vũ trang khi farm
    NoClip            = true,          -- đi xuyên vật cản khi farm
    BringMob          = true,          -- gom quái cùng loại về 1 chỗ
    BringRadius       = 350,           -- gom quái trong bán kính này (stud)
    Weapon            = "Melee",       -- đánh thường bằng: "Melee" | "Sword" | "Blox Fruit"
    UseSkills         = false,         -- true = xả thêm skill Z X C V
    TweenSpeed        = 300,           -- tốc độ bay tới quái ở xa

    FruitSkills       = {"Z", "X", "C", "V"},

    -- tỉ lệ cộng điểm (%)
    Stats = {
        ["Melee"]       = 40,
        ["Defense"]     = 30,
        ["Sword"]       = 15,
        ["Gun"]         = 5,
        ["Demon Fruit"] = 10,
    },

    -- trái ưu tiên khi bật fruit sniper
    Fruits = {
        Primary = {"Dough-Dough", "Dragon-Dragon", "Buddha-Buddha"},
        Normal  = {"Flame-Flame", "Light-Light", "Magma-Magma"},
    },

    -- Bảng quest dự phòng: dùng khi chưa đọc được quest trên UI
    -- (mỗi dòng: { level, "tên quest = tên mob" })
    -- Bạn tự thêm dòng khi farm tới vùng mới, hoặc cứ nhận quest tay 1 lần,
    -- script sẽ tự nhớ tên và chạy lại quest đó mãi.
    QuestTable = {
        {1,   "Bandit"},
        {10,  "Monkey"},
        {15,  "Gorilla"},
        {30,  "Pirate"},
        {35,  "Brute"},
        {40,  "Desert Bandit"},
        {60,  "Snow Bandit"},
        {75,  "Snowman"},
    },
}

-- cho phép dùng đúng kiểu config của bản mẫu (getgenv().Setting)
if type(getgenv().Setting) == "table" then
    for k, v in pairs(getgenv().Setting) do
        if Config[k] ~= nil then Config[k] = v end
    end
end
if type(getgenv().Fruits) == "table" then
    Config.Fruits = getgenv().Fruits
end

--========================= HELPERS =========================
local running = true

local function log(...)
    print("[Kaitun]", ...)
end

local function notify(title, text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title,
            Text = text,
            Duration = 4,
        })
    end)
end

local function getChar()
    local c = LP.Character
    if not c then return nil end
    local hum = c:FindFirstChildOfClass("Humanoid")
    local root = c:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then
        return c, hum, root
    end
    return nil
end

local function tpTo(cf)
    local _, _, root = getChar()
    if not root then return false end
    if typeof(cf) == "Vector3" then
        cf = CFrame.new(cf + Vector3.new(0, 3, 0))
    end
    pcall(function() root.CFrame = cf end)
    return true
end

local function invoke(...)
    if not CommF then return nil end
    local args = {...}
    local ok, res = pcall(function()
        return CommF:InvokeServer(unpackFn(args))
    end)
    if ok then return res end
    return nil
end

local function dataValue(...)
    local d = LP:FindFirstChild("Data")
    if not d then return nil end
    for _, name in ipairs({...}) do
        local v = d:FindFirstChild(name)
        if v and v:IsA("ValueBase") then return v.Value end
    end
    return nil
end

local function getLevel()  return tonumber(dataValue("Level")) or 1 end
local function getPoints() return tonumber(dataValue("Points", "StatPoints", "Point")) or 0 end
local function getBeli()   return tonumber(dataValue("Beli", "Money", "Cash")) or 0 end

--========================= QUEST =========================
local lastQuest = { name = nil, level = nil, amount = nil }
local questCacheAt = -math.huge

local function trim(s)
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function readQuestUI()
    local pg = LP:FindFirstChild("PlayerGui")
    if not pg then return nil end
    local root = pg:FindFirstChild("Main") or pg
    local ok, result = pcall(function()
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("TextLabel") then
                local txt = d.Text
                if txt and #txt > 3 and #txt < 120 then
                    local num, name = txt:match("Defeat%s*(%d+)%s*([%a][%w%s%-'’]*)")
                    if not name then
                        num, name = txt:match("Đánh bại%s*(%d+)%s*([%a][%w%s%-'’]*)")
                    end
                    if not name then
                        num, name = txt:match("%[(%d+)%]%s*([%a][%w%s%-'’]*)")
                    end
                    if name then
                        name = trim(name)
                        if #name >= 3 then
                            return { name = name, amount = tonumber(num) }
                        end
                    end
                end
            end
        end
        return nil
    end)
    if ok then return result end
    return nil
end

local function refreshQuest()
    if os.clock() - questCacheAt < 1.5 then return end
    questCacheAt = os.clock()
    local q = readQuestUI()
    if q and q.name then
        if lastQuest.name ~= q.name then
            log("Quest hiện tại:", q.name)
        end
        lastQuest.name   = q.name
        lastQuest.amount = q.amount
        lastQuest.level  = getLevel()
    end
end

local function questFromTable()
    local lvl = getLevel()
    local best = nil
    for _, row in ipairs(Config.QuestTable) do
        if lvl >= row[1] then best = row end
    end
    if best then return best[2], best[1] end
    return nil
end

local function questLevelByName(name)
    for _, row in ipairs(Config.QuestTable) do
        if row[2] == name then return row[1] end
    end
    return nil
end

local lastQuestTry = -math.huge
local function ensureQuest()
    if not Config.AutoQuest then return end
    if os.clock() - lastQuestTry < 2 then return end
    lastQuestTry = os.clock()

    local name = lastQuest.name
    local level = nil
    if name then
        level = questLevelByName(name) or lastQuest.level or getLevel()
    else
        local n, l = questFromTable()
        if n then name, level = n, l end
    end
    if not name then return end

    local ok, res = pcall(function()
        return CommF:InvokeServer("StartQuest", name, level)
    end)
    if not ok then
        pcall(function() CommF:InvokeServer("StartQuest", name) end)
    end
    return res
end

--========================= ENEMY =========================
local function getEnemyFolder()
    local f = Workspace:FindFirstChild("Enemies")
    if f then return f end
    return nil
end

local function findEnemies(name)
    local folder = getEnemyFolder()
    local list = {}
    if not folder then return list end
    for _, m in ipairs(folder:GetChildren()) do
        local hum = m:FindFirstChildOfClass("Humanoid")
        local root = m:FindFirstChild("HumanoidRootPart")
        if hum and root and hum.Health > 0 then
            local match = false
            if not name then
                match = true
            elseif m.Name == name then
                match = true
            elseif string.find(m.Name, name, 1, true) then
                match = true
            elseif string.find(name, m.Name, 1, true) then
                match = true
            end
            if match then
                table.insert(list, m)
            end
        end
    end
    return list
end

--========================= COMBAT =========================
local function getFruitTool()
    local bp = LP:FindFirstChild("Backpack")
    if not bp then return nil end
    local all = {}
    for _, g in ipairs({"Primary", "Normal"}) do
        for _, f in ipairs(Config.Fruits[g] or {}) do
            table.insert(all, f)
        end
    end
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") then
            for _, f in ipairs(all) do
                if t.Name == f then return t end
            end
        end
    end
    -- không có trái trong config thì lấy trái đầu tiên tìm được (tên có dấu -)
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and string.find(t.Name, "-", 1, true) then
            return t
        end
    end
    return nil
end

local function getWeaponTool()
    local want = Config.Weapon or "Melee"
    local char = LP.Character
    local bp = LP:FindFirstChild("Backpack")
    for _, holder in ipairs({char, bp}) do
        if holder then
            for _, t in ipairs(holder:GetChildren()) do
                if t:IsA("Tool") and t.ToolTip == want then return t end
            end
        end
    end
    if want == "Blox Fruit" then return getFruitTool() end
    return nil
end

local function equipWeapon()
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return nil end
    local tool = getWeaponTool()
    if not tool then return char:FindFirstChildOfClass("Tool") end
    if tool.Parent ~= char then
        pcall(function() hum:EquipTool(tool) end)
    end
    return tool
end

-- remote đánh của game (bản mới dùng Modules.Net)
local Net, RegAttack, RegHit
task.spawn(function()
    pcall(function()
        Net = ReplicatedStorage:WaitForChild("Modules", 10):WaitForChild("Net", 10)
        RegAttack = Net:WaitForChild("RE/RegisterAttack", 5)
        RegHit = Net:WaitForChild("RE/RegisterHit", 5)
    end)
    if RegAttack and RegHit then
        log("FastAttack: đã tìm thấy remote đánh")
    else
        log("FastAttack: không thấy remote, dùng click thường")
    end
end)

local attackTargets = {}

local function fastHit(targets)
    if not (Config.FastAttack and RegAttack and RegHit) then return false end
    local list, first = {}, nil
    for _, m in ipairs(targets) do
        local h = m:FindFirstChildOfClass("Humanoid")
        local part = m:FindFirstChild("Head") or m:FindFirstChild("HumanoidRootPart")
        if h and h.Health > 0 and part then
            first = first or part
            table.insert(list, {m, part})
        end
    end
    if not first then return false end
    return (pcall(function()
        RegAttack:FireServer(0)
        RegHit:FireServer(first, list)
    end))
end

local function clickOnce(tool)
    if tool then pcall(function() tool:Activate() end) end
    local cam = Workspace.CurrentCamera
    local mid = cam and cam.ViewportSize / 2 or Vector2.new(400, 300)
    -- cách 1: giả lập bấm chuột/chạm màn hình (ổn nhất trên điện thoại)
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(mid.X, mid.Y, 0, true, game, 0)
        VirtualInputManager:SendMouseButtonEvent(mid.X, mid.Y, 0, false, game, 0)
    end)
    -- cách 2: VirtualUser (dự phòng)
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton1(mid)
    end)
end

local lastSkill = 0
local function useSkills()
    if not Config.UseSkills or os.clock() - lastSkill < 1 then return end
    lastSkill = os.clock()
    for _, key in ipairs(Config.FruitSkills) do
        pcall(function()
            local kc = Enum.KeyCode[key]
            VirtualInputManager:SendKeyEvent(true, kc, false, game)
            task.wait(0.02)
            VirtualInputManager:SendKeyEvent(false, kc, false, game)
        end)
    end
end

-- luồng đánh riêng, chạy liên tục khi đang có quái
local function attackLoop()
    while running do
        if Config.AutoFarm and Config.AutoAttack and #attackTargets > 0 and getChar() then
            local tool = equipWeapon()
            fastHit(attackTargets)
            clickOnce(tool)
            task.spawn(useSkills)
            task.wait(math.max(Config.AttackSpeed or 0.08, 0.03))
        else
            task.wait(0.15)
        end
    end
end

local function hasBuso()
    local char = LP.Character
    return char ~= nil and char:FindFirstChild("HasBuso") ~= nil
end

local lastBusoKey = 0
local function autoBuso()
    if not Config.AutoBuso or not getChar() or hasBuso() then return end
    invoke("Buso")
    task.wait(1.5)
    -- remote không ăn thì bấm phím J (phím bật Haki vũ trang)
    if getChar() and not hasBuso() and os.clock() - lastBusoKey > 10 then
        lastBusoKey = os.clock()
        pcall(function()
            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.J, false, game)
            task.wait(0.05)
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.J, false, game)
        end)
    end
end

local function busoLoop()
    task.wait(2)
    while running do
        if Config.AutoBuso and Config.AutoFarm then pcall(autoBuso) end
        task.wait(2)
    end
end

-- đi xuyên vật cản khi đang farm
local noclipConn
local function setNoClip(on)
    if on and not noclipConn then
        noclipConn = RunService.Stepped:Connect(function()
            local char = LP.Character
            if not char then return end
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
            end
        end)
    elseif not on and noclipConn then
        noclipConn:Disconnect()
        noclipConn = nil
    end
end

--========================= MOVE / BRING =========================
local function setFloat(on)
    local _, _, root = getChar()
    if not root then return end
    local bv = root:FindFirstChild("KaitunFloat")
    if on and not bv then
        bv = Instance.new("BodyVelocity")
        bv.Name = "KaitunFloat"
        bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
        bv.Velocity = Vector3.zero
        bv.Parent = root
    elseif not on and bv then
        bv:Destroy()
    end
end

-- gần thì dịch chuyển, xa thì bay (tween) cho đỡ bị kick
local function moveTo(cf)
    local _, _, root = getChar()
    if not root then return false end
    local dist = (root.Position - cf.Position).Magnitude
    if dist < 150 then
        pcall(function() root.CFrame = cf end)
        return true
    end
    setFloat(true)
    local t = dist / math.max(Config.TweenSpeed or 300, 50)
    local tw = TweenService:Create(root, TweenInfo.new(t, Enum.EasingStyle.Linear), {CFrame = cf})
    tw:Play()
    local t0 = os.clock()
    while os.clock() - t0 < t + 1 do
        if tw.PlaybackState == Enum.PlaybackState.Completed then return true end
        if not running or not Config.AutoFarm or not getChar() then break end
        task.wait(0.1)
    end
    tw:Cancel()
    return false
end

-- phóng to hitbox quái NPC (chỉ quái trong Workspace.Enemies, không đụng người chơi)
local function expandHitbox(m)
    local size = Config.HitboxSize or 0
    if size <= 0 then return end
    local r = m:FindFirstChild("HumanoidRootPart")
    if r and r.Size.X < size then
        pcall(function()
            r.Size = Vector3.new(size, size, size)
            r.Transparency = 0.85
            r.CanCollide = false
        end)
    end
end

local function bringMobs(name, point)
    pcall(function() sethiddenproperty(LP, "SimulationRadius", math.huge) end)
    for _, m in ipairs(findEnemies(name)) do
        local h = m:FindFirstChildOfClass("Humanoid")
        local r = m:FindFirstChild("HumanoidRootPart")
        if h and r and (r.Position - point.Position).Magnitude <= (Config.BringRadius or 350) then
            pcall(function()
                r.CanCollide = false
                r.CFrame = point
                r.AssemblyLinearVelocity = Vector3.zero
                h.WalkSpeed = 0
                h.JumpPower = 0
            end)
        end
    end
end

local function nearTargets(name, center)
    local out = {}
    for _, m in ipairs(findEnemies(name)) do
        local r = m:FindFirstChild("HumanoidRootPart")
        if r and (r.Position - center).Magnitude <= (Config.HitRadius or 60) then
            expandHitbox(m)
            table.insert(out, m)
        end
    end
    return out
end

--========================= LOOPS =========================
local function standAt(center)
    return CFrame.new(center + Vector3.new(0, Config.FarmHeight or 10, Config.AttackRange or 4), center)
end

local function stopFarmState()
    attackTargets = {}
    setFloat(false)
    setNoClip(false)
end

local function farmLoop()
    while running do
        if not Config.AutoFarm then
            stopFarmState()
            task.wait(0.5)
        else
            local ok = pcall(function()
                refreshQuest()
                local name = lastQuest.name
                local enemies = findEnemies(name)

                if #enemies == 0 then
                    stopFarmState()
                    ensureQuest()
                    task.wait(1)
                    return
                end

                local _, hum, root = getChar()
                if not root then attackTargets = {} task.wait(0.5) return end
                if Config.AutoReset and root.Position.Y < -300 then
                    pcall(function() hum.Health = 0 end)
                    task.wait(3)
                    return
                end

                -- đánh con gần nhất trước
                table.sort(enemies, function(x, y)
                    return (x.HumanoidRootPart.Position - root.Position).Magnitude
                         < (y.HumanoidRootPart.Position - root.Position).Magnitude
                end)
                local target = enemies[1]
                local th = target:FindFirstChildOfClass("Humanoid")
                local troot = target:FindFirstChild("HumanoidRootPart")
                if not (th and troot) then task.wait(0.2) return end

                local center = troot.Position
                local standCF = standAt(center)
                setNoClip(Config.NoClip)
                if not moveTo(standCF) then return end
                setFloat(true)

                local t0 = os.clock()
                while running and Config.AutoFarm and th.Parent and th.Health > 0 and (os.clock() - t0) < 25 do
                    local _, _, r = getChar()
                    if not r then break end
                    if Config.BringMob then
                        bringMobs(name, CFrame.new(center))
                    else
                        center = troot.Position
                        standCF = standAt(center)
                    end
                    pcall(function() r.CFrame = standCF end)
                    attackTargets = nearTargets(name, center)
                    task.wait(0.1)
                end
                attackTargets = {}
            end)
            if not ok then attackTargets = {} task.wait(0.3) end
            task.wait(0.05)
        end
    end
end

local statCounters = {}
local STAT_ORDER = {"Melee", "Defense", "Sword", "Gun", "Demon Fruit"}

local function pickStat()
    local best, bestScore = nil, -math.huge
    for _, n in ipairs(STAT_ORDER) do
        local w = Config.Stats[n] or 0
        if w > 0 then
            local spent = statCounters[n] or 0
            local score = w / (spent + 1)
            if score > bestScore then
                bestScore = score
                best = n
            end
        end
    end
    return best
end

local function statLoop()
    task.wait(1)
    while running do
        if Config.AutoStats then
        pcall(function()
            local pts = getPoints()
            if pts and pts > 0 then
                local name = pickStat()
                if name then
                    for _ = 1, math.min(pts, 20) do
                        local res = invoke("AddPoint", name, 1)
                        if res == nil then break end
                        statCounters[name] = (statCounters[name] or 0) + 1
                    end
                end
            end
        end)
        end
        task.wait(1)
    end
end

local hakiDone = {}
local function hakiLoop()
    task.wait(3)
    while running do
        if Config.AutoHaki then
        pcall(function()
            local list = {
                {"Buso"},
                {"Geppo"},
                {"Soru"},
                {"Ken"},
            }
            for _, row in ipairs(list) do
                local key = row[1]
                if not hakiDone[key] then
                    local res = invoke("BuyHaki", key)
                    if res ~= nil then
                        hakiDone[key] = true
                        log("Haki:", key, tostring(res))
                    end
                end
            end
        end)
        end
        task.wait(8)
    end
end

local styleDone = {}
local function styleLoop()
    task.wait(5)
    while running do
        if Config.AutoFightingStyle then
        pcall(function()
            local list = {
                {"BlackbeardReward", "Sword", "1"},
                {"BlackbeardReward", "Sword", "2"},
                {"BlackbeardReward", "Gun", "1"},
                {"BlackbeardReward", "Gun", "2"},
                {"BlackbeardReward", "FightingStyle", "1"},
                {"BlackbeardReward", "FightingStyle", "2"},
            }
            for _, row in ipairs(list) do
                local key = table.concat(row, ":")
                if not styleDone[key] then
                    local ok, res = pcall(function()
                        return CommF:InvokeServer(row[1], row[2], row[3])
                    end)
                    if ok and res ~= nil then
                        styleDone[key] = true
                        log("Style:", key, tostring(res))
                    end
                end
            end
        end)
        end
        task.wait(10)
    end
end

local fruitCooldown = {}
local function fruitSniperLoop()
    while running do
        if Config.AutoFruitSniper then
            pcall(function()
                for _, group in ipairs({"Primary", "Normal"}) do
                    for _, fruit in ipairs(Config.Fruits[group] or {}) do
                        if not running or not Config.AutoFruitSniper then return end
                        if os.clock() >= (fruitCooldown[fruit] or 0) then
                            local ok, res = pcall(function()
                                return CommF:InvokeServer("Cousin", "Buy", fruit)
                            end)
                            if ok and res ~= nil and res ~= false then
                                log("Fruit:", fruit, tostring(res))
                                local low = string.lower(tostring(res))
                                if string.find(low, "buy", 1, true) or string.find(low, "success", 1, true) then
                                    fruitCooldown[fruit] = os.clock() + 180
                                else
                                    fruitCooldown[fruit] = os.clock() + 15
                                end
                            end
                            task.wait(0.6)
                        end
                    end
                end
            end)
            task.wait(Config.FruitSniperDelay or 8)
        else
            task.wait(1)
        end
    end
end

local function chestLoop()
    while running do
        if not Config.AutoChest then
            task.wait(1)
        else
        pcall(function()
            for _, obj in ipairs(Workspace:GetChildren()) do
                if string.find(obj.Name, "Chest", 1, true) then
                    local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                    local root = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart")
                    if prompt and root then
                        tpTo(CFrame.new(root.Position + Vector3.new(0, 4, 0)))
                        task.wait(0.3)
                        pcall(function() fireproximityprompt(prompt) end)
                        task.wait(0.4)
                    end
                end
            end
        end)
        task.wait(4)
        end
    end
end

--========================= TEAM / SPAWN =========================
local function setupTeam()
    if Config.Team and #Config.Team > 0 then
        pcall(function() CommF:InvokeServer("SetTeam", Config.Team) end)
        log("Team ->", Config.Team)
    end
    pcall(function() CommF:InvokeServer("SetSpawnPoint") end)
end

--========================= ANTI AFK / REJOIN =========================
local function antiAfk()
    if not Config.AntiAFK then return end
    LP.Idled:Connect(function()
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new(0, 0))
        end)
    end)
end

local function rejoinWatch()
    if not Config.AutoRejoin then return end
    task.spawn(function()
        while running do
            task.wait(2)
            if not LP or LP.Parent == nil then
                pcall(function()
                    TeleportService:Teleport(game.PlaceId, LP)
                end)
                break
            end
        end
    end)
end

--========================= GUI =========================
local function makeGui()
    local parent
    if typeof(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and h then parent = h end
    end
    parent = parent or game:GetService("CoreGui")

    local old = parent:FindFirstChild("KaitunUI")
    if old then old:Destroy() end

    local sg = Instance.new("ScreenGui")
    sg.Name = "KaitunUI"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Parent = parent

    local frame = Instance.new("Frame")
    frame.Name = "Main"
    frame.Size = UDim2.new(0, 210, 0, 440)
    frame.Position = UDim2.new(0, 20, 0, 120)
    frame.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Draggable = true
    frame.Parent = sg

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 30)
    title.BackgroundColor3 = Color3.fromRGB(34, 34, 44)
    title.BorderSizePixel = 0
    title.Text = "KAITUN  •  v1.3"
    title.TextColor3 = Color3.fromRGB(120, 220, 160)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 14
    title.Parent = frame

    local list = Instance.new("Frame")
    list.Size = UDim2.new(1, -16, 1, -46)
    list.Position = UDim2.new(0, 8, 0, 38)
    list.BackgroundTransparency = 1
    list.Parent = frame

    local ui = Instance.new("UIListLayout")
    ui.Padding = UDim.new(0, 4)
    ui.Parent = list

    local toggles = {
        {"Farm (kaitun)", "AutoFarm"},
        {"Auto Quest",    "AutoQuest"},
        {"Auto Attack",   "AutoAttack"},
        {"Gom quái",      "BringMob"},
        {"Đánh nhanh",    "FastAttack"},
        {"Auto Stats",    "AutoStats"},
        {"Auto Haki",     "AutoHaki"},
        {"Fruit Sniper",  "AutoFruitSniper"},
        {"Auto Chest",    "AutoChest"},
        {"Anti AFK",      "AntiAFK"},
    }

    local buttons = {}
    local function refresh()
        for _, b in ipairs(buttons) do
            local on = Config[b[2]]
            b[1].Text = (on and "[ON]  " or "[OFF] ") .. b[2]
            b[1].TextColor3 = on and Color3.fromRGB(120, 230, 150) or Color3.fromRGB(160, 160, 170)
        end
    end

    for _, row in ipairs(toggles) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 28)
        b.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
        b.BorderSizePixel = 0
        b.Font = Enum.Font.Gotham
        b.TextSize = 12
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.Parent = list
        b.MouseButton1Click:Connect(function()
            Config[row[2]] = not Config[row[2]]
            refresh()
        end)
        table.insert(buttons, {b, row[2]})
    end

    refresh()

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -16, 0, 44)
    status.Position = UDim2.new(0, 8, 1, -48)
    status.TextWrapped = true
    status.TextYAlignment = Enum.TextYAlignment.Top
    status.BackgroundTransparency = 1
    status.Font = Enum.Font.Gotham
    status.TextSize = 11
    status.TextColor3 = Color3.fromRGB(150, 150, 160)
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Text = "LV 1 | 0 stat"
    status.Parent = frame

    task.spawn(function()
        while running and sg.Parent do
            local tool = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
            status.Text = string.format("LV %d | quest: %s\nquái: %d | cầm: %s\nremote: %s | buso: %s",
                getLevel(), tostring(lastQuest.name), #attackTargets,
                tool and tool.Name or "không",
                (RegAttack and RegHit) and "có" or "không",
                hasBuso() and "bật" or "tắt")
            task.wait(1)
        end
    end)

    return sg
end

--========================= START =========================
getgenv().KaitunDestroy = function()
    running = false
    pcall(stopFarmState)
    local parent = game:GetService("CoreGui")
    local ui = parent:FindFirstChild("KaitunUI")
    if ui then ui:Destroy() end
    if typeof(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and h then
            local u2 = h:FindFirstChild("KaitunUI")
            if u2 then u2:Destroy() end
        end
    end
end

local function start()
    if not CommF then
        notify("Kaitun", "Không tìm thấy Remotes.CommF_ — script chỉ farm được, không nhận quest.")
    end
    makeGui()
    setupTeam()
    antiAfk()
    rejoinWatch()

    task.spawn(farmLoop)
    task.spawn(attackLoop)
    task.spawn(busoLoop)
    task.spawn(statLoop)
    task.spawn(hakiLoop)
    task.spawn(styleLoop)
    task.spawn(fruitSniperLoop)
    task.spawn(chestLoop)

    notify("Kaitun v1.3", "Đã bật. Panel ở góc trái trên.")
    log("Đã bật. Char:", LP.Name, "LV:", getLevel())
end

start()
