--[[
    Võ Chí Công Hopper
    - Giao diện xanh góc trên trái (Place ID + trạng thái + Job ID + HOP SERVER)
    - Ô giữa trên cùng: số người trong server hiện tại (vd 3/12)
    - Chức năng: hop server ít người, nhập Job ID để vào server, rejoin,
      đổi Sea 1/2/3, copy Job ID, báo tên nhân vật về tool local.
    - Không dùng chung tên/script với bản gốc.
]]

repeat task.wait() until game:IsLoaded()
repeat task.wait() until game.Players and game.Players.LocalPlayer

-- Dọn bản cũ nếu chạy lại
local env = (type(getgenv) == "function" and getgenv()) or _G
if type(env._VCHopperCleanup) == "function" then
    pcall(env._VCHopperCleanup)
end

local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local oldGui = playerGui:FindFirstChild("VoChiCongHopperGui")
if oldGui then
    oldGui:Destroy()
end

local connections = {}
local function track(conn)
    table.insert(connections, conn)
    return conn
end

local isDestroyed = false

-- ============================================================================
-- Màu sắc & tiện ích giao diện
-- ============================================================================
local C = {
    card          = Color3.fromRGB(9, 20, 33),
    cardTop       = Color3.fromRGB(14, 31, 50),
    border        = Color3.fromRGB(34, 66, 96),
    field         = Color3.fromRGB(7, 17, 29),
    fieldBorder   = Color3.fromRGB(40, 74, 104),
    text          = Color3.fromRGB(233, 244, 255),
    cyan          = Color3.fromRGB(126, 227, 255),
    green         = Color3.fromRGB(26, 218, 146),
    greenDeep     = Color3.fromRGB(9, 160, 105),
    amber         = Color3.fromRGB(255, 184, 84),
    amberBg       = Color3.fromRGB(92, 54, 16),
    red           = Color3.fromRGB(255, 105, 115),
    muted         = Color3.fromRGB(126, 149, 174),
    blueBtn       = Color3.fromRGB(21, 52, 84),
    blueBtnHover  = Color3.fromRGB(30, 72, 112),
    copyStroke    = Color3.fromRGB(48, 100, 148),
}

local FAST_TWEEN = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function new(className, props, parent)
    local inst = Instance.new(className)
    for k, v in pairs(props) do
        inst[k] = v
    end
    if parent then
        inst.Parent = parent
    end
    return inst
end

local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = parent
    return c
end

local function circle(parent)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(1, 0)
    c.Parent = parent
    return c
end

local function stroke(parent, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Thickness = thickness or 1
    s.Transparency = transparency or 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

local function tween(obj, info, props)
    local t = TweenService:Create(obj, info, props)
    t:Play()
    return t
end

local function addHover(btn, baseColor, hoverColor)
    track(btn.MouseEnter:Connect(function()
        tween(btn, FAST_TWEEN, { BackgroundColor3 = hoverColor })
    end))
    track(btn.MouseLeave:Connect(function()
        tween(btn, FAST_TWEEN, { BackgroundColor3 = baseColor })
    end))
end

-- ============================================================================
-- ScreenGui
-- ============================================================================
local insetY = 0
pcall(function()
    insetY = GuiService:GetGuiInset().Y
end)

local screenGui = new("ScreenGui", {
    Name = "VoChiCongHopperGui",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 60,
}, playerGui)

-- ============================================================================
-- Khung xanh góc trên trái
-- ============================================================================
local CARD_W = 244
local CARD_H = 104
local CARD_X = 12
local CARD_Y = insetY + 4

local card = new("Frame", {
    Name = "Card",
    Size = UDim2.fromOffset(CARD_W, CARD_H),
    Position = UDim2.fromOffset(CARD_X, CARD_Y),
    BackgroundColor3 = C.card,
    BorderSizePixel = 0,
}, screenGui)
corner(card, 10)
stroke(card, C.border, 1, 0.1)
new("UIGradient", {
    Color = ColorSequence.new(C.cardTop, C.card),
    Rotation = 90,
}, card)

-- Hàng 1: icon + Place ID + trạng thái + nút ...
local header = new("Frame", {
    Name = "Header",
    Size = UDim2.new(1, -16, 0, 22),
    Position = UDim2.fromOffset(8, 5),
    BackgroundTransparency = 1,
}, card)

local logo = new("Frame", {
    Name = "Logo",
    Size = UDim2.fromOffset(16, 16),
    Position = UDim2.fromOffset(0, 3),
    BackgroundColor3 = Color3.fromRGB(255, 255, 255),
    BorderSizePixel = 0,
}, header)
corner(logo, 3)

local logoHole = new("Frame", {
    Size = UDim2.fromOffset(6, 6),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    BackgroundColor3 = C.cardTop,
    BorderSizePixel = 0,
    Rotation = 18,
}, logo)
corner(logoHole, 1)

local placeBtn = new("TextButton", {
    Name = "PlaceBtn",
    Size = UDim2.fromOffset(104, 22),
    Position = UDim2.fromOffset(22, 0),
    BackgroundTransparency = 1,
    Text = tostring(game.PlaceId),
    TextColor3 = C.cyan,
    TextSize = 12,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    AutoButtonColor = false,
}, header)

local statusLabel = new("TextLabel", {
    Name = "Status",
    Size = UDim2.fromOffset(78, 22),
    Position = UDim2.fromOffset(128, 0),
    BackgroundTransparency = 1,
    Text = "Sẵn sàng",
    TextColor3 = C.green,
    TextSize = 10,
    Font = Enum.Font.GothamMedium,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
}, header)

local moreBtn = new("TextButton", {
    Name = "MoreBtn",
    Size = UDim2.fromOffset(16, 22),
    Position = UDim2.new(1, -16, 0, 0),
    BackgroundTransparency = 1,
    Text = "...",
    TextColor3 = C.muted,
    TextSize = 13,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
}, header)

-- Hàng 2: Job ID + nút copy + huy hiệu số server ít người
local jobRow = new("Frame", {
    Name = "JobRow",
    Size = UDim2.new(1, -16, 0, 26),
    Position = UDim2.fromOffset(8, 32),
    BackgroundTransparency = 1,
}, card)

local jobInput = new("TextBox", {
    Name = "JobIdInput",
    Size = UDim2.new(1, -60, 1, 0),
    Position = UDim2.fromOffset(0, 0),
    BackgroundColor3 = C.field,
    BorderSizePixel = 0,
    Text = "",
    PlaceholderText = "Job ID",
    PlaceholderColor3 = C.muted,
    TextColor3 = C.text,
    TextSize = 11,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
    ClearTextOnFocus = false,
    ClipsDescendants = true,
}, jobRow)
corner(jobInput, 6)
local jobStroke = stroke(jobInput, C.fieldBorder, 1, 0.35)
new("UIPadding", {
    PaddingLeft = UDim.new(0, 9),
    PaddingRight = UDim.new(0, 5),
}, jobInput)

local copyBtn = new("TextButton", {
    Name = "CopyBtn",
    Size = UDim2.fromOffset(28, 26),
    Position = UDim2.new(1, -56, 0, 0),
    BackgroundColor3 = C.blueBtn,
    BorderSizePixel = 0,
    Text = "📋",
    TextColor3 = C.text,
    TextSize = 13,
    Font = Enum.Font.Gotham,
    AutoButtonColor = false,
}, jobRow)
corner(copyBtn, 6)
local copyStroke = stroke(copyBtn, C.copyStroke, 1, 0.35)
addHover(copyBtn, C.blueBtn, C.blueBtnHover)

local lowBadge = new("TextLabel", {
    Name = "LowBadge",
    Size = UDim2.fromOffset(24, 26),
    Position = UDim2.new(1, -24, 0, 0),
    BackgroundColor3 = C.amberBg,
    BorderSizePixel = 0,
    Text = "0",
    TextColor3 = C.amber,
    TextSize = 11,
    Font = Enum.Font.GothamBold,
}, jobRow)
corner(lowBadge, 6)
stroke(lowBadge, Color3.fromRGB(125, 77, 26), 1, 0.3)

-- Hàng 3: HOP SERVER
local hopBtn = new("TextButton", {
    Name = "HopBtn",
    Size = UDim2.new(1, -16, 0, 32),
    Position = UDim2.fromOffset(8, 64),
    BackgroundColor3 = Color3.fromRGB(9, 175, 112),
    BorderSizePixel = 0,
    Text = "🚀  HOP SERVER",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 13,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
}, card)
corner(hopBtn, 7)
new("UIGradient", {
    Color = ColorSequence.new(Color3.fromRGB(23, 211, 139), Color3.fromRGB(5, 146, 92)),
    Rotation = 90,
}, hopBtn)
local hopStroke = stroke(hopBtn, Color3.fromRGB(103, 247, 190), 1, 0.55)

track(hopBtn.MouseEnter:Connect(function()
    tween(hopStroke, FAST_TWEEN, { Transparency = 0.15 })
end))
track(hopBtn.MouseLeave:Connect(function()
    tween(hopStroke, FAST_TWEEN, { Transparency = 0.55 })
end))

-- ============================================================================
-- Ô giữa trên cùng: số người trong server (3/12)
-- ============================================================================
local playerPill = new("Frame", {
    Name = "PlayerPill",
    Size = UDim2.fromOffset(96, 30),
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 4),
    BackgroundColor3 = C.card,
    BorderSizePixel = 0,
}, screenGui)
corner(playerPill, 15)
stroke(playerPill, C.green, 1.5, 0.08)
new("UIGradient", {
    Color = ColorSequence.new(C.cardTop, C.card),
    Rotation = 90,
}, playerPill)

local peopleIcon = new("Frame", {
    Name = "PeopleIcon",
    Size = UDim2.fromOffset(18, 16),
    Position = UDim2.fromOffset(10, 7),
    BackgroundTransparency = 1,
}, playerPill)

local p2Head = new("Frame", {
    Size = UDim2.fromOffset(4, 4),
    Position = UDim2.fromOffset(0, 2),
    BackgroundColor3 = C.greenDeep,
    BorderSizePixel = 0,
}, peopleIcon)
circle(p2Head)

local p2Body = new("Frame", {
    Size = UDim2.fromOffset(7, 5),
    Position = UDim2.fromOffset(0, 7),
    BackgroundColor3 = C.greenDeep,
    BorderSizePixel = 0,
}, peopleIcon)
corner(p2Body, 2)

local p1Head = new("Frame", {
    Size = UDim2.fromOffset(5, 5),
    Position = UDim2.fromOffset(6, 0),
    BackgroundColor3 = C.green,
    BorderSizePixel = 0,
}, peopleIcon)
circle(p1Head)

local p1Body = new("Frame", {
    Size = UDim2.fromOffset(9, 6),
    Position = UDim2.fromOffset(5, 6),
    BackgroundColor3 = C.green,
    BorderSizePixel = 0,
}, peopleIcon)
corner(p1Body, 3)

local playerCountLabel = new("TextLabel", {
    Name = "PlayerCount",
    Size = UDim2.fromOffset(56, 30),
    Position = UDim2.fromOffset(30, 0),
    BackgroundTransparency = 1,
    Text = "0/0",
    TextColor3 = C.green,
    TextSize = 13,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
}, playerPill)

-- ============================================================================
-- Menu phụ (...) cho các chức năng còn lại
-- ============================================================================
local EXTRA_ROWS = {
    { text = "Rejoin server" },
    { text = "Sea 1" },
    { text = "Sea 2" },
    { text = "Sea 3" },
    { text = "Đồng bộ lại" },
}

local extraPanel = new("Frame", {
    Name = "ExtraPanel",
    Visible = false,
    Size = UDim2.fromOffset(CARD_W, 4 + #EXTRA_ROWS * 24 + 4),
    Position = UDim2.fromOffset(CARD_X, CARD_Y + CARD_H + 6),
    BackgroundColor3 = C.card,
    BorderSizePixel = 0,
}, screenGui)
corner(extraPanel, 8)
stroke(extraPanel, C.border, 1, 0.15)

local extraButtons = {}
for i, item in ipairs(EXTRA_ROWS) do
    local btn = new("TextButton", {
        Name = "Extra" .. tostring(i),
        Size = UDim2.new(1, -8, 0, 24),
        Position = UDim2.fromOffset(4, 4 + (i - 1) * 24),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        Text = "   " .. item.text,
        TextColor3 = C.text,
        TextSize = 11,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false,
    }, extraPanel)
    corner(btn, 5)
    addHover(btn, C.card, Color3.fromRGB(20, 42, 66))
    extraButtons[i] = btn
end

-- ============================================================================
-- Trạng thái & số người trong server
-- ============================================================================
local statusVersion = 0
local function setStatus(text, color, autoResetSeconds)
    statusVersion = statusVersion + 1
    local myVer = statusVersion
    local col = color or C.green
    statusLabel.Text = text
    statusLabel.TextColor3 = col
    if autoResetSeconds then
        task.delay(autoResetSeconds, function()
            if not isDestroyed and statusVersion == myVer then
                statusLabel.Text = "Sẵn sàng"
                statusLabel.TextColor3 = C.green
            end
        end)
    end
end

local function updatePlayerCount()
    local cur = #Players:GetPlayers()
    local maxP = Players.MaxPlayers
    if not maxP or maxP <= 0 then
        maxP = 12
    end
    playerCountLabel.Text = string.format("%d/%d", cur, maxP)
end
updatePlayerCount()
track(Players.PlayerAdded:Connect(updatePlayerCount))
track(Players.PlayerRemoving:Connect(updatePlayerCount))

-- ============================================================================
-- Báo tên nhân vật về tool local (giữ nguyên endpoint của bản gốc)
-- ============================================================================
local SERVER_URL = "http://127.0.0.1:8765/report_player"
local mappingAttempts = 0
local maxMappingAttempts = 12
local mappingInterval = 3
local isMappingComplete = false
local httpRequest = request or http_request or (syn and syn.request)

local function updateSyncVisual(state)
    if isDestroyed or not logo then return end
    if state == "done" then
        logo.BackgroundColor3 = C.green
    elseif state == "syncing" then
        logo.BackgroundColor3 = C.amber
    else
        logo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    end
end

local function reportPlayerName()
    if isMappingComplete or isDestroyed then return end
    if type(httpRequest) ~= "function" then
        isMappingComplete = true
        updateSyncVisual("done")
        return
    end

    mappingAttempts = mappingAttempts + 1
    updateSyncVisual("syncing")

    local success, result = pcall(function()
        return httpRequest({
            Url = SERVER_URL,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = '{"player_name":"' .. tostring(player.Name) .. '"}',
        })
    end)

    if success and result and result.Body then
        pcall(function()
            local data = HttpService:JSONDecode(result.Body)
            if data and data.status == "success" then
                isMappingComplete = true
            end
        end)
    end
    updateSyncVisual(isMappingComplete and "done" or "idle")
end

-- ============================================================================
-- Phần lõi: remotes, teleport, đổi Sea
-- ============================================================================
local ServerBrowser = ReplicatedStorage:WaitForChild("__ServerBrowser")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local CommF_ = Remotes:WaitForChild("CommF_")

local function normalizeJobIdForTeleport(rawJobId)
    local jobId = tostring(rawJobId or ""):gsub("%s+", "")
    if jobId == "" then
        return "", false
    end

    local isCurrentServer = (jobId:lower() == game.JobId:lower())
    if isCurrentServer then
        -- __ServerBrowser chặn đúng JobId hiện tại, đổi hoa/thường để ép Roblox về lại server cũ
        if jobId == game.JobId then
            local flipped = jobId:upper()
            if flipped == game.JobId then
                flipped = jobId:lower()
            end
            return flipped, true
        end
    end

    return jobId, isCurrentServer
end

local function teleportToServer(rawJobId)
    local targetJobId, isSameServer = normalizeJobIdForTeleport(rawJobId)
    if targetJobId == "" then
        return false, "Empty Job ID"
    end

    local teleportStarted = false
    local tpConn = player.OnTeleport:Connect(function(state)
        if state == Enum.TeleportState.RequestedFromServer
            or state == Enum.TeleportState.Started
            or state == Enum.TeleportState.InProgress then
            teleportStarted = true
        end
    end)

    local success, err = pcall(function()
        ServerBrowser:InvokeServer("teleport", targetJobId)
    end)

    if success and isSameServer and not teleportStarted then
        local deadline = os.clock() + 1.5
        while not teleportStarted and os.clock() < deadline do
            task.wait(0.05)
        end
        if not teleportStarted then
            local doRejoin = Remotes:FindFirstChild("DoRejoin")
            if doRejoin and doRejoin:IsA("RemoteEvent") then
                pcall(function()
                    doRejoin:FireServer()
                end)
            end
        end
    end

    tpConn:Disconnect()

    if not success then
        warn("Teleport failed:", err)
        return false, err
    end
    return true
end

local function detectCurrentSea()
    local ok, sea = pcall(function()
        local util = ReplicatedStorage:FindFirstChild("Util")
        local realmModule = util and util:FindFirstChild("Realm")
        if realmModule then
            return require(realmModule).safeGetCurrentSeaAsync()
        end
        return nil
    end)
    if ok and (sea == "Sea1" or sea == "Sea2" or sea == "Sea3") then
        return sea
    end
    local pid = game.PlaceId
    if pid == 2753915549 then
        return "Sea1"
    elseif pid == 4442272183 then
        return "Sea2"
    elseif pid == 7449423635 or pid == 100117331123089 then
        return "Sea3"
    end
    return nil
end

local seaConfigs = {
    { key = "Sea1", label = "Sea 1", remote = "TravelMain" },
    { key = "Sea2", label = "Sea 2", remote = "TravelDressrosa" },
    { key = "Sea3", label = "Sea 3", remote = "TravelZou" },
}

local function highlightCurrentSea(seaKey)
    for i, cfg in ipairs(seaConfigs) do
        local btn = extraButtons[i + 1]
        if btn then
            if cfg.key == seaKey then
                btn.Text = "   • " .. cfg.label
                btn.TextColor3 = C.green
            else
                btn.Text = "   " .. cfg.label
                btn.TextColor3 = C.text
            end
        end
    end
end

local isHopping = false
local lastJoinAttempt = 0

local function copyText(str, label)
    if type(setclipboard) == "function" then
        setclipboard(tostring(str))
        setStatus(label or "Đã chép", C.green, 1.5)
    else
        setStatus("Lỗi chép", C.red, 1.5)
    end
end

local function joinServerByJobId(rawJobId)
    local cleaned = tostring(rawJobId or ""):gsub("%s+", "")
    if cleaned == "" then return end
    if os.clock() - lastJoinAttempt < 0.75 then return end
    lastJoinAttempt = os.clock()

    local isRejoin = (cleaned:lower() == game.JobId:lower())
    setStatus(isRejoin and "Rejoin..." or "Đang vào...", C.amber)

    task.spawn(function()
        local ok = teleportToServer(cleaned)
        if not ok then
            setStatus("Lỗi!", C.red, 2)
        end
    end)
end

local function ensureTeamSelected()
    if not player.Team then
        setStatus("Chọn team...", C.amber)
        local ok = pcall(function()
            CommF_:InvokeServer("SetTeam", (env and env.Team) or "Pirates")
        end)
        if ok then
            local deadline = os.clock() + 4
            while not player.Team and os.clock() < deadline do
                task.wait(0.1)
            end
            if player.Team then
                setStatus("Team OK", C.green)
                task.wait(0.35)
            end
        end
    end
end

local function travelToSea(cfg)
    local char = player.Character
    if char and char:GetAttribute("InCombat") then
        setStatus("Đang combat!", C.red, 2)
        return
    end

    setStatus(cfg.label .. "...", C.amber)
    task.spawn(function()
        ensureTeamSelected()
        local ok = pcall(function()
            CommF_:InvokeServer(cfg.remote)
        end)
        if ok then
            setStatus("→ " .. cfg.label, C.green, 3)
        else
            setStatus("Lỗi!", C.red, 2)
        end
    end)
end

local function hopViaServerBrowserFallback()
    local ok, list = pcall(function()
        return ServerBrowser:InvokeServer("list")
    end)
    if not ok or type(list) ~= "table" then
        return nil
    end

    local bestJobId, bestCount = nil, math.huge
    for jobId, info in pairs(list) do
        if type(jobId) == "string" and jobId ~= game.JobId and type(info) == "table" then
            local c = tonumber(info.Count) or 99
            if c >= 1 and c < bestCount then
                bestCount = c
                bestJobId = jobId
            end
        end
    end
    return bestJobId, bestCount
end

local function hopToLowPlayerServer()
    if isHopping then return end
    isHopping = true
    lowBadge.Text = "0"
    setStatus("Đang tìm...", C.amber)

    task.spawn(function()
        local cursor = ""
        local suitableServers = {}
        local attempts = 0
        local maxAttempts = 5

        repeat
            attempts = attempts + 1
            local url = "https://games.roblox.com/v1/games/"
                .. tostring(game.PlaceId)
                .. "/servers/Public?sortOrder=Asc&limit=100&cursor="
                .. tostring(cursor)

            local success, result = pcall(function()
                return HttpService:JSONDecode(game:HttpGet(url))
            end)

            if success and type(result) == "table" and type(result.data) == "table" then
                for _, server in pairs(result.data) do
                    if type(server) == "table"
                        and server.playing
                        and server.id
                        and server.playing >= 1
                        and server.playing <= 2
                        and server.id ~= game.JobId then
                        table.insert(suitableServers, server)
                        lowBadge.Text = tostring(math.min(#suitableServers, 99))
                        setStatus("Ít ng " .. #suitableServers .. "/10", C.amber)

                        if #suitableServers >= 10 then
                            setStatus("Đang chuyển!", C.green)
                            task.wait(0.6)
                            local ok = teleportToServer(suitableServers[10].id)
                            if not ok then
                                setStatus("Lỗi!", C.red, 2)
                            end
                            isHopping = false
                            return
                        end
                    end
                end
                cursor = result.nextPageCursor or ""
            else
                task.wait(1.2)
                if attempts >= maxAttempts then
                    break
                end
            end
        until cursor == "" or attempts >= maxAttempts

        if #suitableServers > 0 then
            setStatus("Chuyển #" .. #suitableServers, C.amber)
            task.wait(0.6)
            local ok = teleportToServer(suitableServers[#suitableServers].id)
            if not ok then
                setStatus("Lỗi!", C.red, 2)
            end
        else
            setStatus("Dự phòng...", C.cyan)
            local fbJob, fbCount = hopViaServerBrowserFallback()
            if fbJob then
                setStatus("Vào (" .. tostring(fbCount) .. "p)", C.green)
                task.wait(0.4)
                local ok = teleportToServer(fbJob)
                if not ok then
                    setStatus("Lỗi!", C.red, 2)
                end
            else
                setStatus("Hết server!", C.red, 2)
            end
        end

        isHopping = false
    end)
end

-- ============================================================================
-- Gắn sự kiện
-- ============================================================================
track(placeBtn.MouseButton1Click:Connect(function()
    copyText(game.PlaceId, "Đã chép ID")
end))

track(copyBtn.MouseButton1Click:Connect(function()
    copyText(game.JobId, "Đã chép Job")
    tween(copyStroke, FAST_TWEEN, { Color = C.green, Transparency = 0.1 })
    task.delay(0.8, function()
        if not isDestroyed then
            tween(copyStroke, FAST_TWEEN, { Color = C.copyStroke, Transparency = 0.35 })
        end
    end)
end))

track(jobInput.Focused:Connect(function()
    tween(jobStroke, FAST_TWEEN, { Color = C.green, Transparency = 0.1 })
end))
track(jobInput.FocusLost:Connect(function()
    tween(jobStroke, FAST_TWEEN, { Color = C.fieldBorder, Transparency = 0.35 })
    local cleaned = jobInput.Text:gsub("%s+", "")
    if cleaned ~= "" then
        joinServerByJobId(cleaned)
    end
end))

track(moreBtn.MouseButton1Click:Connect(function()
    extraPanel.Visible = not extraPanel.Visible
end))

track(hopBtn.MouseButton1Click:Connect(function()
    extraPanel.Visible = false
    hopToLowPlayerServer()
end))

track(extraButtons[1].MouseButton1Click:Connect(function()
    extraPanel.Visible = false
    joinServerByJobId(game.JobId)
end))

for i, cfg in ipairs(seaConfigs) do
    track(extraButtons[i + 1].MouseButton1Click:Connect(function()
        extraPanel.Visible = false
        travelToSea(cfg)
    end))
end

track(extraButtons[5].MouseButton1Click:Connect(function()
    extraPanel.Visible = false
    isMappingComplete = false
    mappingAttempts = 0
    task.spawn(reportPlayerName)
    setStatus("Đang đồng bộ", C.cyan, 1)
end))

track(TeleportService.TeleportInitFailed:Connect(function(_, teleportResult, errorMessage)
    warn("TeleportInitFailed:", tostring(teleportResult), errorMessage)
    setStatus("Lỗi TP!", C.red, 2.5)
    isHopping = false
end))

-- Đồng bộ tên nhân vật về tool (chạy nền)
task.spawn(function()
    reportPlayerName()
    while not isDestroyed and mappingAttempts < maxMappingAttempts and not isMappingComplete do
        task.wait(mappingInterval)
        if not isDestroyed then
            reportPlayerName()
        end
    end
end)

-- Đánh dấu sea đang ở trong menu ...
task.spawn(function()
    local seaKey = detectCurrentSea()
    if seaKey and not isDestroyed then
        highlightCurrentSea(seaKey)
    end
end)

-- ============================================================================
-- Dọn dẹp khi chạy lại script
-- ============================================================================
env._VCHopperCleanup = function()
    isDestroyed = true
    for _, c in ipairs(connections) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(connections)
    if screenGui and screenGui.Parent then
        screenGui:Destroy()
    end
end
