-- Run on the client after joining the game.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
assert(player, "HiveScanner must run on the client")

local requirements = { TadpoleBee = 5, BuoyantBee = 5 }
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
local sizeConstraint = create("UISizeConstraint", { MinSize = Vector2.new(300, 390), MaxSize = Vector2.new(2400, 1400) }, window)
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
    Position = UDim2.fromOffset(10, 40), Size = UDim2.new(1, -20, 1, -86),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
    CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
    ScrollingDirection = Enum.ScrollingDirection.X,
}, window)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, scroll)

local status = label(window, "", UDim2.new(0, 10, 1, -38), UDim2.new(1, -40, 0, 28), colors.muted)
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
        sizeConstraint.MinSize = Vector2.new(300, 390)
        window.Size = expandedSize
    end
    scroll.Visible = not minimized
    status.Visible = not minimized
    resizeHandle.Visible = not minimized
    minimize.Text = minimized and "+" or "−"
end)

local columns = {}
local actionButtons = {}
for index = 1, 6 do
    local panel = create("Frame", {
        Name = "Hive" .. index, LayoutOrder = index,
        Size = UDim2.new(1 / 6, -7, 1, -8), BackgroundColor3 = colors.panel,
        BorderSizePixel = 0,
    }, scroll)
    create("UISizeConstraint", { MinSize = Vector2.new(170, 0) }, panel)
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

local sending = false
local function sendCommand(index, command)
    if sending then return end
    local honeycombs = workspace:FindFirstChild("Honeycombs")
    local hive = honeycombs and honeycombs:FindFirstChild("Hive" .. index)
    local name = hive and ownerName(hive)
    local target = name and Players:FindFirstChild(name)
    if not target or not target:IsA("Player") then
        status.Text = "Player unavailable"
        status.TextColor3 = colors.fail
        return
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
    task.wait(1)
    sending = false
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
    local ready = name ~= nil and cells ~= nil and unknown == 0 and #cells:GetChildren() > 0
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
end

local connections = {}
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
            math.clamp(sizeStart.Y + delta.Y, 390, 1400)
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

task.spawn(function()
    while gui.Parent do
        local honeycombs = workspace:FindFirstChild("Honeycombs")
        for index = 1, 6 do render(index, honeycombs) end
        task.wait(1)
    end
end)

