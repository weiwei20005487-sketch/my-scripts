local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local localPlayer = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- ================= 預設按鍵、主題與透視顏色 =================
local keybinds = {
	ToggleESP = Enum.KeyCode.T,
	ToggleFly = Enum.KeyCode.F,
	FlyBoost = Enum.KeyCode.LeftShift,
	ToggleNoclip = Enum.KeyCode.H,
	ToggleLock = Enum.KeyCode.C,
	ToggleUI = Enum.KeyCode.F2,
	Unload = Enum.KeyCode.End,
}
local listeningAction = nil

local uiThemes = {
	{
		name = "深灰經典",
		bg = Color3.fromRGB(24, 24, 26),
		header = Color3.fromRGB(38, 38, 42),
		subBg = Color3.fromRGB(35, 35, 38),
		btn = Color3.fromRGB(55, 55, 58),
		tabInactive = Color3.fromRGB(48, 48, 52),
		accent = Color3.fromRGB(45, 105, 175),
		border = Color3.fromRGB(60, 60, 65),
	},
	{
		name = "暗夜藍",
		bg = Color3.fromRGB(16, 22, 34),
		header = Color3.fromRGB(24, 35, 54),
		subBg = Color3.fromRGB(21, 30, 46),
		btn = Color3.fromRGB(34, 48, 72),
		tabInactive = Color3.fromRGB(28, 40, 62),
		accent = Color3.fromRGB(52, 125, 215),
		border = Color3.fromRGB(48, 72, 110),
	},
	{
		name = "墨綠",
		bg = Color3.fromRGB(16, 26, 20),
		header = Color3.fromRGB(24, 42, 32),
		subBg = Color3.fromRGB(21, 36, 27),
		btn = Color3.fromRGB(34, 58, 44),
		tabInactive = Color3.fromRGB(28, 48, 36),
		accent = Color3.fromRGB(45, 145, 85),
		border = Color3.fromRGB(46, 82, 60),
	},
	{
		name = "暗紫",
		bg = Color3.fromRGB(24, 18, 32),
		header = Color3.fromRGB(38, 28, 52),
		subBg = Color3.fromRGB(33, 24, 45),
		btn = Color3.fromRGB(52, 38, 70),
		tabInactive = Color3.fromRGB(44, 32, 60),
		accent = Color3.fromRGB(125, 75, 195),
		border = Color3.fromRGB(72, 52, 98),
	},
	{
		name = "冰晶藍",
		bg = Color3.fromRGB(15, 26, 32),
		header = Color3.fromRGB(22, 42, 52),
		subBg = Color3.fromRGB(19, 36, 45),
		btn = Color3.fromRGB(30, 58, 72),
		tabInactive = Color3.fromRGB(26, 48, 60),
		accent = Color3.fromRGB(50, 175, 215),
		border = Color3.fromRGB(45, 92, 115),
	},
}
local currentThemeIndex = 1

local espColorPresets = {
	{ name = "紅色", short = "紅", color = Color3.fromRGB(255, 50, 50) },
	{ name = "綠色", short = "綠", color = Color3.fromRGB(50, 220, 80) },
	{ name = "藍色", short = "藍", color = Color3.fromRGB(50, 150, 255) },
	{ name = "黑色", short = "黑", color = Color3.fromRGB(20, 20, 20) },
	{ name = "白色", short = "白", color = Color3.fromRGB(255, 255, 255) },
}
local currentColorIndex = 1
local playerColorIndex = {}

local FILL_COLOR = espColorPresets[currentColorIndex].color
local OUTLINE_COLOR = Color3.fromRGB(255, 255, 255)
local TEXT_COLOR = Color3.fromRGB(255, 255, 255)
local FILL_TRANSPARENCY = 0.5
local OUTLINE_TRANSPARENCY = 0

local state = {
	isEnabled = true,
	showHealth = false,
	autoHideNewPlayers = true,
	isInfiniteJump = false,
	isUnloaded = false,
	isFlying = false,
	flySpeed = 80,
	defaultWalkSpeed = 16,
	defaultJumpPower = 50,
	defaultUseJumpPower = true,
	isWalkSpeedEnabled = false,
	customWalkSpeed = 16,
	isJumpPowerEnabled = false,
	customJumpPower = 50,
	isNoclip = false,
	isInvisible = false,
	UNDERGROUND_OFFSET = 1000,
	isLockedOn = false,
	lockedTarget = nil,
	LOCK_MAX_RADIUS = 300,
	spectatingPlayer = nil,
}

do
	local initHum = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
	if initHum then
		if initHum.WalkSpeed > 0 then
			state.defaultWalkSpeed = initHum.WalkSpeed
		end
		state.defaultUseJumpPower = initHum.UseJumpPower
		if initHum.JumpPower > 0 then
			state.defaultJumpPower = initHum.JumpPower
		end
	end
	state.customWalkSpeed = state.defaultWalkSpeed
	state.customJumpPower = state.defaultJumpPower
end

local espData = {}
local hiddenPlayers = {}
local connections = {}
local flyAttachment, flyLinearVel, flyAlignOri

-- 取得 UI 父容器
local guiParent = nil
if gethui then
	local ok, res = pcall(gethui)
	if ok and res then guiParent = res end
end
if not guiParent then
	local ok = pcall(function() local _ = CoreGui.Name end)
	if ok then guiParent = CoreGui end
end
if not guiParent then
	guiParent = localPlayer:WaitForChild("PlayerGui")
end

if guiParent:FindFirstChild("ESPFilterGUI") then
	guiParent.ESPFilterGUI:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ESPFilterGUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = guiParent

-- 追蹤可隨主題變色的元件
local themedElements = {
	frames = {},
	headers = {},
	subLabels = {},
	neutralButtons = {},
	accentButtons = {},
}

local function makeLabel(parent, size, pos, bg, text, textSize, alignX, themeRole)
	local lbl = Instance.new("TextLabel")
	lbl.Size = size
	lbl.Position = pos
	lbl.BackgroundColor3 = bg or uiThemes[currentThemeIndex].subBg
	lbl.BackgroundTransparency = bg and 0 or 1
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.Font = Enum.Font.SourceSansBold
	lbl.TextSize = textSize or 13
	lbl.TextXAlignment = alignX or Enum.TextXAlignment.Center
	lbl.Text = text or ""
	lbl.Parent = parent
	if themeRole == "header" then
		table.insert(themedElements.headers, lbl)
	elseif themeRole == "sub" then
		table.insert(themedElements.subLabels, lbl)
	end
	return lbl
end

local function makeButton(parent, size, pos, bg, text, textSize, themeRole)
	local btn = Instance.new("TextButton")
	btn.Size = size
	btn.Position = pos
	btn.BackgroundColor3 = bg or uiThemes[currentThemeIndex].btn
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.SourceSansBold
	btn.TextSize = textSize or 13
	btn.Text = text or ""
	btn.Parent = parent
	if themeRole == "neutral" then
		table.insert(themedElements.neutralButtons, btn)
	elseif themeRole == "accent" then
		table.insert(themedElements.accentButtons, btn)
	end
	return btn
end

-- ================= 面板 1：透視名單、單獨顏色、觀戰與傳送 =================
local PANEL_HEIGHT = 516

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 310, 0, PANEL_HEIGHT)
mainFrame.Position = UDim2.new(1, -325, 0.5, -PANEL_HEIGHT / 2)
mainFrame.BackgroundColor3 = uiThemes[1].bg
mainFrame.BorderSizePixel = 1
mainFrame.BorderColor3 = uiThemes[1].border
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui
table.insert(themedElements.frames, mainFrame)

local titleLabel = makeLabel(mainFrame, UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 0), uiThemes[1].header, "透視名單 (" .. keybinds.ToggleESP.Name .. ":開關 / " .. keybinds.ToggleUI.Name .. ":收起)", 13, nil, "header")
local btnShowAll = makeButton(mainFrame, UDim2.new(0.5, -7, 0, 24), UDim2.new(0, 5, 0, 34), Color3.fromRGB(40, 115, 60), "全部顯示", 13)
local btnHideAll = makeButton(mainFrame, UDim2.new(0.5, -7, 0, 24), UDim2.new(0.5, 2, 0, 34), Color3.fromRGB(130, 40, 40), "全部隱藏", 13)

local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Size = UDim2.new(1, -10, 1, -66)
scrollFrame.Position = UDim2.new(0, 5, 0, 62)
scrollFrame.BackgroundTransparency = 1
scrollFrame.ScrollBarThickness = 4
scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
scrollFrame.Parent = mainFrame

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 4)
listLayout.Parent = scrollFrame

-- ================= 面板 2：雙分頁控制面板 =================
local controlFrame = Instance.new("Frame")
controlFrame.Size = UDim2.new(0, 220, 0, PANEL_HEIGHT)
controlFrame.Position = UDim2.new(1, -555, 0.5, -PANEL_HEIGHT / 2)
controlFrame.BackgroundColor3 = uiThemes[1].bg
controlFrame.BorderSizePixel = 1
controlFrame.BorderColor3 = uiThemes[1].border
controlFrame.Active = true
controlFrame.Draggable = true
controlFrame.Parent = screenGui
table.insert(themedElements.frames, controlFrame)

makeLabel(controlFrame, UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 0), uiThemes[1].header, "功能與按鍵控制", 14, nil, "header")

local btnTabPage1 = makeButton(controlFrame, UDim2.new(0.5, -10, 0, 24), UDim2.new(0, 8, 0, 34), uiThemes[1].accent, "常用控制", 13)
local btnTabPage2 = makeButton(controlFrame, UDim2.new(0.5, -10, 0, 24), UDim2.new(0.5, 2, 0, 34), uiThemes[1].tabInactive, "設定 / 改鍵", 13)
btnTabPage2.TextColor3 = Color3.fromRGB(200, 200, 200)

local page1Frame = Instance.new("Frame")
page1Frame.Size = UDim2.new(1, 0, 1, -62)
page1Frame.Position = UDim2.new(0, 0, 0, 62)
page1Frame.BackgroundTransparency = 1
page1Frame.Visible = true
page1Frame.Parent = controlFrame

local page2Frame = Instance.new("Frame")
page2Frame.Size = UDim2.new(1, 0, 1, -62)
page2Frame.Position = UDim2.new(0, 0, 0, 62)
page2Frame.BackgroundTransparency = 1
page2Frame.Visible = false
page2Frame.Parent = controlFrame

local function updateTabColors()
	local th = uiThemes[currentThemeIndex]
	local isP1 = page1Frame.Visible
	btnTabPage1.BackgroundColor3 = isP1 and th.accent or th.tabInactive
	btnTabPage1.TextColor3 = isP1 and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 200, 200)
	btnTabPage2.BackgroundColor3 = (not isP1) and th.accent or th.tabInactive
	btnTabPage2.TextColor3 = (not isP1) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 200, 200)
end

local function switchPage(pageNum)
	page1Frame.Visible = (pageNum == 1)
	page2Frame.Visible = (pageNum ~= 1)
	updateTabColors()
end

btnTabPage1.MouseButton1Click:Connect(function() switchPage(1) end)
btnTabPage2.MouseButton1Click:Connect(function() switchPage(2) end)

-- ==================== [第 1 頁] 常用控制元件 ====================
local ui = {}
ui.btnFlyToggle = makeButton(page1Frame, UDim2.new(1, -16, 0, 26), UDim2.new(0, 8, 0, 2), Color3.fromRGB(130, 40, 40), "飛行: 關閉 (" .. keybinds.ToggleFly.Name .. ")", 13)
ui.lblSpeed = makeLabel(page1Frame, UDim2.new(1, -16, 0, 22), UDim2.new(0, 8, 0, 31), uiThemes[1].subBg, "飛行速度: " .. state.flySpeed .. " (按住" .. keybinds.FlyBoost.Name .. " 2x)", 12, nil, "sub")

local function buildAdjustRow(parent, yPos, deltas, fontSize, onStep)
	local gap = 3
	local w = (204 - gap * (#deltas - 1)) / #deltas
	for i, delta in ipairs(deltas) do
		local txt = (delta > 0 and "+" or "") .. tostring(delta)
local btn = makeButton(parent, UDim2.new(0, w, 0, 23), UDim2.new(0, 8 + (i - 1) * (w + gap), 0, yPos), uiThemes[1].btn, txt, fontSize, "neutral")
btn.MouseButton1Click:Connect(function() onStep(delta) end)
end
end
buildAdjustRow(page1Frame, 56, { -100, -30, -10, 10, 30, 100 }, 11, function(delta)
state.flySpeed = math.max(10, state.flySpeed + delta)
ui.lblSpeed.Text = "飛行速度: " .. state.flySpeed .. " (按住" .. keybinds.FlyBoost.Name .. " 2x)"
end)
ui.btnWalkToggle = makeButton(page1Frame, UDim2.new(1, -64, 0, 26), UDim2.new(0, 8, 0, 86), Color3.fromRGB(130, 40, 40), "地面跑速: 關閉 (" .. state.customWalkSpeed .. ")", 13)
ui.btnWalkReset = makeButton(page1Frame, UDim2.new(0, 44, 0, 26), UDim2.new(1, -52, 0, 86), Color3.fromRGB(80, 60, 45), "重置", 12)
ui.btnJumpToggle = makeButton(page1Frame, UDim2.new(1, -64, 0, 26), UDim2.new(0, 8, 0, 145), Color3.fromRGB(130, 40, 40), "跳躍力: 關閉 (" .. state.customJumpPower .. ")", 13)
ui.btnJumpReset = makeButton(page1Frame, UDim2.new(0, 44, 0, 26), UDim2.new(1, -52, 0, 145), Color3.fromRGB(80, 60, 45), "重置", 12)
ui.btnInfJumpToggle = makeButton(page1Frame, UDim2.new(1, -16, 0, 27), UDim2.new(0, 8, 0, 205), Color3.fromRGB(130, 40, 40), "無限跳躍: 關閉", 13)
ui.btnNoclipToggle = makeButton(page1Frame, UDim2.new(1, -16, 0, 27), UDim2.new(0, 8, 0, 237), Color3.fromRGB(130, 40, 40), "穿牆: 關閉 (" .. keybinds.ToggleNoclip.Name .. ")", 13)
ui.btnInvisToggle = makeButton(page1Frame, UDim2.new(1, -16, 0, 27), UDim2.new(0, 8, 0, 269), Color3.fromRGB(130, 40, 40), "隱身 (地下偏移): 關閉", 13)
ui.btnLockToggle = makeButton(page1Frame, UDim2.new(1, -16, 0, 27), UDim2.new(0, 8, 0, 301), Color3.fromRGB(130, 40, 40), "鎖定視角: 關閉 (" .. keybinds.ToggleLock.Name .. ")", 13)
ui.btnHealthToggle = makeButton(page1Frame, UDim2.new(1, -16, 0, 27), UDim2.new(0, 8, 0, 333), Color3.fromRGB(130, 40, 40), "顯示血量: 關閉", 13)
ui.btnInfJumpToggle.MouseButton1Click:Connect(function()
state.isInfiniteJump = not state.isInfiniteJump
ui.btnInfJumpToggle.BackgroundColor3 = state.isInfiniteJump and Color3.fromRGB(40, 115, 60) or Color3.fromRGB(130, 40, 40)
ui.btnInfJumpToggle.Text = state.isInfiniteJump and "無限跳躍: 開啟" or "無限跳躍: 關閉"
end)
ui.btnHealthToggle.MouseButton1Click:Connect(function()
state.showHealth = not state.showHealth
ui.btnHealthToggle.BackgroundColor3 = state.showHealth and Color3.fromRGB(40, 115, 60) or Color3.fromRGB(130, 40, 40)
ui.btnHealthToggle.Text = state.showHealth and "顯示血量: 開啟" or "顯示血量: 關閉"
end)
-- ==================== [第 2 頁] 設定與改鍵元件 ====================
ui.btnThemeToggle = makeButton(page2Frame, UDim2.new(1, -16, 0, 28), UDim2.new(0, 8, 0, 4), uiThemes[1].accent, "介面主題: " .. uiThemes[1].name, 13, "accent")
ui.btnAutoHideToggle = makeButton(page2Frame, UDim2.new(1, -16, 0, 28), UDim2.new(0, 8, 0, 38), Color3.fromRGB(40, 115, 60), "新玩家自動隱藏: 開啟", 13)
ui.btnAutoHideToggle.MouseButton1Click:Connect(function()
state.autoHideNewPlayers = not state.autoHideNewPlayers
ui.btnAutoHideToggle.BackgroundColor3 = state.autoHideNewPlayers and Color3.fromRGB(40, 115, 60) or Color3.fromRGB(130, 40, 40)
ui.btnAutoHideToggle.Text = state.autoHideNewPlayers and "新玩家自動隱藏: 開啟" or "新玩家自動隱藏: 關閉"
end)
local function getPlayerColorPreset(player)
local idx = playerColorIndex[player.UserId] or currentColorIndex
return espColorPresets[idx], idx
end
ui.btnEspColor = makeButton(page2Frame, UDim2.new(1, -16, 0, 28), UDim2.new(0, 8, 0, 72), espColorPresets[currentColorIndex].color, "全體透視顏色: " .. espColorPresets[currentColorIndex].name, 13)
ui.btnEspColor.TextStrokeTransparency = 0.5
local bindHeader = makeLabel(page2Frame, UDim2.new(1, -16, 0, 22), UDim2.new(0, 8, 0, 108), uiThemes[1].subBg, "按鍵綁定 (點擊右側按鈕修改)", 13, nil, "sub")
bindHeader.TextColor3 = Color3.fromRGB(200, 200, 200)
local keybindButtons = {}
local function updateKeybindLabels()
local th = uiThemes[currentThemeIndex]
titleLabel.Text = "透視名單 (" .. keybinds.ToggleESP.Name .. ":開關 / " .. keybinds.ToggleUI.Name .. ":收起)"
ui.btnFlyToggle.Text = (state.isFlying and "飛行: 開啟 (" or "飛行: 關閉 (") .. keybinds.ToggleFly.Name .. ")"
ui.lblSpeed.Text = "飛行速度: " .. state.flySpeed .. " (按住" .. keybinds.FlyBoost.Name .. " 2x)"
ui.btnNoclipToggle.Text = (state.isNoclip and "穿牆: 開啟 (" or "穿牆: 關閉 (") .. keybinds.ToggleNoclip.Name .. ")"
if state.isLockedOn and state.lockedTarget then
ui.btnLockToggle.Text = "鎖定: " .. state.lockedTarget.DisplayName .. " (" .. keybinds.ToggleLock.Name .. ")"
else
ui.btnLockToggle.Text = "鎖定視角: 關閉 (" .. keybinds.ToggleLock.Name .. ")"
end
for action, btn in pairs(keybindButtons) do
if listeningAction == action then
btn.Text = "請按任意鍵..."
btn.BackgroundColor3 = Color3.fromRGB(180, 120, 30)
else
btn.Text = keybinds[action].Name
btn.BackgroundColor3 = th.btn
end
end
end
do
local bindConfigs = {
{ action = "ToggleESP", label = "透視開關" },
{ action = "ToggleFly", label = "飛行開關" },
{ action = "FlyBoost", label = "飛行2x加速" },
{ action = "ToggleNoclip", label = "穿牆開關" },
{ action = "ToggleLock", label = "鎖定視角" },
{ action = "ToggleUI", label = "收起介面" },
{ action = "Unload", label = "卸載介面" },
}
for i, cfg in ipairs(bindConfigs) do
local rowY = 136 + (i - 1) * 28
local lbl = makeLabel(page2Frame, UDim2.new(0.55, -10, 0, 24), UDim2.new(0, 8, 0, rowY), nil, "  " .. cfg.label, 13, Enum.TextXAlignment.Left)
lbl.TextColor3 = Color3.fromRGB(235, 235, 235)
local btn = makeButton(page2Frame, UDim2.new(0.45, -10, 0, 24), UDim2.new(0.55, 2, 0, rowY), uiThemes[1].btn, keybinds[cfg.action].Name, 13, "neutral")
keybindButtons[cfg.action] = btn
btn.MouseButton1Click:Connect(function()
listeningAction = (listeningAction == cfg.action) and nil or cfg.action
updateKeybindLabels()
end)
end
end
local clickTpHint = makeLabel(page2Frame, UDim2.new(1, -16, 0, 24), UDim2.new(0, 8, 0, 336), uiThemes[1].subBg, "按住 [Ctrl + 滑鼠左鍵] 可點擊傳送", 12, nil, "sub")
clickTpHint.TextColor3 = Color3.fromRGB(165, 165, 170)
-- ================= 主題配色套用邏輯 =================
local refreshPlayerList
local function applyUITheme()
local th = uiThemes[currentThemeIndex]
ui.btnThemeToggle.Text = "介面主題: " .. th.name
for _, f in ipairs(themedElements.frames) do
f.BackgroundColor3 = th.bg
f.BorderColor3 = th.border
end
for _, h in ipairs(themedElements.headers) do
h.BackgroundColor3 = th.header
end
for _, s in ipairs(themedElements.subLabels) do
s.BackgroundColor3 = th.subBg
end
for _, b in ipairs(themedElements.neutralButtons) do
b.BackgroundColor3 = th.btn
end
for _, a in ipairs(themedElements.accentButtons) do
a.BackgroundColor3 = th.accent
end
updateTabColors()
updateKeybindLabels()
if refreshPlayerList then refreshPlayerList() end
end
ui.btnThemeToggle.MouseButton1Click:Connect(function()
currentThemeIndex = (currentThemeIndex % #uiThemes) + 1
applyUITheme()
end)
-- ================= 地面跑速與跳躍力邏輯 =================
local function applyWalkSpeed()
local char = localPlayer.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
if hum then
hum.WalkSpeed = state.isWalkSpeedEnabled and state.customWalkSpeed or state.defaultWalkSpeed
end
end
local function updateWalkUI()
ui.btnWalkToggle.BackgroundColor3 = state.isWalkSpeedEnabled and Color3.fromRGB(40, 115, 60) or Color3.fromRGB(130, 40, 40)
ui.btnWalkToggle.Text = (state.isWalkSpeedEnabled and "地面跑速: 開啟 (" or "地面跑速: 關閉 (") .. state.customWalkSpeed .. ")"
applyWalkSpeed()
end
ui.btnWalkToggle.MouseButton1Click:Connect(function()
state.isWalkSpeedEnabled = not state.isWalkSpeedEnabled
updateWalkUI()
end)
buildAdjustRow(page1Frame, 115, { -10, -5, -1, 1, 5, 10 }, 12, function(delta)
state.customWalkSpeed = math.max(0, state.customWalkSpeed + delta)
updateWalkUI()
end)
ui.btnWalkReset.MouseButton1Click:Connect(function()
state.customWalkSpeed = state.defaultWalkSpeed
updateWalkUI()
end)
local function applyJumpPower()
local char = localPlayer.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
if hum then
if state.isJumpPowerEnabled then
hum.UseJumpPower = true
hum.JumpPower = state.customJumpPower
else
hum.UseJumpPower = state.defaultUseJumpPower
hum.JumpPower = state.defaultJumpPower
end
end
end
local function updateJumpUI()
ui.btnJumpToggle.BackgroundColor3 = state.isJumpPowerEnabled and Color3.fromRGB(40, 115, 60) or Color3.fromRGB(130, 40, 40)
ui.btnJumpToggle.Text = (state.isJumpPowerEnabled and "跳躍力: 開啟 (" or "跳躍力: 關閉 (") .. state.customJumpPower .. ")"
applyJumpPower()
end
ui.btnJumpToggle.MouseButton1Click:Connect(function()
state.isJumpPowerEnabled = not state.isJumpPowerEnabled
updateJumpUI()
end)
buildAdjustRow(page1Frame, 174, { -10, -5, -1, 1, 5, 10 }, 12, function(delta)
state.customJumpPower = math.max(0, state.customJumpPower + delta)
updateJumpUI()
end)
ui.btnJumpReset.MouseButton1Click:Connect(function()
state.customJumpPower = state.defaultJumpPower
updateJumpUI()
end)
-- ================= 穿牆、鎖定、飛行、隱身邏輯 =================
local function setNoclipState(val)
state.isNoclip = val
ui.btnNoclipToggle.BackgroundColor3 = state.isNoclip and Color3.fromRGB(40, 115, 60) or Color3.fromRGB(130, 40, 40)
updateKeybindLabels()
if not state.isNoclip then
local char = localPlayer.Character
if char then
for _, p in ipairs(char:GetDescendants()) do
if p:IsA("BasePart") and (p.Name == "HumanoidRootPart" or p.Name == "Torso" or p.Name == "UpperTorso" or p.Name == "LowerTorso" or p.Name == "Head") then
p.CanCollide = true
end
end
end
end
end
local function toggleNoclip()
setNoclipState(not state.isNoclip)
end
ui.btnNoclipToggle.MouseButton1Click:Connect(toggleNoclip)
local function getClosestPlayerToCursor()
local mousePos = UserInputService:GetMouseLocation()
local bestPlayer = nil
local shortestDist = state.LOCK_MAX_RADIUS
for _, player in ipairs(Players:GetPlayers()) do
if player ~= localPlayer and player.Character then
local hum = player.Character:FindFirstChildOfClass("Humanoid")
local targetPart = player.Character:FindFirstChild("HumanoidRootPart") or player.Character:FindFirstChild("Head")
if hum and hum.Health > 0 and targetPart then
local screenPos, onScreen = camera:WorldToViewportPoint(targetPart.Position)
if onScreen then
local dist = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
if dist < shortestDist then
shortestDist = dist
bestPlayer = player
end
end
end
end
end
return bestPlayer
end
local function stopLock()
state.isLockedOn = false
state.lockedTarget = nil
ui.btnLockToggle.BackgroundColor3 = Color3.fromRGB(130, 40, 40)
updateKeybindLabels()
end
local function toggleLock()
if state.isLockedOn then
stopLock()
else
local target = getClosestPlayerToCursor()
if target then
state.isLockedOn = true
state.lockedTarget = target
ui.btnLockToggle.BackgroundColor3 = Color3.fromRGB(40, 115, 60)
updateKeybindLabels()
else
ui.btnLockToggle.Text = "準心附近無目標!"
task.delay(0.8, function()
if not state.isUnloaded then updateKeybindLabels() end
end)
end
end
end
ui.btnLockToggle.MouseButton1Click:Connect(toggleLock)
local function cleanupFlyObjects()
if flyLinearVel then flyLinearVel:Destroy(); flyLinearVel = nil end
if flyAlignOri then flyAlignOri:Destroy(); flyAlignOri = nil end
if flyAttachment then flyAttachment:Destroy(); flyAttachment = nil end
end
local function ensureFlyConstraints(root)
if not flyAttachment or not flyAttachment.Parent then
cleanupFlyObjects()
flyAttachment = Instance.new("Attachment")
flyAttachment.Name = "FlyAttachment"
flyAttachment.Parent = root
flyLinearVel = Instance.new("LinearVelocity")
flyLinearVel.Name = "FlyLinearVelocity"
flyLinearVel.Attachment0 = flyAttachment
flyLinearVel.MaxForce = math.huge
flyLinearVel.VectorVelocity = Vector3.zero
flyLinearVel.Parent = root
flyAlignOri = Instance.new("AlignOrientation")
flyAlignOri.Name = "FlyAlignOrientation"
flyAlignOri.Attachment0 = flyAttachment
flyAlignOri.Mode = Enum.OrientationAlignmentMode.OneAttachment
flyAlignOri.MaxTorque = math.huge
flyAlignOri.Responsiveness = 50
flyAlignOri.Parent = root
end
end
local function stopFly()
state.isFlying = false
ui.btnFlyToggle.BackgroundColor3 = Color3.fromRGB(130, 40, 40)
updateKeybindLabels()
cleanupFlyObjects()
local char = localPlayer.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
if hum then hum.PlatformStand = false end
end
local function startFly()
local char = localPlayer.Character
local root = char and char:FindFirstChild("HumanoidRootPart")
local hum = char and char:FindFirstChildOfClass("Humanoid")
if not root or not hum then return end
cleanupFlyObjects()
state.isFlying = true
ui.btnFlyToggle.BackgroundColor3 = Color3.fromRGB(40, 115, 60)
updateKeybindLabels()
hum.PlatformStand = true
ensureFlyConstraints(root)
end
local function toggleFly()
if state.isFlying then stopFly() else startFly() end
end
ui.btnFlyToggle.MouseButton1Click:Connect(toggleFly)
local function setCharTransparency(char, trans)
for _, v in ipairs(char:GetDescendants()) do
if v:IsA("BasePart") and v.Name ~= "HumanoidRootPart" then
v.Transparency = trans
elseif v:IsA("Decal") then
v.Transparency = trans
end
end
end
local function toggleInvis()
local char = localPlayer.Character
local root = char and char:FindFirstChild("HumanoidRootPart")
local hum = char and char:FindFirstChildOfClass("Humanoid")
if not char or not root or not hum then return end
if not state.isInvisible then
state.isInvisible = true
ui.btnInvisToggle.Text = "隱身 (地下偏移): 開啟"
ui.btnInvisToggle.BackgroundColor3 = Color3.fromRGB(40, 115, 60)
root.CFrame = root.CFrame * CFrame.new(0, -state.UNDERGROUND_OFFSET, 0)
hum.CameraOffset = Vector3.new(0, state.UNDERGROUND_OFFSET, 0)
setCharTransparency(char, 0.5)
else
state.isInvisible = false
ui.btnInvisToggle.Text = "隱身 (地下偏移): 關閉"
ui.btnInvisToggle.BackgroundColor3 = Color3.fromRGB(130, 40, 40)
hum.CameraOffset = Vector3.new(0, 0, 0)
root.CFrame = root.CFrame * CFrame.new(0, state.UNDERGROUND_OFFSET, 0)
setCharTransparency(char, 0)
end
end
ui.btnInvisToggle.MouseButton1Click:Connect(toggleInvis)
-- ================= Ctrl + 左鍵點擊傳送邏輯 =================
local function clickTeleport()
local char = localPlayer.Character
local root = char and char:FindFirstChild("HumanoidRootPart")
if not root then return end
local mousePos = UserInputService:GetMouseLocation()
local unitRay = camera:ViewportPointToRay(mousePos.X, mousePos.Y)
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.FilterDescendantsInstances = { char }
local result = workspace:Raycast(unitRay.Origin, unitRay.Direction * 2500, rayParams)
if result then
local yOffset = state.isInvisible and -state.UNDERGROUND_OFFSET or 3
root.AssemblyLinearVelocity = Vector3.zero
root.CFrame = CFrame.new(result.Position + Vector3.new(0, yOffset, 0)) * (root.CFrame - root.CFrame.Position)
end
end
-- ================= 觀戰、傳送與透視名單 =================
local function stopSpectate()
state.spectatingPlayer = nil
local myChar = localPlayer.Character
local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
if myHum then
camera.CameraSubject = myHum
end
end
local function teleportToPlayer(targetPlayer)
local myChar = localPlayer.Character
local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
local targetChar = targetPlayer.Character
local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
if myRoot and targetRoot then
local yOffset = state.isInvisible and -state.UNDERGROUND_OFFSET or 3
myRoot.AssemblyLinearVelocity = Vector3.zero
myRoot.CFrame = targetRoot.CFrame * CFrame.new(0, yOffset, 3)
end
end
local function updateESPVisibility(player)
local data = espData[player]
if not data then return end
local show = state.isEnabled and not hiddenPlayers[player.UserId]
if data.highlight then data.highlight.Enabled = show end
if data.billboard then data.billboard.Enabled = show end
end
refreshPlayerList = function()
local th = uiThemes[currentThemeIndex]
for _, child in ipairs(scrollFrame:GetChildren()) do
if child:IsA("Frame") or child:IsA("TextButton") then
child:Destroy()
end
end
for _, player in ipairs(Players:GetPlayers()) do
if player ~= localPlayer then
local row = Instance.new("Frame")
row.Size = UDim2.new(1, -6, 0, 26)
row.BackgroundTransparency = 1
row.Parent = scrollFrame
local btnToggle = makeButton(row, UDim2.new(1, -135, 1, 0), UDim2.new(0, 0, 0, 0), nil, "", 13)
btnToggle.TextTruncate = Enum.TextTruncate.AtEnd
local btnColor = makeButton(row, UDim2.new(0, 41, 1, 0), UDim2.new(1, -131, 0, 0), nil, "", 12)
btnColor.TextStrokeTransparency = 0.4
local btnSpec = makeButton(row, UDim2.new(0, 41, 1, 0), UDim2.new(1, -86, 0, 0), nil, "", 12)
local btnTp = makeButton(row, UDim2.new(0, 41, 1, 0), UDim2.new(1, -41, 0, 0), th.accent, "傳送", 12)
local function updateBtnStyle()
local isHidden = hiddenPlayers[player.UserId]
btnToggle.BackgroundColor3 = isHidden and Color3.fromRGB(150, 45, 45) or Color3.fromRGB(45, 135, 65)
btnToggle.Text = (isHidden and "[隱藏] " or "[顯示] ") .. player.DisplayName
local preset = getPlayerColorPreset(player)
btnColor.BackgroundColor3 = preset.color
btnColor.Text = preset.short
local isSpec = (state.spectatingPlayer == player)
btnSpec.BackgroundColor3 = isSpec and Color3.fromRGB(210, 125, 30) or Color3.fromRGB(100, 70, 165)
btnSpec.Text = isSpec and "停止" or "觀戰"
end
updateBtnStyle()
btnToggle.MouseButton1Click:Connect(function()
hiddenPlayers[player.UserId] = not hiddenPlayers[player.UserId]
updateBtnStyle()
updateESPVisibility(player)
end)
btnColor.MouseButton1Click:Connect(function()
local _, currentIdx = getPlayerColorPreset(player)
local nextIdx = (currentIdx % #espColorPresets) + 1
playerColorIndex[player.UserId] = nextIdx
local preset = espColorPresets[nextIdx]
if espData[player] and espData[player].highlight then
espData[player].highlight.FillColor = preset.color
end
updateBtnStyle()
end)
btnSpec.MouseButton1Click:Connect(function()
if state.spectatingPlayer == player then
stopSpectate()
else
state.spectatingPlayer = player
end
refreshPlayerList()
end)
btnTp.MouseButton1Click:Connect(function()
teleportToPlayer(player)
end)
end
end
end
ui.btnEspColor.MouseButton1Click:Connect(function()
currentColorIndex = (currentColorIndex % #espColorPresets) + 1
local preset = espColorPresets[currentColorIndex]
FILL_COLOR = preset.color
ui.btnEspColor.BackgroundColor3 = preset.color
ui.btnEspColor.Text = "全體透視顏色: " .. preset.name
table.clear(playerColorIndex)
for _, data in pairs(espData) do
if data.highlight then
data.highlight.FillColor = FILL_COLOR
end
end
refreshPlayerList()
end)
btnShowAll.MouseButton1Click:Connect(function()
table.clear(hiddenPlayers)
for _, player in ipairs(Players:GetPlayers()) do
if player ~= localPlayer then
updateESPVisibility(player)
end
end
refreshPlayerList()
end)
btnHideAll.MouseButton1Click:Connect(function()
for _, player in ipairs(Players:GetPlayers()) do
if player ~= localPlayer then
hiddenPlayers[player.UserId] = true
updateESPVisibility(player)
end
end
refreshPlayerList()
end)
local function applyESP(player)
if player == localPlayer or state.isUnloaded then return end
local function onCharacterAdded(character)
if state.isUnloaded then return end
if character:FindFirstChild("PlayerHighlight") then character.PlayerHighlight:Destroy() end
local head = character:WaitForChild("Head", 10)
local rootPart = character:WaitForChild("HumanoidRootPart", 10)
local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
if not head or not rootPart or state.isUnloaded then return end
if head:FindFirstChild("PlayerESPInfo") then head.PlayerESPInfo:Destroy() end
local show = state.isEnabled and not hiddenPlayers[player.UserId]
local preset = getPlayerColorPreset(player)
local highlight = Instance.new("Highlight")
highlight.Name = "PlayerHighlight"
highlight.FillColor = preset.color
highlight.OutlineColor = OUTLINE_COLOR
highlight.FillTransparency = FILL_TRANSPARENCY
highlight.OutlineTransparency = OUTLINE_TRANSPARENCY
highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
highlight.Enabled = show
highlight.Adornee = character
highlight.Parent = character
local billboard = Instance.new("BillboardGui")
billboard.Name = "PlayerESPInfo"
billboard.Adornee = head
billboard.Size = UDim2.new(0, 220, 0, 50)
billboard.StudsOffset = Vector3.new(0, 2.5, 0)
billboard.AlwaysOnTop = true
billboard.Enabled = show
billboard.Parent = head
local label = makeLabel(billboard, UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), nil, player.DisplayName .. " (@" .. player.Name .. ")\n[0m]", 14)
label.TextStrokeTransparency = 0
label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
espData[player] = {
highlight = highlight,
billboard = billboard,
label = label,
rootPart = rootPart,
humanoid = humanoid,
}
end
if player.Character then
task.spawn(onCharacterAdded, player.Character)
end
table.insert(connections, player.CharacterAdded:Connect(onCharacterAdded))
end
local function toggleESP()
state.isEnabled = not state.isEnabled
for player in pairs(espData) do
updateESPVisibility(player)
end
end
local function unloadAll()
state.isUnloaded = true
state.isEnabled = false
state.isInfiniteJump = false
stopSpectate()
state.isWalkSpeedEnabled = false
applyWalkSpeed()
state.isJumpPowerEnabled = false
applyJumpPower()
stopLock()
setNoclipState(false)
if state.isInvisible then toggleInvis() end
stopFly()
for _, conn in ipairs(connections) do
if conn then conn:Disconnect() end
end
table.clear(connections)
for _, data in pairs(espData) do
if data.highlight then data.highlight:Destroy() end
if data.billboard then data.billboard:Destroy() end
end
table.clear(espData)
table.clear(playerColorIndex)
if screenGui then screenGui:Destroy() end
end
-- ================= 鍵盤、滑鼠與無限跳躍監聽 =================
table.insert(connections, UserInputService.JumpRequest:Connect(function()
if state.isUnloaded or not state.isInfiniteJump then return end
local char = localPlayer.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
if hum then
hum:ChangeState(Enum.HumanoidStateType.Jumping)
end
end))
table.insert(connections, UserInputService.InputBegan:Connect(function(input, gameProcessed)
if state.isUnloaded then return end
if listeningAction then
if input.UserInputType == Enum.UserInputType.Keyboard then
if input.KeyCode ~= Enum.KeyCode.Escape then
keybinds[listeningAction] = input.KeyCode
end
listeningAction = nil
updateKeybindLabels()
end
return
end
if input.UserInputType == Enum.UserInputType.MouseButton1 then
local ctrlDown = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
if ctrlDown then
clickTeleport()
return
end
end
if gameProcessed then return end
if input.KeyCode == keybinds.ToggleESP then
toggleESP()
elseif input.KeyCode == keybinds.ToggleFly then
toggleFly()
elseif input.KeyCode == keybinds.ToggleNoclip then
toggleNoclip()
elseif input.KeyCode == keybinds.ToggleLock then
toggleLock()
elseif input.KeyCode == keybinds.ToggleUI then
local vis = not mainFrame.Visible
mainFrame.Visible = vis
controlFrame.Visible = vis
elseif input.KeyCode == keybinds.Unload then
unloadAll()
end
end))
-- ================= 物理步進與渲染更新 =================
table.insert(connections, RunService.Stepped:Connect(function()
if state.isUnloaded then return end
local char = localPlayer.Character
if not char then return end
local hum = char:FindFirstChildOfClass("Humanoid")
if hum then
if state.isWalkSpeedEnabled and hum.WalkSpeed ~= state.customWalkSpeed then
hum.WalkSpeed = state.customWalkSpeed
end
if state.isJumpPowerEnabled then
if not hum.UseJumpPower then
hum.UseJumpPower = true
end
if hum.JumpPower ~= state.customJumpPower then
hum.JumpPower = state.customJumpPower
end
end
end
if state.isNoclip or state.isInvisible then
for _, p in ipairs(char:GetDescendants()) do
if p:IsA("BasePart") and p.CanCollide then
p.CanCollide = false
end
end
end
end))
table.insert(connections, RunService.RenderStepped:Connect(function()
if state.isUnloaded then return end
if state.spectatingPlayer then
local specChar = state.spectatingPlayer.Character
local specHum = specChar and specChar:FindFirstChildOfClass("Humanoid")
if specHum and camera.CameraSubject ~= specHum then
camera.CameraSubject = specHum
end
end
if state.isLockedOn then
local targetChar = state.lockedTarget and state.lockedTarget.Character
local targetHum = targetChar and targetChar:FindFirstChildOfClass("Humanoid")
local targetPart = targetChar and (targetChar:FindFirstChild("HumanoidRootPart") or targetChar:FindFirstChild("Head"))
if targetPart and targetHum and targetHum.Health > 0 then
camera.CFrame = CFrame.lookAt(camera.CFrame.Position, targetPart.Position)
else
stopLock()
end
end
-- 抗 JJS 物理覆蓋飛行 ＋ 2倍加速鍵支援
if state.isFlying then
local char = localPlayer.Character
local root = char and char:FindFirstChild("HumanoidRootPart")
local hum = char and char:FindFirstChildOfClass("Humanoid")
if root and hum then
hum.PlatformStand = true
ensureFlyConstraints(root)
local moveDir = Vector3.zero
local camCF = camera.CFrame
if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir += camCF.LookVector end
if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir -= camCF.LookVector end
if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir -= camCF.RightVector end
if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir += camCF.RightVector end
if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir += Vector3.new(0, 1, 0) end
if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then moveDir -= Vector3.new(0, 1, 0) end
if moveDir.Magnitude > 0 then moveDir = moveDir.Unit end
local speedMult = UserInputService:IsKeyDown(keybinds.FlyBoost) and 2 or 1
local targetVel = moveDir * (state.flySpeed * speedMult)
flyLinearVel.VectorVelocity = targetVel
flyAlignOri.CFrame = camCF
root.AssemblyLinearVelocity = targetVel
end
end
if state.isEnabled then
local myChar = localPlayer.Character
local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
if myRoot then
for player, data in pairs(espData) do
if not hiddenPlayers[player.UserId] and data.rootPart and data.rootPart.Parent and data.label then
local distance = math.floor((myRoot.Position - data.rootPart.Position).Magnitude)
local infoText = player.DisplayName .. " (@" .. player.Name .. ")\n[" .. distance .. "m]"
if state.showHealth and data.humanoid and data.humanoid.Parent then
local hp = math.floor(data.humanoid.Health)
local maxHp = math.floor(data.humanoid.MaxHealth)
infoText = infoText .. " | HP: " .. hp .. "/" .. maxHp
end
data.label.Text = infoText
end
end
end
end
end))
for _, player in ipairs(Players:GetPlayers()) do
applyESP(player)
end
refreshPlayerList()
table.insert(connections, Players.PlayerAdded:Connect(function(player)
if state.autoHideNewPlayers then
hiddenPlayers[player.UserId] = true
end
applyESP(player)
refreshPlayerList()
end))
table.insert(connections, Players.PlayerRemoving:Connect(function(player)
if state.lockedTarget == player then
stopLock()
end
if state.spectatingPlayer == player then
stopSpectate()
end
playerColorIndex[player.UserId] = nil
if espData[player] then
if espData[player].highlight then espData[player].highlight:Destroy() end
if espData[player].billboard then espData[player].billboard:Destroy() end
espData[player] = nil
end
refreshPlayerList()
end))
