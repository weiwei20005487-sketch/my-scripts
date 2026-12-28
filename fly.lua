local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer

local TOGGLE_KEY = Enum.KeyCode.T
local UNLOAD_KEY = Enum.KeyCode.End
local FILL_COLOR = Color3.fromRGB(255, 50, 50)
local OUTLINE_COLOR = Color3.fromRGB(255, 255, 255)
local TEXT_COLOR = Color3.fromRGB(255, 255, 255)
local FILL_TRANSPARENCY = 0.5
local OUTLINE_TRANSPARENCY = 0

local isEnabled = false
local isUnloaded = false
local espData = {}
local connections = {}

local function applyESP(player)
	if player == localPlayer or isUnloaded then return end

	local function onCharacterAdded(character)
		if isUnloaded then return end
		if espData[player] then
			if espData[player].highlight then espData[player].highlight:Destroy() end
			if espData[player].billboard then espData[player].billboard:Destroy() end
		end

		local head = character:WaitForChild("Head", 10)
		local rootPart = character:WaitForChild("HumanoidRootPart", 10)
		if not head or not rootPart or isUnloaded then return end

		local highlight = Instance.new("Highlight")
		highlight.Name = "PlayerHighlight"
		highlight.FillColor = FILL_COLOR
		highlight.OutlineColor = OUTLINE_COLOR
		highlight.FillTransparency = FILL_TRANSPARENCY
		highlight.OutlineTransparency = OUTLINE_TRANSPARENCY
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Enabled = isEnabled
		highlight.Adornee = character
		highlight.Parent = character

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "PlayerESPInfo"
		billboard.Adornee = head
		billboard.Size = UDim2.new(0, 200, 0, 50)
		billboard.StudsOffset = Vector3.new(0, 2.5, 0)
		billboard.AlwaysOnTop = true
		billboard.Enabled = isEnabled
		billboard.Parent = head

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.TextColor3 = TEXT_COLOR
		label.TextStrokeTransparency = 0
		label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		label.Font = Enum.Font.SourceSansBold
		label.TextSize = 14
		label.Text = player.DisplayName .. " (@" .. player.Name .. ")\n[0m]"
		label.Parent = billboard

		espData[player] = {
			highlight = highlight,
			billboard = billboard,
			label = label,
			rootPart = rootPart
		}
	end

	if player.Character then
		task.spawn(onCharacterAdded, player.Character)
	end
	local charConn = player.CharacterAdded:Connect(onCharacterAdded)
	table.insert(connections, charConn)
end

local function toggleESP()
	isEnabled = not isEnabled
	for _, data in pairs(espData) do
		if data.highlight then data.highlight.Enabled = isEnabled end
		if data.billboard then data.billboard.Enabled = isEnabled end
	end
end

local function unloadESP()
	isUnloaded = true
	isEnabled = false
	for _, conn in ipairs(connections) do
		if conn then conn:Disconnect() end
	end
	table.clear(connections)

	for player, data in pairs(espData) do
		if data.highlight then data.highlight:Destroy() end
		if data.billboard then data.billboard:Destroy() end
	end
	table.clear(espData)
end

table.insert(connections, UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or isUnloaded then return end
	if input.KeyCode == TOGGLE_KEY then
		toggleESP()
	elseif input.KeyCode == UNLOAD_KEY then
		unloadESP()
	end
end))

table.insert(connections, RunService.RenderStepped:Connect(function()
	if not isEnabled or isUnloaded then return end
	local myChar = localPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	if not myRoot then return end

	for player, data in pairs(espData) do
		if data.rootPart and data.rootPart.Parent and data.label then
			local distance = math.floor((myRoot.Position - data.rootPart.Position).Magnitude)
			data.label.Text = player.DisplayName .. " (@" .. player.Name .. ")\n[" .. distance .. "m]"
		end
	end
end))

for _, player in ipairs(Players:GetPlayers()) do
	applyESP(player)
end

table.insert(connections, Players.PlayerAdded:Connect(applyESP))

table.insert(connections, Players.PlayerRemoving:Connect(function(player)
	if espData[player] then
		if espData[player].highlight then espData[player].highlight:Destroy() end
		if espData[player].billboard then espData[player].billboard:Destroy() end
		espData[player] = nil
	end
end))
