local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

-- Safe DataStore initialization
local okStore, playerStore = pcall(function()
	return DataStoreService:GetDataStore("PortfolioShowcase_V1")
end)
if not okStore then
	playerStore = nil
end

-- Movement configuration
local MOVEMENT_CONFIG = {
	MAX_STAMINA = 100,
	SPRINT_DRAIN_PER_SEC = 18,
	REGEN_PER_SEC = 22,
	REGEN_DELAY = 1.2,
	DASH_COST = 25,
	DASH_COOLDOWN = 1.1,
	WALK_SPEED = 16,
	SPRINT_SPEED = 26,
}

-- Shop catalog
local SHOP_ITEMS = {
	{
		Id = "InfernoBlade",
		Name = "Inferno Blade",
		Description = "High-damage melee weapon",
		Price = 100,
		Color = Color3.fromRGB(255, 95, 45),
	},
	{
		Id = "PlasmaCore",
		Name = "Plasma Core",
		Description = "Energy amplifier artifact",
		Price = 200,
		Color = Color3.fromRGB(0, 210, 255),
	},
	{
		Id = "VoidRelic",
		Name = "Void Relic",
		Description = "Legendary endgame item",
		Price = 350,
		Color = Color3.fromRGB(175, 90, 255),
	},
}

local ITEM_MAP = {}
for _, item in ipairs(SHOP_ITEMS) do
	ITEM_MAP[item.Id] = item
end

-- Remotes setup
local movementRemotes = Instance.new("Folder")
movementRemotes.Name = "MovementRemotes"
movementRemotes.Parent = ReplicatedStorage

local sprintEvent = Instance.new("RemoteEvent")
sprintEvent.Name = "SprintEvent"
sprintEvent.Parent = movementRemotes

local dashEvent = Instance.new("RemoteEvent")
dashEvent.Name = "DashEvent"
dashEvent.Parent = movementRemotes

local shopRemotes = Instance.new("Folder")
shopRemotes.Name = "ShopRemotes"
shopRemotes.Parent = ReplicatedStorage

local getShopDataFunc = Instance.new("RemoteFunction")
getShopDataFunc.Name = "GetShopData"
getShopDataFunc.Parent = shopRemotes

local buyItemFunc = Instance.new("RemoteFunction")
buyItemFunc.Name = "BuyItem"
buyItemFunc.Parent = shopRemotes

local movementStates = {}
local playerProfiles = {}

-- Attach dash trail to character
local function attachDashTrail(character)
	local hrp = character:WaitForChild("HumanoidRootPart", 5)
	if not hrp then return end

	local att0 = Instance.new("Attachment")
	att0.Name = "DashAtt0"
	att0.Position = Vector3.new(0, 1.2, 0)
	att0.Parent = hrp

	local att1 = Instance.new("Attachment")
	att1.Name = "DashAtt1"
	att1.Position = Vector3.new(0, -1.2, 0)
	att1.Parent = hrp

	local trail = Instance.new("Trail")
	trail.Name = "DashTrail"
	trail.Attachment0 = att0
	trail.Attachment1 = att1
	trail.Lifetime = 0.28
	trail.MinLength = 0.1
	trail.Color = ColorSequence.new(Color3.fromRGB(0, 220, 255), Color3.fromRGB(255, 255, 255))
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.Enabled = false
	trail.Parent = hrp
end

-- Grant purchased tool to player
local function giveItemTool(player, itemData)
	local backpack = player:FindFirstChild("Backpack")
	local starterGear = player:FindFirstChild("StarterGear")
	if not backpack then return end
	if backpack:FindFirstChild(itemData.Name) then return end

	local tool = Instance.new("Tool")
	tool.Name = itemData.Name
	tool.ToolTip = itemData.Description

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.8, 3.2, 0.8)
	handle.Material = Enum.Material.Neon
	handle.Color = itemData.Color
	handle.CanCollide = false
	handle.Parent = tool

	local light = Instance.new("PointLight")
	light.Color = itemData.Color
	light.Range = 8
	light.Brightness = 1.5
	light.Parent = handle

	tool.Parent = backpack

	if starterGear and not starterGear:FindFirstChild(itemData.Name) then
		tool:Clone().Parent = starterGear
	end
end

-- DataStore load & save
local function loadPlayerData(player)
	local data = {
		Coins = 100,
		Owned = {},
	}

	if playerStore then
		local success, saved = pcall(function()
			return playerStore:GetAsync("Player_" .. player.UserId)
		end)
		if success and type(saved) == "table" then
			data.Coins = saved.Coins or 100
			data.Owned = saved.Owned or {}
		end
	end

	return data
end

local function savePlayerData(player)
	if not playerStore then return end

	local profile = playerProfiles[player]
	local leaderstats = player:FindFirstChild("leaderstats")
	local coins = leaderstats and leaderstats:FindFirstChild("Coins")
	if not profile or not coins then return end

	local payload = {
		Coins = coins.Value,
		Owned = profile.Owned,
	}

	pcall(function()
		playerStore:SetAsync("Player_" .. player.UserId, payload)
	end)
end

-- Player lifecycle
Players.PlayerAdded:Connect(function(player)
	movementStates[player] = {
		stamina = MOVEMENT_CONFIG.MAX_STAMINA,
		lastSentStamina = MOVEMENT_CONFIG.MAX_STAMINA,
		isSprinting = false,
		lastDrainTime = 0,
		lastDashTime = 0,
	}

	player:SetAttribute("MaxStamina", MOVEMENT_CONFIG.MAX_STAMINA)
	player:SetAttribute("Stamina", MOVEMENT_CONFIG.MAX_STAMINA)

	local data = loadPlayerData(player)
	playerProfiles[player] = data

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Value = data.Coins
	coins.Parent = leaderstats

	player.CharacterAdded:Connect(function(character)
		local mState = movementStates[player]
		if mState then
			mState.stamina = MOVEMENT_CONFIG.MAX_STAMINA
			mState.lastSentStamina = MOVEMENT_CONFIG.MAX_STAMINA
			mState.isSprinting = false
			player:SetAttribute("Stamina", MOVEMENT_CONFIG.MAX_STAMINA)
		end

		attachDashTrail(character)

		task.wait(0.2)
		local profile = playerProfiles[player]
		if not profile then return end
		for itemId, isOwned in pairs(profile.Owned) do
			if isOwned and ITEM_MAP[itemId] then
				giveItemTool(player, ITEM_MAP[itemId])
			end
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	savePlayerData(player)
	movementStates[player] = nil
	playerProfiles[player] = nil
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		savePlayerData(player)
	end
end)

-- Movement handlers
sprintEvent.OnServerEvent:Connect(function(player, wantSprint)
	local state = movementStates[player]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not state or not humanoid then return end

	if wantSprint and state.stamina > 5 then
		state.isSprinting = true
		humanoid.WalkSpeed = MOVEMENT_CONFIG.SPRINT_SPEED
	else
		state.isSprinting = false
		humanoid.WalkSpeed = MOVEMENT_CONFIG.WALK_SPEED
	end
end)

dashEvent.OnServerEvent:Connect(function(player)
	local state = movementStates[player]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not state or not humanoid or not hrp or humanoid.Health <= 0 then return end

	local now = os.clock()
	if now - state.lastDashTime < MOVEMENT_CONFIG.DASH_COOLDOWN then return end
	if state.stamina < MOVEMENT_CONFIG.DASH_COST then return end

	state.stamina = math.max(0, state.stamina - MOVEMENT_CONFIG.DASH_COST)
	state.lastDashTime = now
	state.lastDrainTime = now
	state.lastSentStamina = state.stamina
	player:SetAttribute("Stamina", state.stamina)

	local trail = hrp:FindFirstChild("DashTrail")
	if trail then
		trail.Enabled = true
		task.delay(0.25, function()
			if trail and trail.Parent then
				trail.Enabled = false
			end
		end)
	end

	dashEvent:FireClient(player)
end)

-- Shop handlers
getShopDataFunc.OnServerInvoke = function(player)
	local profile = playerProfiles[player]
	return {
		Catalog = SHOP_ITEMS,
		Owned = profile and profile.Owned or {},
	}
end

buyItemFunc.OnServerInvoke = function(player, itemId)
	if type(itemId) ~= "string" then
		return false, "Invalid request"
	end

	local item = ITEM_MAP[itemId]
	local profile = playerProfiles[player]
	local leaderstats = player:FindFirstChild("leaderstats")
	local coins = leaderstats and leaderstats:FindFirstChild("Coins")

	if not item or not profile or not coins then
		return false, "Data not ready"
	end

	if profile.Owned[itemId] then
		return false, "Already owned"
	end

	if coins.Value < item.Price then
		return false, "Not enough coins!"
	end

	coins.Value -= item.Price
	profile.Owned[itemId] = true
	giveItemTool(player, item)

	return true, "Purchased!"
end

-- World coin pickups
local coinParts = {}
for i = 1, 5 do
	local coin = Instance.new("Part")
	coin.Name = "CoinPickup_" .. i
	coin.Shape = Enum.PartType.Cylinder
	coin.Size = Vector3.new(0.4, 2.4, 2.4)
	coin.Position = Vector3.new((i - 3) * 6, 3, -16)
	coin.Orientation = Vector3.new(0, 0, 90)
	coin.Material = Enum.Material.Neon
	coin.Color = Color3.fromRGB(255, 200, 40)
	coin.Anchored = true
	coin.CanCollide = false
	coin.Parent = workspace

	table.insert(coinParts, coin)

	local active = true
	coin.Touched:Connect(function(hit)
		if not active then return end
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if not player then return end

		local leaderstats = player:FindFirstChild("leaderstats")
		local coins = leaderstats and leaderstats:FindFirstChild("Coins")
		if not coins then return end

		active = false
		coins.Value += 50
		coin.Transparency = 1

		task.delay(3, function()
			if coin and coin.Parent then
				coin.Transparency = 0
				active = true
			end
		end)
	end)
end

-- Server heartbeat for stamina & coin animation
RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()

	for player, state in pairs(movementStates) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")

		if humanoid and humanoid.Health > 0 then
			local isMoving = humanoid.MoveDirection.Magnitude > 0.1

			if state.isSprinting and isMoving then
				state.stamina = math.max(0, state.stamina - MOVEMENT_CONFIG.SPRINT_DRAIN_PER_SEC * dt)
				state.lastDrainTime = now

				if state.stamina <= 0 then
					state.isSprinting = false
					humanoid.WalkSpeed = MOVEMENT_CONFIG.WALK_SPEED
				end
			else
				if now - state.lastDrainTime >= MOVEMENT_CONFIG.REGEN_DELAY and state.stamina < MOVEMENT_CONFIG.MAX_STAMINA then
					state.stamina = math.min(MOVEMENT_CONFIG.MAX_STAMINA, state.stamina + MOVEMENT_CONFIG.REGEN_PER_SEC * dt)
				end
			end

			if math.abs(state.stamina - state.lastSentStamina) >= 0.25
				or (state.stamina == 0 and state.lastSentStamina ~= 0)
				or (state.stamina == MOVEMENT_CONFIG.MAX_STAMINA and state.lastSentStamina ~= MOVEMENT_CONFIG.MAX_STAMINA) then
				state.lastSentStamina = state.stamina
				player:SetAttribute("Stamina", state.stamina)
			end
		end
	end

	for _, coin in ipairs(coinParts) do
		if coin and coin.Parent then
			coin.CFrame = coin.CFrame * CFrame.Angles(math.rad(120 * dt), 0, 0)
		end
	end
end)
