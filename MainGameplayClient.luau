local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local playerGui = player:WaitForChild("PlayerGui")

-- Movement remotes
local movementRemotes = ReplicatedStorage:WaitForChild("MovementRemotes")
local sprintEvent = movementRemotes:WaitForChild("SprintEvent")
local dashEvent = movementRemotes:WaitForChild("DashEvent")

-- Shop remotes & data
local shopRemotes = ReplicatedStorage:WaitForChild("ShopRemotes")
local getShopDataFunc = shopRemotes:WaitForChild("GetShopData")
local buyItemFunc = shopRemotes:WaitForChild("BuyItem")

local leaderstats = player:WaitForChild("leaderstats")
local coinsValue = leaderstats:WaitForChild("Coins")

local shopData = getShopDataFunc:InvokeServer()
local catalog = shopData.Catalog
local ownedItems = shopData.Owned or {}

-- Main ScreenGui
local gui = Instance.new("ScreenGui")
gui.Name = "ShowcaseGameplayHud"
gui.ResetOnSpawn = false
gui.Parent = playerGui

-- 1. Stamina HUD (Bottom Center)
local staminaContainer = Instance.new("Frame")
staminaContainer.Name = "StaminaContainer"
staminaContainer.Size = UDim2.new(0, 290, 0, 26)
staminaContainer.Position = UDim2.new(0.5, -145, 1, -75)
staminaContainer.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
staminaContainer.BackgroundTransparency = 0.2
staminaContainer.BorderSizePixel = 0
staminaContainer.Parent = gui

local staminaCorner = Instance.new("UICorner")
staminaCorner.CornerRadius = UDim.new(0, 8)
staminaCorner.Parent = staminaContainer

local staminaStroke = Instance.new("UIStroke")
staminaStroke.Color = Color3.fromRGB(60, 70, 85)
staminaStroke.Thickness = 1.5
staminaStroke.Parent = staminaContainer

local fillBar = Instance.new("Frame")
fillBar.Name = "Fill"
fillBar.Size = UDim2.new(1, -6, 1, -6)
fillBar.Position = UDim2.new(0, 3, 0, 3)
fillBar.BackgroundColor3 = Color3.fromRGB(0, 210, 255)
fillBar.BorderSizePixel = 0
fillBar.Parent = staminaContainer

local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(0, 6)
fillCorner.Parent = fillBar

local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "Label"
statusLabel.Size = UDim2.new(1, 0, 1, 0)
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.GothamBold
statusLabel.TextSize = 12
statusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
statusLabel.TextStrokeTransparency = 0.5
statusLabel.Text = "STAMINA 100 / 100  [SHIFT: SPRINT | Q: DASH]"
statusLabel.Parent = staminaContainer

-- 2. Coin & Shop Button Panel (Middle Left)
local sidePanel = Instance.new("Frame")
sidePanel.Size = UDim2.new(0, 165, 0, 86)
sidePanel.Position = UDim2.new(0, 18, 0.5, -43)
sidePanel.BackgroundTransparency = 1
sidePanel.Parent = gui

local coinBox = Instance.new("Frame")
coinBox.Size = UDim2.new(1, 0, 0, 38)
coinBox.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
coinBox.BackgroundTransparency = 0.15
coinBox.Parent = sidePanel

local coinCorner = Instance.new("UICorner")
coinCorner.CornerRadius = UDim.new(0, 8)
coinCorner.Parent = coinBox

local coinStroke = Instance.new("UIStroke")
coinStroke.Color = Color3.fromRGB(255, 200, 40)
coinStroke.Thickness = 1.5
coinStroke.Parent = coinBox

local coinLabel = Instance.new("TextLabel")
coinLabel.Size = UDim2.new(1, 0, 1, 0)
coinLabel.BackgroundTransparency = 1
coinLabel.Font = Enum.Font.GothamBold
coinLabel.TextSize = 14
coinLabel.TextColor3 = Color3.fromRGB(255, 215, 70)
coinLabel.Text = "COINS: " .. coinsValue.Value
coinLabel.Parent = coinBox

coinsValue.Changed:Connect(function(newVal)
	coinLabel.Text = "COINS: " .. newVal
end)

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(1, 0, 0, 40)
toggleBtn.Position = UDim2.new(0, 0, 0, 46)
toggleBtn.BackgroundColor3 = Color3.fromRGB(0, 175, 225)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 14
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Text = "SHOP  [B]"
toggleBtn.Parent = sidePanel

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 8)
toggleCorner.Parent = toggleBtn

-- 3. Shop Modal Window (Center)
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 430, 0, 290)
mainFrame.Position = UDim2.new(0.5, -215, 0.5, -145)
mainFrame.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
mainFrame.BackgroundTransparency = 0.08
mainFrame.Visible = false
mainFrame.Parent = gui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainFrame

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(65, 75, 95)
mainStroke.Thickness = 1.5
mainStroke.Parent = mainFrame

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -50, 0, 44)
titleLabel.Position = UDim2.new(0, 18, 0, 4)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 17
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.Text = "ITEM SHOP  |  SERVER-VALIDATED"
titleLabel.Parent = mainFrame

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -40, 0, 10)
closeBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 62)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.TextColor3 = Color3.fromRGB(220, 225, 235)
closeBtn.Text = "X"
closeBtn.Parent = mainFrame

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 6)
closeCorner.Parent = closeBtn

local listContainer = Instance.new("Frame")
listContainer.Size = UDim2.new(1, -32, 1, -62)
listContainer.Position = UDim2.new(0, 16, 0, 52)
listContainer.BackgroundTransparency = 1
listContainer.Parent = mainFrame

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 10)
layout.Parent = listContainer

local buyButtons = {}

local function refreshButtons()
	for _, item in ipairs(catalog) do
		local btn = buyButtons[item.Id]
		if btn then
			if ownedItems[item.Id] then
				btn.Text = "OWNED"
				btn.BackgroundColor3 = Color3.fromRGB(55, 62, 75)
				btn.TextColor3 = Color3.fromRGB(160, 170, 185)
			else
				btn.Text = item.Price .. " COINS"
				btn.BackgroundColor3 = Color3.fromRGB(35, 185, 95)
				btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			end
		end
	end
end

for _, item in ipairs(catalog) do
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, 0, 0, 68)
	card.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
	card.Parent = listContainer

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 8)
	cardCorner.Parent = card

	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 10, 1, -16)
	badge.Position = UDim2.new(0, 8, 0, 8)
	badge.BackgroundColor3 = item.Color
	badge.Parent = card

	local badgeCorner = Instance.new("UICorner")
	badgeCorner.CornerRadius = UDim.new(0, 4)
	badgeCorner.Parent = badge

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(0, 210, 0, 24)
	nameLbl.Position = UDim2.new(0, 28, 0, 10)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = 15
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLbl.Text = item.Name
	nameLbl.Parent = card

	local descLbl = Instance.new("TextLabel")
	descLbl.Size = UDim2.new(0, 210, 0, 20)
	descLbl.Position = UDim2.new(0, 28, 0, 36)
	descLbl.BackgroundTransparency = 1
	descLbl.Font = Enum.Font.Gotham
	descLbl.TextSize = 12
	descLbl.TextXAlignment = Enum.TextXAlignment.Left
	descLbl.TextColor3 = Color3.fromRGB(165, 175, 195)
	descLbl.Text = item.Description
	descLbl.Parent = card

	local actionBtn = Instance.new("TextButton")
	actionBtn.Size = UDim2.new(0, 120, 0, 38)
	actionBtn.Position = UDim2.new(1, -132, 0.5, -19)
	actionBtn.Font = Enum.Font.GothamBold
	actionBtn.TextSize = 13
	actionBtn.Parent = card

	local actionCorner = Instance.new("UICorner")
	actionCorner.CornerRadius = UDim.new(0, 8)
	actionCorner.Parent = actionBtn

	buyButtons[item.Id] = actionBtn

	local busy = false
	actionBtn.MouseButton1Click:Connect(function()
		if busy or ownedItems[item.Id] then return end
		busy = true
		actionBtn.Text = "..."

		local ok, msg = buyItemFunc:InvokeServer(item.Id)
		if ok then
			ownedItems[item.Id] = true
			refreshButtons()
		else
			actionBtn.BackgroundColor3 = Color3.fromRGB(220, 65, 65)
			actionBtn.Text = msg
			task.wait(1)
			refreshButtons()
		end
		busy = false
	end)
end

refreshButtons()

local isShopOpen = false
local function setShopOpen(state)
	isShopOpen = state
	if isShopOpen then
		mainFrame.Visible = true
		mainFrame.Size = UDim2.new(0, 400, 0, 270)
		mainFrame.Position = UDim2.new(0.5, -200, 0.5, -135)
		TweenService:Create(mainFrame, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, 430, 0, 290),
			Position = UDim2.new(0.5, -215, 0.5, -145),
		}):Play()
	else
		mainFrame.Visible = false
	end
end

toggleBtn.MouseButton1Click:Connect(function()
	setShopOpen(not isShopOpen)
end)

closeBtn.MouseButton1Click:Connect(function()
	setShopOpen(false)
end)

-- Unified input handling
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end

	if input.KeyCode == Enum.KeyCode.LeftShift then
		sprintEvent:FireServer(true)
	elseif input.KeyCode == Enum.KeyCode.Q then
		local current = player:GetAttribute("Stamina") or 100
		if current >= 25 then
			dashEvent:FireServer()
		end
	elseif input.KeyCode == Enum.KeyCode.B then
		setShopOpen(not isShopOpen)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then
		sprintEvent:FireServer(false)
	end
end)

-- Dash physics & camera kick
dashEvent.OnClientEvent:Connect(function()
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not hrp or not humanoid then return end

	local moveDir = humanoid.MoveDirection
	local dashDir = Vector3.new(moveDir.X, 0, moveDir.Z)
	if dashDir.Magnitude < 0.1 then
		local look = hrp.CFrame.LookVector
		dashDir = Vector3.new(look.X, 0, look.Z)
	end
	dashDir = dashDir.Unit

	local att = Instance.new("Attachment")
	att.Parent = hrp

	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.MaxForce = 60000
	lv.VectorVelocity = dashDir * 78
	lv.Parent = hrp

	Debris:AddItem(lv, 0.17)
	Debris:AddItem(att, 0.17)

	TweenService:Create(camera, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {FieldOfView = 86}):Play()
	task.delay(0.15, function()
		TweenService:Create(camera, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {FieldOfView = 70}):Play()
	end)
end)

-- Stamina HUD & sprint FOV loop
local displayedRatio = 1

RunService.RenderStepped:Connect(function(dt)
	local stamina = player:GetAttribute("Stamina") or 100
	local maxStamina = player:GetAttribute("MaxStamina") or 100
	local targetRatio = math.clamp(stamina / maxStamina, 0, 1)

	displayedRatio = displayedRatio + (targetRatio - displayedRatio) * math.min(1, dt * 15)
	fillBar.Size = UDim2.new(displayedRatio, -6, 1, -6)
	fillBar.Visible = displayedRatio > 0.02

	if targetRatio < 0.25 then
		fillBar.BackgroundColor3 = Color3.fromRGB(255, 85, 85)
	else
		fillBar.BackgroundColor3 = Color3.fromRGB(0, 210, 255)
	end

	statusLabel.Text = string.format("STAMINA %d / %d  [SHIFT: SPRINT | Q: DASH]", math.floor(stamina + 0.5), maxStamina)

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and camera.FieldOfView < 82 then
		local isSprinting = humanoid.WalkSpeed > 20 and humanoid.MoveDirection.Magnitude > 0.1
		local targetFov = isSprinting and 78 or 70
		camera.FieldOfView = camera.FieldOfView + (targetFov - camera.FieldOfView) * math.min(1, dt * 8)
	end
end)
