local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Window = WindUI:CreateWindow({
    Title = "Quality x",
    Icon = "door-open",
    Author = "by .ftgs and .ftgs",
})

Window:EditOpenButton({
    Title = "Open quality​",
    Icon = "monitor",
    CornerRadius = UDim.new(0,16),
    StrokeThickness = 2,
    Color = ColorSequence.new(Color3.fromHex("FF0F7B"), Color3.fromHex("F89B29")),
    OnlyMobile = false,
    Enabled = true,
    Draggable = true,
})

local Tab = Window:Tab({Title = "Combat", Icon = "swords"})

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

if not LocalPlayer.Character then
    LocalPlayer.CharacterAdded:Wait()
end
local MyHead = LocalPlayer.Character:WaitForChild("Head")

local FOVRadius = 150
local FOVEnabled = true
local FOVLines = {}
local sides = 20

for i = 1, sides do
    local line = Drawing.new("Line")
    line.Color = Color3.fromRGB(255,255,255)
    line.Thickness = 2
    line.Visible = FOVEnabled
    table.insert(FOVLines, line)
end

local targetLine = Drawing.new("Line")
targetLine.Color = Color3.fromRGB(255,0,0)
targetLine.Thickness = 2
targetLine.Visible = FOVEnabled

Tab:Toggle({
    Title = "Show FOV",
    Default = true,
    Callback = function(state)
        FOVEnabled = state
        for _, line in pairs(FOVLines) do
            line.Visible = state
        end
        targetLine.Visible = state
    end
})

local slider = Tab:Slider({
    Title = "FOV Size",
    Step = 1,
    Value = {Min = 50, Max = 1000, Default = FOVRadius},
    Callback = function(value)
        FOVRadius = tonumber(value) or 150
    end
})
slider.Callback(FOVRadius)

local SilentAimEnabled = true
local CurrentTarget
local head, aimPos

local GunNames = {
    "P226","MP5","M24","Draco","Glock","Sawnoff","Uzi","G3","C9",
    "Hunting Rifle","Anaconda","AK47","Remington","Double Barrel"
}
local GunLookup = {}
for _, name in pairs(GunNames) do
    GunLookup[name] = true
end

local function GetClosestTargetInFOV()
    local closest
    local shortest = math.huge
    local center = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("Head") then
            local screenPos, onScreen = Camera:WorldToViewportPoint(player.Character.Head.Position)
            if onScreen then
                local dist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                if dist <= FOVRadius and dist < shortest then
                    shortest = dist
                    closest = player
                end
            end
        end
    end
    return closest
end

local function IsHoldingAllowedGun(args)
    local ok, weapon = pcall(function() return args[3] end)
    if not ok then return false end
    if typeof(weapon) == "Instance" and GunLookup[weapon.Name] then
        return true
    end
    for _, child in pairs(LocalPlayer.Character:GetChildren()) do
        if (child:IsA("Tool") or child:IsA("Model")) and GunLookup[child.Name] then
            return true
        end
    end
    return false
end

local send = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Send")
local oldFire
oldFire = hookfunction(send.FireServer, function(self, ...)
    local args = {...}
    if SilentAimEnabled and IsHoldingAllowedGun(args) then
        CurrentTarget = GetClosestTargetInFOV()
        if CurrentTarget and CurrentTarget.Character and CurrentTarget.Character:FindFirstChild("Head") then
            head = CurrentTarget.Character.Head
            aimPos = head.Position
            args[4] = CFrame.new(math.huge, math.huge, math.huge)
            args[5] = {[1]={[1]={["Instance"]=head,["Position"]=aimPos}}}
        end
    end
    return oldFire(self, unpack(args))
end)

RunService.RenderStepped:Connect(function()
    if not FOVEnabled then return end
    local center = Camera.ViewportSize / 2
    local points = {}
    for i = 0, sides-1 do
        local angle = math.rad(i * (360 / sides))
        local x = center.X + FOVRadius * math.cos(angle)
        local y = center.Y + FOVRadius * math.sin(angle)
        table.insert(points, Vector2.new(x,y))
    end
    for i = 1, sides do
        local nextIndex = i % sides + 1
        FOVLines[i].From = points[i]
        FOVLines[i].To = points[nextIndex]
    end

    local target = GetClosestTargetInFOV()
    if target and target.Character and target.Character:FindFirstChild("Head") then
        local targetHead = target.Character.Head
        local myScreen = Camera:WorldToViewportPoint(MyHead.Position)
        local targetScreen = Camera:WorldToViewportPoint(targetHead.Position)
        targetLine.From = Vector2.new(myScreen.X, myScreen.Y)
        targetLine.To = Vector2.new(targetScreen.X, targetScreen.Y)
        targetLine.Visible = true
    else
        targetLine.Visible = false
    end
end)
