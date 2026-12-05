-- Run on the client after joining the game.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
assert(player, "HiveScanner must run on the client")

local requirements = { TadpoleBee = 5, BuoyantBee = 5 }
local protectedName = "luh4ik"
local autoEnabled = true
local lastAttempt = {}
local verifications = {}
local unclaimedSince = {}
local unclaimedTimeout = 10 * 60
local colors = {
    background = Color3.fromRGB(15, 15, 18),
    panel = Color3.fromRGB(25, 25, 29),
    text = Color3.fromRGB(230, 230, 235),
    muted = Color3.fromRGB(145, 145, 155),
    pass = Color3.fromRGB(90, 210, 135),
    fail = Color3.fromRGB(245, 95, 105),
}

local function create(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local playerGui = player:WaitForChild("PlayerGui")
local previous = playerGui:FindFirstChild("HiveScanner")
if previous then
    previous:Destroy()
end
local gui = create("ScreenGui", {
    Name = "HiveScanner", ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)
local window = create("Frame", {
    Name = "Window", Position = UDim2.fromScale(0.04, 0.2),
    Size = UDim2.fromScale(0.92, 0.55), BackgroundColor3 = colors.background,
    BorderSizePixel = 0, Active = true,
}, gui)
local sizeConstraint = create("UISizeConstraint", { MinSize = Vector2.new(300, 440), MaxSize = Vector2.new(2400, 1400) }, window)
create("UICorner", { CornerRadius = UDim.new(0, 5) }, window)
create("UIStroke", { Color = Color3.fromRGB(65, 65, 73), Thickness = 1 }, window)

local function label(parent, text, position, size, color)
    return create("TextLabel", {
        BackgroundTransparency = 1, Position = position, Size = size,
        Font = Enum.Font.Code, TextSize = 14, TextColor3 = color or colors.text,
        Text = text, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
end

local title = label(window, "  HIVE SCANNER", UDim2.new(), UDim2.new(1, -85, 0, 36))
title.Active = true
local close = create("TextButton", {
    Text = "X", Font = Enum.Font.Code, TextSize = 16,
    TextColor3 = colors.muted, BackgroundTransparency = 1,
    Position = UDim2.new(1, -38, 0, 0), Size = UDim2.fromOffset(38, 36),
}, window)
close.Activated:Connect(function() gui:Destroy() end)

local scroll = create("ScrollingFrame", {
    Position = UDim2.fromOffset(10, 40), Size = UDim2.new(1, -20, 1, -130),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
    CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
    ScrollingDirection = Enum.ScrollingDirection.X,
}, window)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, scroll)

local status = label(window, "Auto kick ON | No hive: 10 min | LuH4iK exempt", UDim2.new(0, 10, 1, -38), UDim2.new(1, -40, 0, 28), colors.muted)
local autoButton = create("TextButton", {
    Name = "AutoKick", Text = "AUTO  ON", Font = Enum.Font.Code,
    TextSize = 15, TextColor3 = Color3.fromRGB(12, 12, 12),
    BackgroundColor3 = Color3.fromRGB(235, 235, 235), BorderSizePixel = 0,
    Position = UDim2.new(0, 10, 1, -80), Size = UDim2.new(1, -40, 0, 34),
}, window)
create("UIStroke", { Color = Color3.fromRGB(85, 85, 85), Thickness = 1 }, autoButton)
autoButton.Activated:Connect(function()
    autoEnabled = not autoEnabled
    table.clear(verifications)
    autoButton.Text = autoEnabled and "AUTO  ON" or "AUTO  OFF"
    autoButton.BackgroundColor3 = autoEnabled and Color3.fromRGB(235, 235, 235) or Color3.fromRGB(32, 32, 32)
    autoButton.TextColor3 = autoEnabled and Color3.fromRGB(12, 12, 12) or colors.text
    status.Text = autoEnabled and "Auto kick ON | No hive: 10 min | LuH4iK exempt" or "Auto kick disabled"
    status.TextColor3 = colors.muted
end)
local resizeHandle = create("TextButton", {
    Text = "◢", TextSize = 20, Font = Enum.Font.Code,
    TextColor3 = colors.muted, BackgroundTransparency = 1,
    AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1),
    Size = UDim2.fromOffset(26, 26),
}, window)
local minimize = create("TextButton", {
    Text = "−", TextSize = 20, Font = Enum.Font.Code,
    TextColor3 = colors.text, BackgroundTransparency = 1,
    Position = UDim2.new(1, -76, 0, 0), Size = UDim2.fromOffset(38, 36),
}, window)
local minimized = false
local expandedSize = window.Size
minimize.Activated:Connect(function()
    minimized = not minimized
    if minimized then
        expandedSize = window.Size
        sizeConstraint.MinSize = Vector2.new(300, 36)
        window.Size = UDim2.new(expandedSize.X.Scale, expandedSize.X.Offset, 0, 36)
    else
        sizeConstraint.MinSize = Vector2.new(300, 440)
        window.Size = expandedSize
    end
    scroll.Visible = not minimized
    status.Visible = not minimized
    autoButton.Visible = not minimized
    resizeHandle.Visible = not minimized
    minimize.Text = minimized and "+" or "−"
end)

local columns = {}
local actionButtons = {}
local ownerEffects = {}
for index = 1, 6 do
    local panel = create("Frame", {
        Name = "Hive" .. index, LayoutOrder = index,
        Size = UDim2.new(1 / 6, -7, 1, -8), BackgroundColor3 = colors.panel,
        BorderSizePixel = 0,
    }, scroll)
    create("UISizeConstraint", { MinSize = Vector2.new(170, 0) }, panel)
    local effect = create("Frame", {
        Name = "OwnerEffect", Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
        ClipsDescendants = true, ZIndex = 1,
    }, panel)
    local halo = create("UIStroke", {
        Color = Color3.new(1, 1, 1), Thickness = 5, Transparency = 0.85,
    }, panel)
    local outline = create("UIStroke", {
        Color = Color3.new(1, 1, 1), Thickness = 1.5, Transparency = 1,
    }, effect)
    local gradient = create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.85),
            NumberSequenceKeypoint.new(0.45, 0.6),
            NumberSequenceKeypoint.new(0.5, 0),
            NumberSequenceKeypoint.new(0.55, 0.6),
            NumberSequenceKeypoint.new(1, 0.85),
        }),
    }, outline)
    local sweep = create("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.94,
        BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 28),
    }, effect)
    local particles = {}
    for particleIndex = 1, 12 do
        particles[particleIndex] = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0,
            BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(3, 3),
        }, effect)
    end
    ownerEffects[index] = {
        panel = panel, layer = effect, halo = halo, outline = outline,
        gradient = gradient, sweep = sweep, particles = particles,
    }
    local rows = {}
    for row = 1, 10 do
        rows[row] = label(panel, "", UDim2.fromOffset(10, 8 + (row - 1) * 25), UDim2.new(1, -20, 0, 24))
    end
    rows[1].Text = "HIVE " .. index
    rows[8].Text = "REQUIREMENTS"
    rows[8].TextColor3 = colors.muted
    columns[index] = rows
    actionButtons[index] = {}
    for position, command in ipairs({ "kick", "ban" }) do
        local button = create("TextButton", {
            Name = command, Text = string.upper(command), Font = Enum.Font.Code,
            TextSize = 14, TextColor3 = colors.muted,
            BackgroundColor3 = Color3.fromRGB(40, 40, 46), BorderSizePixel = 0,
            Position = UDim2.new((position - 1) * 0.5, 8, 0, 265),
            Size = UDim2.new(0.5, -12, 0, 30), AutoButtonColor = false,
        }, panel)
        actionButtons[index][command] = button
    end
end

-- ValueBase markers use their value. Geometry markers are enabled by presence.
local function markerEnabled(marker)
    if not marker then return false end
    if marker:IsA("BoolValue") then return marker.Value end
    if marker:IsA("NumberValue") or marker:IsA("IntValue") then return marker.Value ~= 0 end
    if marker:IsA("StringValue") then
        local value = string.lower(marker.Value)
        return value ~= "" and value ~= "false" and value ~= "0"
    end
    return true
end

local function ownerName(hive)
    local owner = hive:FindFirstChild("Owner")
    if not owner or not owner:IsA("ValueBase") then return nil, "Owner unavailable" end
    local value = owner.Value
    if typeof(value) == "Instance" then return value.Name end
    if typeof(value) == "string" then
        if value == "" then return nil, "Empty hive" end
        return value
    end
    if typeof(value) == "number" then
        if value <= 0 then return nil, "Empty hive" end
        local ownerPlayer = Players:GetPlayerByUserId(value)
        return ownerPlayer and ownerPlayer.Name or tostring(value)
    end
    return nil, "Empty hive"
end

-- Unknown ownership pauses the timeout until all six hives are observable.
local function readClaimedPlayers()
    local honeycombs = workspace:FindFirstChild("Honeycombs")
    if not honeycombs then return nil end
    local claimed = {}
    for index = 1, 6 do
        local hive = honeycombs:FindFirstChild("Hive" .. index)
        if not hive then return nil end
        local name, reason = ownerName(hive)
        if not name and reason ~= "Empty hive" then return nil end
        if name then claimed[string.lower(name)] = true end
    end
    return claimed
end

local sending = false
local nextSendAt = 0
local function sendCommand(index, command, expectedUserId, unclaimedTarget)
    if sending or os.clock() < nextSendAt or not gui.Parent then return false end
    local honeycombs = workspace:FindFirstChild("Honeycombs")
    local hive = index and honeycombs and honeycombs:FindFirstChild("Hive" .. index)
    local name = hive and ownerName(hive)
    local target = unclaimedTarget or (name and Players:FindFirstChild(name))
    if unclaimedTarget then
        local claimed = readClaimedPlayers()
        local since = unclaimedSince[unclaimedTarget.UserId]
        if not claimed or claimed[string.lower(unclaimedTarget.Name)] or not since
            or os.clock() - since < unclaimedTimeout or unclaimedTarget.Parent ~= Players then
            return false
        end
    end
    if expectedUserId and (not autoEnabled or not target or target.UserId ~= expectedUserId) then return false end
    if not target or not target:IsA("Player") then
        status.Text = "Player unavailable"
        status.TextColor3 = colors.fail
        return false
    end
    if string.lower(target.Name) == protectedName then
        status.Text = "LuH4iK is protected"
        status.TextColor3 = colors.muted
        return false
    end
    sending = true
    local message = "/" .. command .. " " .. target.Name
    local ok, err = pcall(function()
        if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
            local channels = TextChatService:FindFirstChild("TextChannels")
            local general = channels and channels:FindFirstChild("RBXGeneral")
            local input = TextChatService:FindFirstChild("ChatInputBarConfiguration")
            local channel = general or (input and input.TargetTextChannel)
            assert(channel, "No chat channel available")
            channel:SendAsync(message)
        else
            local events = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
            local remote = events and events:FindFirstChild("SayMessageRequest")
            assert(remote and remote:IsA("RemoteEvent"), "Legacy chat unavailable")
            remote:FireServer(message, "All")
        end
    end)
    if gui.Parent then
        status.Text = ok and ("Sent " .. message) or ("Chat error: " .. tostring(err))
        status.TextColor3 = ok and colors.text or colors.fail
    end
    sending = false
    nextSendAt = os.clock() + 1.5
    return ok
end

for index = 1, 6 do
    for command, button in pairs(actionButtons[index]) do
        button.Activated:Connect(function() sendCommand(index, command) end)
    end
end

local function render(index, honeycombs)
    local rows = columns[index]
    local hive = honeycombs and honeycombs:FindFirstChild("Hive" .. index)
    local name, ownerStatus
    if hive then name, ownerStatus = ownerName(hive) end
    rows[2].Text = name or ownerStatus or "Waiting for hive"
    local target = name and Players:FindFirstChild(name)
    local canSend = target ~= nil and target:IsA("Player")
    local isProtected = canSend and string.lower(target.Name) == protectedName
    local effect = ownerEffects[index]
    effect.layer.Visible = isProtected
    effect.halo.Enabled = isProtected
    effect.panel.BackgroundColor3 = isProtected and Color3.fromRGB(7, 7, 7) or colors.panel
    rows[1].Text = isProtected and "HIVE " .. index .. " / OWNER" or "HIVE " .. index
    rows[2].Font = isProtected and Enum.Font.GothamBold or Enum.Font.Code
    rows[2].TextColor3 = isProtected and Color3.new(1, 1, 1) or colors.text
    canSend = canSend and not isProtected
    for _, button in pairs(actionButtons[index]) do
        button.Active = canSend
        button.AutoButtonColor = canSend
        button.TextColor3 = canSend and colors.text or colors.muted
    end
    local cells = hive and hive:FindFirstChild("Cells")
    local counts = { TadpoleBee = 0, BuoyantBee = 0 }
    local gifted = { TadpoleBee = 0, BuoyantBee = 0 }
    local occupied, locked, unknown = 0, 0, 0
    if cells then
        for _, cell in ipairs(cells:GetChildren()) do
            if markerEnabled(cell:FindFirstChild("CellLocked")) then
                locked += 1
            else
                local cellType = cell:FindFirstChild("CellType")
                if cellType and cellType:IsA("StringValue") then
                    local bee = cellType.Value
                    if bee ~= "" and bee ~= "Empty" and bee ~= "None" then
                        occupied += 1
                        if counts[bee] ~= nil then
                            counts[bee] += 1
                            if markerEnabled(cell:FindFirstChild("GiftedCell")) then
                                gifted[bee] += 1
                            end
                        end
                    end
                else
                    unknown += 1
                end
            end
        end
    end
    rows[3].Text = "Tadpole    " .. counts.TadpoleBee
    rows[4].Text = "  Gifted   " .. gifted.TadpoleBee
    rows[5].Text = "Buoyant    " .. counts.BuoyantBee
    rows[6].Text = "  Gifted   " .. gifted.BuoyantBee
    rows[4].TextColor3 = colors.muted
    rows[6].TextColor3 = colors.muted
    rows[7].Text = string.format("Bees %d | Locked %d", occupied, locked)
    rows[7].TextColor3 = colors.muted
    -- All 50 grid positions must be present before automatic moderation.
    local completeGrid = cells ~= nil
    if cells then
        for x = 1, 5 do
            for y = 1, 10 do
                if not cells:FindFirstChild(string.format("C%d,%d", x, y)) then
                    completeGrid = false
                end
            end
        end
    end
    local ready = name ~= nil and completeGrid and unknown == 0
    for offset, bee in ipairs({ "TadpoleBee", "BuoyantBee" }) do
        local row = rows[8 + offset]
        local shortName = bee == "TadpoleBee" and "Tadpole" or "Buoyant"
        if ready then
            local passes = counts[bee] >= requirements[bee]
            row.Text = string.format("%s %d/%d %s", shortName, counts[bee], requirements[bee], passes and "OK" or "FAIL")
            row.TextColor3 = passes and colors.pass or colors.fail
        else
            row.Text = shortName .. " --"
            row.TextColor3 = colors.muted
        end
    end
    if name and not ready then rows[7].Text = "Waiting for cell data" end
    local fails = counts.TadpoleBee < requirements.TadpoleBee or counts.BuoyantBee < requirements.BuoyantBee
    if ready and canSend and fails then return target end
    return nil
end

local connections = {}
connections[#connections + 1] = Players.PlayerRemoving:Connect(function(leaving)
    unclaimedSince[leaving.UserId] = nil
    lastAttempt[leaving.UserId] = nil
    verifications[leaving.UserId] = nil
end)
connections[#connections + 1] = RunService.RenderStepped:Connect(function()
    if minimized then return end
    local time = os.clock()
    for _, effect in ipairs(ownerEffects) do
        if effect.layer.Visible then
            local pulse = (math.sin(time * 3) + 1) * 0.5
            effect.halo.Transparency = 0.78 + pulse * 0.16
            effect.halo.Thickness = 3 + pulse * 4
            effect.outline.Transparency = 0.1 + pulse * 0.25
            effect.gradient.Rotation = (time * 65) % 360
            effect.sweep.Position = UDim2.new(0, 0, (time * 0.32) % 1.3 - 0.15, 0)
            local phase = (time % 3) / 3
            for index, particle in ipairs(effect.particles) do
                local angle = index * math.pi / 6 + time * 0.25
                particle.Position = UDim2.fromScale(
                    0.5 + math.cos(angle) * phase * 0.75,
                    0.12 + math.sin(angle) * phase * 0.45
                )
                particle.BackgroundTransparency = 0.25 + phase * 0.75
                particle.Rotation = time * 60 + index * 30
            end
        end
    end
end)
local dragging, resizing, dragStart, windowStart, resizeStart, sizeStart
connections[#connections + 1] = resizeHandle.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        resizing = input
        resizeStart = input.Position
        sizeStart = window.AbsoluteSize
    end
end)
connections[#connections + 1] = title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = input
        dragStart = input.Position
        windowStart = window.Position
    end
end)
connections[#connections + 1] = UserInputService.InputChanged:Connect(function(input)
    if resizing and not minimized and (input.UserInputType == Enum.UserInputType.MouseMovement or input == resizing) then
        local delta = input.Position - resizeStart
        window.Size = UDim2.fromOffset(
            math.clamp(sizeStart.X + delta.X, 300, 2400),
            math.clamp(sizeStart.Y + delta.Y, 440, 1400)
        )
    end
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input == dragging) then
        local delta = input.Position - dragStart
        window.Position = UDim2.new(windowStart.X.Scale, windowStart.X.Offset + delta.X, windowStart.Y.Scale, windowStart.Y.Offset + delta.Y)
    end
end)
connections[#connections + 1] = UserInputService.InputEnded:Connect(function(input)
    if input == dragging then dragging = nil end
    if input == resizing then resizing = nil end
end)
gui.Destroying:Connect(function()
    for _, connection in ipairs(connections) do connection:Disconnect() end
end)

local function confirmedFailure(target, reason, now)
    local record = verifications[target.UserId]
    if not record or record.target ~= target or record.reason ~= reason then
        record = { target = target, reason = reason, count = 1, checkedAt = now }
        verifications[target.UserId] = record
    elseif record.count < 3 and now - record.checkedAt >= 5 then
        record.count += 1
        record.checkedAt = now
    end
    return record.count >= 3
end

task.spawn(function()
    while gui.Parent do
        local honeycombs = workspace:FindFirstChild("Honeycombs")
        local candidate, candidateIndex
        local oldestAttempt = math.huge
        local failures = {}
        local now = os.clock()
        for index = 1, 6 do
            local target = render(index, honeycombs)
            if autoEnabled and target then
                failures[target.UserId] = { target = target, index = index, reason = "Hive" .. index }
            end
        end
        local claimed = readClaimedPlayers()
        for _, target in ipairs(Players:GetPlayers()) do
            local id = target.UserId
            if not claimed or claimed[string.lower(target.Name)] or string.lower(target.Name) == protectedName then
                unclaimedSince[id] = nil
            else
                unclaimedSince[id] = unclaimedSince[id] or now
                if autoEnabled and now - unclaimedSince[id] >= unclaimedTimeout then
                    failures[id] = { target = target, reason = "No hive" }
                end
            end
        end
        for id in pairs(verifications) do
            if not failures[id] then verifications[id] = nil end
        end
        for id, failure in pairs(failures) do
            local attempted = lastAttempt[id] or -math.huge
            if now - attempted >= 15 and confirmedFailure(failure.target, failure.reason, now)
                and attempted < oldestAttempt then
                candidate, candidateIndex, oldestAttempt = failure.target, failure.index, attempted
            end
        end
        if autoEnabled and candidate and not sending and os.clock() >= nextSendAt then
            -- Re-read the hive immediately before sending, including its owner.
            local current = candidate
            if candidateIndex then
                current = render(candidateIndex, workspace:FindFirstChild("Honeycombs"))
            end
            if current == candidate then
                lastAttempt[candidate.UserId] = os.clock()
                verifications[candidate.UserId] = nil
                sendCommand(candidateIndex, "kick", candidate.UserId, not candidateIndex and candidate or nil)
            end
        end
        task.wait(0.5)
    end
end)

