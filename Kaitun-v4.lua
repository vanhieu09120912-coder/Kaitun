--=====================================================================
--  KAITUN BLOX FRUITS  •  ALL IN ONE   (v4.2)
--  Một file duy nhất. Không key, không load file ngoài.
--  Cấu hình hết ở bảng Config bên dưới (hoặc dán getgenv().Setting).
--
--  v4.0 so với v3: sửa lỗi treo quest, đánh 2 lần 1 nhịp, haki/style báo
--  "xong" khi thất bại, mob bị phóng to không trả lại, rò rỉ handler khi
--  chạy lại; thêm chống kẹt, chống đánh hụt, lưu/đọc config, GUI đầy đủ.
--=====================================================================

if type(getgenv().KaitunDestroy) == "function" then
    pcall(getgenv().KaitunDestroy)
end

--========================= SERVICES =========================
local Players             = game:GetService("Players")
local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local StarterGui          = game:GetService("StarterGui")
local VirtualUser         = game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")
local TeleportService     = game:GetService("TeleportService")
local TweenService        = game:GetService("TweenService")
local RunService          = game:GetService("RunService")
local Workspace           = game:GetService("Workspace")
local HttpService         = game:GetService("HttpService")

local LP = Players.LocalPlayer
local tBoot = os.clock()
while not LP and os.clock() - tBoot < 30 do
    task.wait(0.2)
    LP = Players.LocalPlayer
end
if not LP then
    warn("[Kaitun] Chưa có LocalPlayer. Vào hẳn trong game rồi chạy lại script.")
    return
end

local unpackFn = table.unpack or unpack

--========================= CONFIG =========================
local Config = {
    -- ---- Nhóm / spawn ----
    Team              = "Pirates",     -- "Pirates" | "Marines"
    FucusOnLevel      = true,

    -- ---- Bật tắt module ----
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
    AutoReset         = true,

    -- ---- Di chuyển / farm ----
    -- vị trí đứng so với quái (giống hub trong video: X 0, Y 20, Z 15)
    PosX              = 0,
    PosY              = 20,            -- đứng cao hơn quái
    PosZ              = 15,            -- lùi ra xa quái
    SpinPos           = true,          -- xoay vòng quanh quái cho khó bị đánh trúng
    SpinSpeed         = 2,
    -- tự hồi máu
    AutoRetreat       = true,          -- máu thấp thì bay lên trời hồi máu
    SafeHealth        = 35,            -- % máu thì bỏ chạy
    ResumeHealth      = 80,            -- % máu thì quay lại đánh
    SafeHeight        = 200,           -- bay cao bao nhiêu stud khi hồi máu
    -- game tiếng Việt dịch luôn tên quái trên bảng quest -> không khớp tên thật
    -- bật cái này thì không khớp tên vẫn đánh quái gần nhất
    FarmAnyMob        = true,
    FarmRadius        = 2000,          -- chỉ đánh quái trong bán kính này (stud)
    TweenSpeed        = 300,           -- tốc độ bay (stud/s)
    TeleportRange     = 120,           -- xa hơn mức này thì bay, gần hơn thì dịch chuyển
    NoClip            = true,          -- xuyên vật cản khi đang farm
    AntiStuck         = true,          -- tự gỡ khi kẹt / quái không tới được
    StuckTime         = 6,             -- giây không tiến được thì coi là kẹt

    -- ---- Gom quái / hitbox ----
    BringMob          = true,          -- gom quái cùng loại về một chỗ
    BringRadius       = 300,
    HitboxSize        = 0,             -- phóng to hitbox quái (0 = tắt; tự trả lại sau khi xong)
    HitRadius         = 60,            -- bán kính đánh trúng nhiều quái
    ResetY            = -300,          -- rơi thấp hơn mức này thì tự chết hồi sinh

    -- ---- Chiến đấu ----
    AttackSpeed       = 0.08,          -- giây giữa 2 nhịp đánh (đừng thấp hơn 0.05)
    AttackMode        = "auto",        -- "auto" | "remote" | "click"
    Weapon            = "Melee",       -- "Melee" | "Sword" | "Gun" | "Blox Fruit"
    UseSkills         = false,         -- xả thêm Z X C V
    SkillDelay        = 1.2,           -- giây giữa 2 lượt skill
    FruitSkills       = {"Z", "X", "C", "V"},
    AutoBuso          = true,

    -- ---- Quest ----
    QuestScanDelay    = 1.5,           -- giây giữa 2 lần đọc quest trên UI
    QuestRetry        = 3,             -- giây giữa 2 lần gửi StartQuest

    -- ---- Trái / rương ----
    FruitSniperDelay  = 8,
    ChestScanDelay    = 4,

    -- ---- Tỉ lệ cộng điểm (%) ----
    Stats = {
        ["Melee"]       = 40,
        ["Defense"]     = 30,
        ["Sword"]       = 15,
        ["Gun"]         = 5,
        ["Demon Fruit"] = 10,
    },

    -- ---- Trái ưu tiên khi bật fruit sniper ----
    Fruits = {
        Primary = {"Dough-Dough", "Dragon-Dragon", "Buddha-Buddha"},
        Normal  = {"Flame-Flame", "Light-Light", "Magma-Magma"},
    },

    -- ---- Bảng quest dự phòng (khi chưa đọc được UI) ----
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

    Debug = false,
}

-- trộn config kiểu bản mẫu: getgenv().Setting = { ["Team"]="Pirates", ... }
local function mergeTable(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" and type(dst[k]) == "table" then
            mergeTable(dst[k], v)
        elseif dst[k] ~= nil or type(v) == "table" then
            dst[k] = v
        end
    end
end

if type(getgenv().Setting) == "table" then mergeTable(Config, getgenv().Setting) end
if type(getgenv().Config) == "table" then mergeTable(Config, getgenv().Config) end
if type(getgenv().Fruits) == "table" then Config.Fruits = getgenv().Fruits end

--========================= STATE =========================
local STATE = {
    running = true,
    conns = {},
    mobs = {},        -- quái đã bị can thiệp, để trả lại
    hitAt = {},       -- thời điểm phóng to hitbox
    fruitCd = {},
    statDone = {},
    hakiTry = {},
    styleTry = {},
    chestCd = {},
    blocked = {},     -- quái bị bỏ qua tạm thời
}
getgenv().KaitunState = STATE
local running = true

local function alive()
    return running and getgenv().KaitunState == STATE
end

local function track(conn)
    if conn then table.insert(STATE.conns, conn) end
    return conn
end

--========================= LOG / NOTIFY =========================
local function log(...)
    if not Config.Debug then return end
    local parts = {}
    for i = 1, select("#", ...) do
        parts[#parts + 1] = tostring((select(i, ...)))
    end
    print("[Kaitun] " .. table.concat(parts, " "))
end

local function notify(title, text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title, Text = text, Duration = 4,
        })
    end)
end

local function trim(s)
    return (tostring(s):gsub("^%s+", ""):gsub("%s+$", ""))
end

--========================= CHARACTER =========================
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

local function getRoot()
    local _, _, root = getChar()
    return root
end

local function tpTo(cf)
    local root = getRoot()
    if not root then return false end
    if typeof(cf) == "Vector3" then cf = CFrame.new(cf + Vector3.new(0, 3, 0)) end
    return (pcall(function() root.CFrame = cf end))
end

--========================= REMOTES =========================
local Remotes  = ReplicatedStorage:FindFirstChild("Remotes")
if not Remotes then
    local ok, r = pcall(function() return ReplicatedStorage:WaitForChild("Remotes", 20) end)
    if ok then Remotes = r end
end
local CommF = Remotes and Remotes:FindFirstChild("CommF_")
if Remotes and not CommF then
    local ok, r = pcall(function() return Remotes:WaitForChild("CommF_", 15) end)
    if ok then CommF = r end
end

local function invoke(...)
    if not CommF then return false, nil end
    local args = {...}
    local ok, res = pcall(function() return CommF:InvokeServer(unpackFn(args)) end)
    if ok then return true, res end
    return false, nil
end

-- remote đánh nhanh (Blox Fruits mới: Modules.Net -> RE/RegisterAttack, RE/RegisterHit)
local RegAttack, RegHit
task.spawn(function()
    for _ = 1, 12 do
        if RegAttack and RegHit then return end
        pcall(function()
            local Modules = ReplicatedStorage:FindFirstChild("Modules")
            if not Modules then return end
            local Net = Modules:FindFirstChild("Net")
            if not Net then return end
            RegAttack = RegAttack or Net:FindFirstChild("RE/RegisterAttack")
            RegHit    = RegHit    or Net:FindFirstChild("RE/RegisterHit")
        end)
        task.wait(2)
    end
end)

--========================= DATA =========================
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
local currentQuest = { name = nil, amount = nil, level = nil, seenAt = 0 }
local lastScanAt = -math.huge
local lastQuestSend = -math.huge
local questSendName = nil
local questMiss = 0

-- bỏ số nhiều / khoảng trắng thừa để so tên quái cho khớp
local function normName(s)
    s = string.lower(trim(s))
    s = s:gsub("%s+", " ")
    s = s:gsub("^the ", "")
    -- chỉ cắt "s" số nhiều: "Bandits" -> "bandit", nhưng "Boss" giữ nguyên
    if #s > 4 and s:sub(-1) == "s" and s:sub(-2) ~= "ss" then
        s = s:sub(1, -2)
    end
    return s
end

-- giữ nguyên chữ hoa/thường, chỉ khác nhau ở ký tự đầu
local QUEST_PATTERNS = {
    "^[Dd]efeat%s+(%d+)%s+(.+)$",
    "^[Đđ]ánh bại%s+(%d+)%s+(.+)$",
    "^[Dd]anh bai%s+(%d+)%s+(.+)$",
    "^(%d+)%s*[x×]%s*(.+)$",
    "^(.+)%s*[x×]%s*(%d+)$",
}

local function cleanMobName(name)
    name = trim(name)
    name = name:gsub("%s*[%.!]+$", "")
    name = name:gsub("%s+to%s+complete.*$", "")
    name = name:gsub("%s+để%s+hoàn.*$", "")
    name = name:gsub("%s+[%(%[]?%d+%s*/%s*%d+[%)%]]?$", "")
    name = name:gsub("%s+", " ")
    return trim(name)
end

local function parseQuest(txt)
    if not txt then return nil end
    local t = trim(txt)
    for _, p in ipairs(QUEST_PATTERNS) do
        local a, b = t:match(p)
        if a then
            if tonumber(a) then
                local n = cleanMobName(b)
                if #n >= 3 then return n, tonumber(a) end
            elseif tonumber(b) then
                local n = cleanMobName(a)
                if #n >= 3 then return n, tonumber(b) end
            end
        end
    end
    return nil
end

local function readQuestUI()
    local pg = LP:FindFirstChild("PlayerGui")
    if not pg then return nil end
    local holders = {}
    local main = pg:FindFirstChild("Main")
    if main then
        local q = main:FindFirstChild("Quest")
        if q then table.insert(holders, q) end
        table.insert(holders, main)
    end
    table.insert(holders, pg)

    for _, holder in ipairs(holders) do
        local ok, name, amount = pcall(function()
            for _, d in ipairs(holder:GetDescendants()) do
                if d:IsA("TextLabel") and d.Visible then
                    local txt = d.Text
                    if txt and #txt > 3 and #txt < 140 then
                        local n, a = parseQuest(txt)
                        if n then return n, a end
                    end
                end
            end
            return nil, nil
        end)
        if ok and name then return name, amount end
    end
    return nil
end

local function scanQuest(force)
    local now = os.clock()
    if not force and now - lastScanAt < (Config.QuestScanDelay or 1.5) then return end
    lastScanAt = now
    local name, amount = readQuestUI()
    if name and name ~= "" then
        if normName(name) ~= normName(currentQuest.name or "") then
            log("Quest hiện tại:", name)
        end
        currentQuest.name   = name
        currentQuest.amount = amount
        currentQuest.level  = getLevel()
        currentQuest.seenAt = now
    end
end

local function questFromTable()
    local lvl = getLevel()
    local best = nil
    for _, row in ipairs(Config.QuestTable) do
        if lvl >= row[1] then best = row end
    end
    if best then return best[2], best[1] end
    return nil, nil
end

local function questLevelOf(name)
    for _, row in ipairs(Config.QuestTable) do
        if normName(row[2]) == normName(name) then return row[1] end
    end
    return nil
end

local function ensureQuest()
    if not Config.AutoQuest then return end
    if not CommF then return end
    local now = os.clock()
    local retry = Config.QuestRetry or 3
    if questMiss >= 5 then retry = retry * 3 end
    if now - lastQuestSend < retry then return end

    -- UI đang hiện đúng quest và vừa đọc được => đang có quest, khỏi nhận lại
    local name = currentQuest.name
    if name and (now - currentQuest.seenAt) < 6 then return end

    if not name then
        name = questFromTable()
        if not name then return end
    end

    local level = questLevelOf(name) or currentQuest.level or getLevel()
    lastQuestSend = now
    questSendName = name

    local ok, res = invoke("StartQuest", name, level)
    if not ok then invoke("StartQuest", name) end

    -- đọc lại xem quest có lên UI không, để biết mà giãn nhịp
    task.delay(1, function()
        if alive() then
            scanQuest(true)
            if (os.clock() - currentQuest.seenAt) > 5 then
                questMiss = questMiss + 1
            else
                questMiss = 0
            end
        end
    end)
    log("StartQuest:", name, tostring(res))
    return res
end

--========================= ENEMY =========================
local function getEnemyFolder()
    return Workspace:FindFirstChild("Enemies")
end

local function modelHealth(m)
    local h = m:FindFirstChildOfClass("Humanoid")
    if not h or h.Health <= 0 then return nil end
    return h
end

-- khớp tên: chính xác trước, rồi mới tới chứa tên
local function findEnemies(name)
    local folder = getEnemyFolder()
    if not folder then return {} end
    local exact, loose = {}, {}
    local target = name and normName(name) or nil

    for _, m in ipairs(folder:GetChildren()) do
        local hum = modelHealth(m)
        local root = m:FindFirstChild("HumanoidRootPart")
        if hum and root then
            if not target then
                table.insert(exact, m)
            else
                local mn = normName(m.Name)
                if mn == target then
                    table.insert(exact, m)
                elseif string.find(mn, target, 1, true) or string.find(target, mn, 1, true) then
                    table.insert(loose, m)
                end
            end
        end
    end
    if #exact > 0 then return exact end
    return loose
end

local function nearestEnemy(name, fromPos)
    local list = findEnemies(name)
    local best, bestD = nil, math.huge
    for _, m in ipairs(list) do
        local r = m:FindFirstChild("HumanoidRootPart")
        if r and (not STATE.blocked[m] or STATE.blocked[m] < os.clock()) then
            local d = (r.Position - fromPos).Magnitude
            if d < bestD then best, bestD = m, d end
        end
    end
    return best, bestD
end

--========================= MODIFY / RESTORE =========================
local function saveMob(m)
    if STATE.mobs[m] then return STATE.mobs[m] end
    local r = m:FindFirstChild("HumanoidRootPart")
    local h = m:FindFirstChildOfClass("Humanoid")
    if not r then return nil end
    STATE.mobs[m] = {
        part = r,
        size = r.Size,
        transp = r.Transparency,
        collide = r.CanCollide,
        hum = h,
        walk = h and h.WalkSpeed or nil,
        jump = h and h.JumpPower or nil,
    }
    return STATE.mobs[m]
end

local function restoreMob(m)
    local s = STATE.mobs[m]
    if not s then return end
    pcall(function()
        if s.part and s.part.Parent then
            s.part.Size = s.size
            s.part.Transparency = s.transp
            s.part.CanCollide = s.collide
        end
        if s.hum and s.hum.Parent then
            if s.walk then s.hum.WalkSpeed = s.walk end
            if s.jump then s.hum.JumpPower = s.jump end
        end
    end)
    STATE.mobs[m] = nil
end

local function restoreAllMobs()
    for m in pairs(STATE.mobs) do restoreMob(m) end
    STATE.mobs = {}
    STATE.hitAt = {}
end

local function expandHitbox(m)
    local size = Config.HitboxSize or 0
    if size <= 0 then return end
    local r = m:FindFirstChild("HumanoidRootPart")
    if not r then return end
    if r.Size.X < size then
        saveMob(m)
        pcall(function()
            r.Size = Vector3.new(size, size, size)
            r.Transparency = 0.85
            r.CanCollide = false
        end)
    end
end

--========================= COMBAT =========================
local function toolMatches(t, want)
    if not t or not t:IsA("Tool") then return false end
    if t.ToolTip == want then return true end
    local n = string.lower(t.Name)
    if want == "Melee" and (n == "melee" or n == "combat") then return true end
    if want == "Sword" and string.find(n, "sword", 1, true) then return true end
    if want == "Gun" and (string.find(n, "gun", 1, true) or string.find(n, "rifle", 1, true)) then return true end
    if want == "Blox Fruit" and string.find(n, "-", 1, true) then return true end
    return false
end

local function getFruitTool()
    local bp = LP:FindFirstChild("Backpack")
    local char = LP.Character
    local all = {}
    for _, group in ipairs({"Primary", "Normal"}) do
        for _, f in ipairs(Config.Fruits[group] or {}) do
            table.insert(all, string.lower(f))
        end
    end
    for _, holder in ipairs({char, bp}) do
        if holder then
            for _, t in ipairs(holder:GetChildren()) do
                if t:IsA("Tool") and string.find(t.Name, "-", 1, true) then
                    for _, f in ipairs(all) do
                        if string.lower(t.Name) == f then return t end
                    end
                end
            end
        end
    end
    for _, holder in ipairs({char, bp}) do
        if holder then
            for _, t in ipairs(holder:GetChildren()) do
                if t:IsA("Tool") and string.find(t.Name, "-", 1, true) then return t end
            end
        end
    end
    return nil
end

local function getWeaponTool()
    local want = Config.Weapon or "Melee"
    if want == "Blox Fruit" then return getFruitTool() end
    local char = LP.Character
    local bp = LP:FindFirstChild("Backpack")
    for _, holder in ipairs({char, bp}) do
        if holder then
            for _, t in ipairs(holder:GetChildren()) do
                if toolMatches(t, want) then return t end
            end
        end
    end
    return nil
end

local lastEquip = -math.huge
local function equipWeapon()
    local char, hum = getChar()
    if not hum then return nil end
    local tool = getWeaponTool()
    if not tool then return char:FindFirstChildOfClass("Tool") end
    if tool.Parent ~= char then
        if os.clock() - lastEquip < 0.4 then return char:FindFirstChildOfClass("Tool") end
        lastEquip = os.clock()
        pcall(function() hum:EquipTool(tool) end)
    end
    return tool
end

local function remoteHit(targets)
    if not (RegAttack and RegHit) then return false end
    local list, first = {}, nil
    for _, m in ipairs(targets) do
        local h = m:FindFirstChildOfClass("Humanoid")
        local part = m:FindFirstChild("Head") or m:FindFirstChild("HumanoidRootPart")
        if h and h.Health > 0 and part then
            first = first or part
            table.insert(list, {m, part})
        end
    end
    if not first or #list == 0 then return false end
    return (pcall(function()
        RegAttack:FireServer(0)
        RegHit:FireServer(first, list)
    end))
end

local function clickAttack(tool)
    if tool then pcall(function() tool:Activate() end) end
    local cam = Workspace.CurrentCamera
    local mid = (cam and cam.ViewportSize / 2) or Vector2.new(400, 300)
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(mid.X, mid.Y, 0, true, game, 0)
        VirtualInputManager:SendMouseButtonEvent(mid.X, mid.Y, 0, false, game, 0)
    end)
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton1(mid)
    end)
end

local lastSkill = -math.huge
local function useSkills()
    if not Config.UseSkills then return end
    if os.clock() - lastSkill < (Config.SkillDelay or 1.2) then return end
    lastSkill = os.clock()
    for _, key in ipairs(Config.FruitSkills) do
        pcall(function()
            local kc = Enum.KeyCode[key]
            if kc then
                VirtualInputManager:SendKeyEvent(true, kc, false, game)
                task.wait(0.02)
                VirtualInputManager:SendKeyEvent(false, kc, false, game)
            end
        end)
        task.wait(0.03)
    end
end

local function hasBuso()
    local char = LP.Character
    return char ~= nil and char:FindFirstChild("HasBuso") ~= nil
end

--========================= MOVE =========================
local function setFloat(on)
    local root = getRoot()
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
        track(noclipConn)
    elseif not on and noclipConn then
        pcall(function() noclipConn:Disconnect() end)
        noclipConn = nil
    end
end

-- gần thì dịch chuyển, xa thì bay; trả về true/false
local function moveTo(cf)
    local root = getRoot()
    if not root then return false end
    local dist = (root.Position - cf.Position).Magnitude
    if dist <= (Config.TeleportRange or 120) then
        return (pcall(function() root.CFrame = cf end))
    end
    setFloat(true)
    local speed = math.max(Config.TweenSpeed or 300, 50)
    local t = dist / speed
    local tw = TweenService:Create(root, TweenInfo.new(t, Enum.EasingStyle.Linear), {CFrame = cf})
    tw:Play()
    local t0 = os.clock()
    while os.clock() - t0 < t + 1.5 do
        if not alive() or not Config.AutoFarm then
            pcall(function() tw:Cancel() end)
            return false
        end
        if tw.PlaybackState == Enum.PlaybackState.Completed then return true end
        task.wait(0.1)
    end
    pcall(function() tw:Cancel() end)
    return false
end

--========================= LOOPS =========================
local attackTargets = {}
local farmInfo = "chưa có"

-- vị trí đứng: cao PosY, cách PosZ, có thể xoay vòng quanh quái
local function standAt(center)
    local x, y, z = Config.PosX or 0, Config.PosY or 20, Config.PosZ or 15
    if Config.SpinPos and z > 0 then
        local a = os.clock() * (Config.SpinSpeed or 2)
        x, z = x + math.cos(a) * z, math.sin(a) * z
    end
    if x == 0 and z == 0 then z = 0.1 end
    return CFrame.new(center + Vector3.new(x, y, z), center)
end

--========================= HỒI MÁU =========================
local retreating = false

local function hpPercent()
    local _, hum = getChar()
    if not hum or hum.MaxHealth <= 0 then return 100 end
    return hum.Health / hum.MaxHealth * 100
end

local function lowHealth()
    return Config.AutoRetreat and hpPercent() < (Config.SafeHealth or 35)
end

-- bay thẳng lên cao, đứng yên tới khi hồi đủ máu
local function retreat()
    attackTargets = {}
    local root = getRoot()
    if not root then return end
    retreating = true
    local safeCF = CFrame.new(root.Position + Vector3.new(0, Config.SafeHeight or 200, 0))
    setFloat(true)
    local t0 = os.clock()
    while alive() and getChar() and hpPercent() < (Config.ResumeHealth or 80) and os.clock() - t0 < 90 do
        local r = getRoot()
        if r then pcall(function() r.CFrame = safeCF end) end
        task.wait(0.2)
    end
    retreating = false
end

local function stopFarmState()
    attackTargets = {}
    setFloat(false)
    setNoClip(false)
end

local function bringMobs(name, centerPos)
    if Config.BringMob then
        pcall(function() sethiddenproperty(LP, "SimulationRadius", math.huge) end)
    end
    local radius = Config.BringRadius or 300
    for _, m in ipairs(findEnemies(name)) do
        local h = m:FindFirstChildOfClass("Humanoid")
        local r = m:FindFirstChild("HumanoidRootPart")
        if h and r and h.Health > 0 and (r.Position - centerPos).Magnitude <= radius then
            saveMob(m)
            pcall(function()
                r.CanCollide = false
                r.CFrame = CFrame.new(centerPos)
                r.AssemblyLinearVelocity = Vector3.zero
                h.WalkSpeed = 0
                h.JumpPower = 0
            end)
        end
    end
end

local function nearTargets(name, centerPos)
    local out = {}
    local radius = Config.HitRadius or 60
    for _, m in ipairs(findEnemies(name)) do
        local r = m:FindFirstChild("HumanoidRootPart")
        local h = m:FindFirstChildOfClass("Humanoid")
        if r and h and h.Health > 0 and (r.Position - centerPos).Magnitude <= radius then
            expandHitbox(m)
            table.insert(out, m)
        end
    end
    return out
end

-- vòng đánh riêng: một nhịp chỉ đánh MỘT đường (remote hoặc click), không bắn 2 lần
local function attackLoop()
    while alive() do
        if Config.AutoFarm and Config.AutoAttack and #attackTargets > 0 and getChar() then
            local tool = equipWeapon()
            local okDone = false
            local mode = Config.AttackMode or "auto"
            if mode ~= "click" then okDone = remoteHit(attackTargets) end
            if (not okDone) and mode ~= "remote" then clickAttack(tool) end
            if Config.UseSkills then task.spawn(useSkills) end
            task.wait(math.max(Config.AttackSpeed or 0.08, 0.05))
        else
            task.wait(0.15)
        end
    end
end

local function autoBuso()
    if not Config.AutoBuso or not getChar() or hasBuso() then return end
    invoke("Buso")
    task.wait(1.2)
    if getChar() and not hasBuso() then
        pcall(function()
            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.J, false, game)
            task.wait(0.05)
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.J, false, game)
        end)
    end
end

local function busoLoop()
    task.wait(2)
    while alive() do
        if Config.AutoBuso and Config.AutoFarm then pcall(autoBuso) end
        task.wait(3)
    end
end

local function farmLoop()
    while alive() do
        if not Config.AutoFarm then
            stopFarmState()
            task.wait(0.5)
        else
            local ok = pcall(function()
                scanQuest(false)
                local name = currentQuest.name
                local root = getRoot()
                if not root then
                    attackTargets = {}
                    task.wait(0.5)
                    return
                end

                -- rơi khỏi map
                if Config.AutoReset and root.Position.Y < (Config.ResetY or -300) then
                    local _, hum = getChar()
                    if hum then pcall(function() hum.Health = 0 end) end
                    task.wait(3)
                    return
                end

                local target = nearestEnemy(name, root.Position)
                -- không khớp tên quest (game dịch tên quái) -> đánh quái gần nhất
                if not target and name and Config.FarmAnyMob then
                    local m, d = nearestEnemy(nil, root.Position)
                    if m and d <= (Config.FarmRadius or 2000) then
                        target = m
                        name = m.Name
                    end
                end
                if not target then
                    farmInfo = "không thấy quái gần"
                    stopFarmState()
                    ensureQuest()
                    task.wait(1)
                    return
                end
                farmInfo = target.Name

                local th = target:FindFirstChildOfClass("Humanoid")
                local troot = target:FindFirstChild("HumanoidRootPart")
                if not (th and troot) then
                    task.wait(0.2)
                    return
                end
                if lowHealth() then retreat() return end

                local center = troot.Position
                local standCF = standAt(center)
                setNoClip(Config.NoClip)
                if not moveTo(standCF) then return end
                setFloat(true)

                local t0 = os.clock()
                local lastPos = root.Position
                local lastMove = os.clock()

                while alive() and Config.AutoFarm and th.Parent and th.Health > 0
                      and (os.clock() - t0) < 30 do
                    local _, _, r = getChar()
                    if not r then break end

                    if Config.BringMob then
                        bringMobs(name, center)
                    else
                        center = troot.Position
                        standCF = standAt(center)
                    end
                    if lowHealth() then retreat() break end
                    standCF = standAt(center)
                    pcall(function() r.CFrame = standCF end)
                    attackTargets = nearTargets(name, center)

                    -- chống kẹt: đứng yên quá lâu mà quái vẫn còn máu
                    if Config.AntiStuck and #attackTargets == 0
                       and os.clock() - lastMove > (Config.StuckTime or 6) then
                        log("Kẹt / không tới được quái, bỏ qua tạm")
                        STATE.blocked[target] = os.clock() + 20
                        lastMove = os.clock()
                        break
                    end
                    if (r.Position - lastPos).Magnitude > 3 then
                        lastPos = r.Position
                        lastMove = os.clock()
                    end

                    task.wait(0.1)
                end
                attackTargets = {}
                restoreMob(target)
            end)
            if not ok then
                attackTargets = {}
                task.wait(0.3)
            end
            task.wait(0.05)
        end
    end
end

--========================= STATS =========================
local statSpent = { Melee = 0, Defense = 0, Sword = 0, Gun = 0, ["Demon Fruit"] = 0 }
local STAT_ORDER = {"Melee", "Defense", "Sword", "Gun", "Demon Fruit"}
local statFail = 0

local function pickStat()
    local best, bestScore = nil, -math.huge
    for _, n in ipairs(STAT_ORDER) do
        local w = Config.Stats[n] or 0
        if w > 0 then
            local score = w / ((statSpent[n] or 0) + 1)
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
    while alive() do
        if Config.AutoStats and statFail < 8 then
            pcall(function()
                local pts = getPoints()
                if pts and pts > 0 then
                    local name = pickStat()
                    if name then
                        local before = pts
                        local ok, res = invoke("AddPoint", name, 1)
                        task.wait(0.15)
                        local after = getPoints()
                        if ok and after and after < before then
                            statSpent[name] = (statSpent[name] or 0) + (before - after)
                            statFail = 0
                        elseif ok and res ~= nil then
                            statFail = statFail + 1
                        end
                    end
                end
            end)
        end
        task.wait(1)
    end
end

--========================= HAKI / STYLE =========================
local HAKI_LIST = {"Buso", "Geppo", "Soru", "Ken"}

local function hakiLoop()
    task.wait(3)
    while alive() do
        if Config.AutoHaki then
            for _, key in ipairs(HAKI_LIST) do
                if not STATE.hakiTry[key] then
                    local ok, res = invoke("BuyHaki", key)
                    -- res == false / nil đều là chưa mua được -> thử lại sau
                    if ok and res ~= nil and res ~= false then
                        STATE.hakiTry[key] = true
                        log("Haki xong:", key, tostring(res))
                    end
                    task.wait(0.4)
                end
            end
        end
        task.wait(8)
    end
end

local STYLE_LIST = {
    {"BlackbeardReward", "Sword", "1"},
    {"BlackbeardReward", "Sword", "2"},
    {"BlackbeardReward", "Gun", "1"},
    {"BlackbeardReward", "Gun", "2"},
    {"BlackbeardReward", "FightingStyle", "1"},
    {"BlackbeardReward", "FightingStyle", "2"},
}

local function styleLoop()
    task.wait(5)
    while alive() do
        if Config.AutoFightingStyle then
            for _, row in ipairs(STYLE_LIST) do
                local key = table.concat(row, ":")
                if not STATE.styleTry[key] then
                    local ok, res = invoke(row[1], row[2], row[3])
                    if ok and res ~= nil and res ~= false then
                        STATE.styleTry[key] = true
                        log("Style xong:", key, tostring(res))
                    end
                    task.wait(0.4)
                end
            end
        end
        task.wait(10)
    end
end

--========================= FRUIT SNIPER =========================
local function ownedFruit(name)
    local low = string.lower(name)
    for _, holder in ipairs({LP.Character, LP:FindFirstChild("Backpack")}) do
        if holder then
            for _, t in ipairs(holder:GetChildren()) do
                if t:IsA("Tool") and string.lower(t.Name) == low then return true end
            end
        end
    end
    return false
end

local function fruitSniperLoop()
    while alive() do
        if Config.AutoFruitSniper then
            for _, group in ipairs({"Primary", "Normal"}) do
                for _, fruit in ipairs(Config.Fruits[group] or {}) do
                    if not alive() or not Config.AutoFruitSniper then return end
                    local now = os.clock()
                    if now >= (STATE.fruitCd[fruit] or 0) and not ownedFruit(fruit) then
                        local ok, res = invoke("Cousin", "Buy", fruit)
                        if not ok then
                            STATE.fruitCd[fruit] = now + 3
                        elseif res == false or res == nil then
                            STATE.fruitCd[fruit] = now + 6
                        else
                            local low = string.lower(tostring(res))
                            if string.find(low, "bought", 1, true) or string.find(low, "success", 1, true) then
                                STATE.fruitCd[fruit] = now + 180
                                notify("Kaitun", "Mua được: " .. fruit)
                            else
                                STATE.fruitCd[fruit] = now + 20
                            end
                        end
                        task.wait(0.6)
                    end
                end
            end
            task.wait(Config.FruitSniperDelay or 8)
        else
            task.wait(1)
        end
    end
end

--========================= CHEST =========================
local function firePrompt(p)
    if type(fireproximityprompt) == "function" then
        pcall(fireproximityprompt, p)
    else
        pcall(function()
            if type(setproximitypromptduration) == "function" then setproximitypromptduration(p, 0) end
        end)
    end
end

local function chestCandidates()
    local list = {}
    local function scan(container)
        for _, obj in ipairs(container:GetChildren()) do
            if string.find(string.lower(obj.Name), "chest", 1, true) then
                table.insert(list, obj)
            end
        end
    end
    scan(Workspace)
    for _, obj in ipairs(Workspace:GetChildren()) do
        if obj:IsA("Folder") or obj:IsA("Model") then
            pcall(function() scan(obj) end)
        end
    end
    return list
end

local function chestLoop()
    while alive() do
        if Config.AutoChest then
            pcall(function()
                local root = getRoot()
                if not root then return end
                for _, obj in ipairs(chestCandidates()) do
                    if not alive() or not Config.AutoChest then break end
                    local key = obj
                    if not STATE.chestCd[key] or STATE.chestCd[key] < os.clock() then
                        local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                        local part = obj:FindFirstChild("HumanoidRootPart")
                                   or obj:FindFirstChildWhichIsA("BasePart", true)
                        if prompt and part then
                            tpTo(CFrame.new(part.Position + Vector3.new(0, 4, 0)))
                            task.wait(0.25)
                            firePrompt(prompt)
                            STATE.chestCd[key] = os.clock() + 90
                            task.wait(0.3)
                        end
                    end
                end
            end)
            task.wait(Config.ChestScanDelay or 4)
        else
            task.wait(1)
        end
    end
end

--========================= TEAM / AFK / REJOIN =========================
local function setupTeam()
    if Config.Team and #Config.Team > 0 then
        pcall(function() CommF:InvokeServer("SetTeam", Config.Team) end)
        log("Team:", Config.Team)
    end
    pcall(function() CommF:InvokeServer("SetSpawnPoint") end)
end

local function antiAfk()
    if not Config.AntiAFK then return end
    track(LP.Idled:Connect(function()
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new(0, 0))
        end)
    end))
end

local function rejoinWatch()
    if not Config.AutoRejoin then return end
    task.spawn(function()
        while alive() do
            task.wait(3)
            if not LP or not LP.Parent then
                pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
                break
            end
        end
    end)
end

--========================= GUI =========================
local function saveConfig()
    if type(writefile) ~= "function" then return false end
    local ok = pcall(function()
        local data = {}
        for k, v in pairs(Config) do
            if type(v) ~= "function" then data[k] = v end
        end
        writefile("kaitun_config.json", HttpService:JSONEncode(data))
    end)
    return ok
end

local function loadConfig()
    if type(readfile) ~= "function" or type(isfile) ~= "function" then return false end
    local ok, data = pcall(function()
        if not isfile("kaitun_config.json") then return nil end
        return HttpService:JSONDecode(readfile("kaitun_config.json"))
    end)
    if ok and type(data) == "table" then
        mergeTable(Config, data)
        return true
    end
    return false
end

local GUI_TOGGLES = {
    {"Farm / kaitun",   "AutoFarm"},
    {"Auto Quest",      "AutoQuest"},
    {"Auto Attack",     "AutoAttack"},
    {"Gom quái",        "BringMob"},
    {"Xuyên vật cản",   "NoClip"},
    {"Chống kẹt",       "AntiStuck"},
    {"Auto Stats",      "AutoStats"},
    {"Auto Haki",       "AutoHaki"},
    {"Fighting Style",  "AutoFightingStyle"},
    {"Xả skill Z X C V","UseSkills"},
    {"Fruit Sniper",    "AutoFruitSniper"},
    {"Auto Chest",      "AutoChest"},
    {"Auto Reset",      "AutoReset"},
    {"Anti AFK",        "AntiAFK"},
    {"Auto Rejoin",     "AutoRejoin"},
}

local function makeGui()
    local parent = game:GetService("CoreGui")
    if type(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and h then parent = h end
    end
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
    frame.Size = UDim2.new(0, 232, 0, 532)
    frame.Position = UDim2.new(0, 16, 0, 90)
    frame.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Draggable = true
    frame.Parent = sg

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 34)
    title.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    title.BorderSizePixel = 0
    title.Text = "KAITUN  •  v4.2"
    title.TextColor3 = Color3.fromRGB(120, 220, 160)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 14
    title.Parent = frame

    local list = Instance.new("Frame")
    list.Size = UDim2.new(1, -16, 1, -120)
    list.Position = UDim2.new(0, 8, 0, 42)
    list.BackgroundTransparency = 1
    list.Parent = frame

    local ui = Instance.new("UIListLayout")
    ui.Padding = UDim.new(0, 2)
    ui.Parent = list

    local buttons = {}

    local function refresh()
        for _, b in ipairs(buttons) do
            local on = Config[b.key]
            b.btn.Text = b.label .. (on and "   ON" or "   OFF")
            b.btn.TextColor3 = on and Color3.fromRGB(120, 230, 150) or Color3.fromRGB(150, 150, 160)
            b.btn.BackgroundColor3 = on and Color3.fromRGB(30, 48, 36) or Color3.fromRGB(24, 24, 30)
        end
    end

    for _, row in ipairs(GUI_TOGGLES) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 24)
        b.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
        b.BorderSizePixel = 0
        b.Font = Enum.Font.Gotham
        b.TextSize = 12
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.TextColor3 = Color3.fromRGB(200, 200, 210)
        b.Text = row[1]
        b.Parent = list
        b.MouseButton1Click:Connect(function()
            Config[row[2]] = not Config[row[2]]
            refresh()
        end)
        table.insert(buttons, {btn = b, label = row[1], key = row[2]})
    end
    refresh()

    -- hàng nút chức năng
    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -16, 0, 28)
    bar.Position = UDim2.new(0, 8, 0, 438)
    bar.BackgroundTransparency = 1
    bar.Parent = frame

    local barLayout = Instance.new("UIListLayout")
    barLayout.FillDirection = Enum.FillDirection.Horizontal
    barLayout.Padding = UDim.new(0, 4)
    barLayout.Parent = bar

    local function smallButton(text, w, cb)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, w, 1, 0)
        b.BackgroundColor3 = Color3.fromRGB(34, 34, 44)
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamBold
        b.TextSize = 11
        b.TextColor3 = Color3.fromRGB(210, 210, 220)
        b.Text = text
        b.Parent = bar
        b.MouseButton1Click:Connect(cb)
        return b
    end

    smallButton("LƯU", 54, function()
        notify("Kaitun", saveConfig() and "Đã lưu config" or "Executor không cho ghi file")
    end)
    smallButton("TẢI", 54, function()
        loadConfig()
        refresh()
        notify("Kaitun", "Đã tải lại config")
    end)
    smallButton("ĐÓNG", 62, function()
        if type(getgenv().KaitunDestroy) == "function" then getgenv().KaitunDestroy() end
    end)

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -16, 0, 58)
    status.Position = UDim2.new(0, 8, 1, -62)
    status.TextWrapped = true
    status.TextYAlignment = Enum.TextYAlignment.Top
    status.BackgroundTransparency = 1
    status.Font = Enum.Font.Gotham
    status.TextSize = 11
    status.TextColor3 = Color3.fromRGB(150, 150, 160)
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Text = "đang khởi động..."
    status.Parent = frame

    task.spawn(function()
        while alive() and sg.Parent do
            local char = LP.Character
            local tool = char and char:FindFirstChildOfClass("Tool")
            status.Text = string.format(
                "LV %d | máu: %d%%%s\nđánh: %s\nquái: %d | cầm: %s\nremote: %s | buso: %s",
                getLevel(), math.floor(hpPercent()), retreating and " (đang hồi)" or "", farmInfo, #attackTargets,
                tool and tool.Name or "không",
                (RegAttack and RegHit) and "có" or "không",
                hasBuso() and "bật" or "tắt")
            task.wait(1)
        end
    end)

    return sg
end

--========================= DESTROY / START =========================
getgenv().KaitunDestroy = function()
    running = false
    STATE.running = false
    pcall(stopFarmState)
    pcall(restoreAllMobs)
    for _, c in ipairs(STATE.conns) do pcall(function() c:Disconnect() end) end
    STATE.conns = {}
    for _, svc in ipairs({game:GetService("CoreGui")}) do
        local ui = svc:FindFirstChild("KaitunUI")
        if ui then ui:Destroy() end
    end
    if type(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and h then
            local ui = h:FindFirstChild("KaitunUI")
            if ui then ui:Destroy() end
        end
    end
end

local function start()
    if not CommF then
        notify("Kaitun", "Không thấy Remotes.CommF_ — vẫn farm được nhưng không nhận quest.")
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

    scanQuest(true)
    notify("Kaitun v4.2", "Đã bật. Panel góc trái trên.")
    log("Bật. Char:", LP.Name, "LV:", getLevel())
end

start()
