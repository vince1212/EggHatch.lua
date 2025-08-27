-- EggHatch.lua
-- Roblox Egg Hatch System with Wish Pet + DataStore + Auto-hatch on Rejoin
-- by Vince (setup via loadstring)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

-- RemoteEvents
local HatchEvent = Instance.new("RemoteEvent")
HatchEvent.Name = "HatchAntiBeeEgg"
HatchEvent.Parent = ReplicatedStorage

local HatchResult = Instance.new("RemoteEvent")
HatchResult.Name = "HatchResult"
HatchResult.Parent = ReplicatedStorage

-- DataStore
local EggStore = DataStoreService:GetDataStore("EggDataStoreV1")

-- CONFIG
local WISH_PET = "Disco Bee"
local Pets = {
	{ name = "Honey Bee", weight = 60, rarity = "Common" },
	{ name = "Spicy Bee", weight = 30, rarity = "Rare" },
	{ name = "Cyber Bee", weight = 9,  rarity = "Epic" },
	{ name = "Disco Bee", weight = 1,  rarity = "Mythic" },
}

-- RNG
local function pickPet()
	local total = 0
	for _,p in ipairs(Pets) do total += p.weight end
	local roll = Random.new():NextNumber(0, total)
	local sum = 0
	for _,p in ipairs(Pets) do
		sum += p.weight
		if roll <= sum then
			return p
		end
	end
	return Pets[1]
end

local function loadData(player)
	local key = "Egg_" .. player.UserId
	local ok, data = pcall(function()
		return EggStore:GetAsync(key)
	end)
	if ok and data then return data end
	return {hatch=false, wishGranted=false, hatched=false, lastPet=nil}
end

local function saveData(player, data)
	local key = "Egg_" .. player.UserId
	pcall(function() EggStore:SetAsync(key, data) end)
end

local function givePet(player, petInfo)
	local inv = player:FindFirstChild("PetInventory")
	if not inv then
		inv = Instance.new("Folder")
		inv.Name = "PetInventory"
		inv.Parent = player
	end
	local v = Instance.new("StringValue")
	v.Name = petInfo.name
	v.Value = petInfo.rarity
	v.Parent = inv
end

local function hatchEgg(player, pdata)
	if pdata.hatched then return pdata end
	local petInfo = pickPet()
	givePet(player, petInfo)
	pdata.hatched = true
	pdata.lastPet = petInfo
	if petInfo.name == WISH_PET then pdata.wishGranted = true end
	HatchResult:FireClient(player, {
		success = true, pet=petInfo.name, rarity=petInfo.rarity, wish=pdata.wishGranted
	})
	return pdata
end

Players.PlayerAdded:Connect(function(player)
	local pdata = loadData(player)
	if pdata.hatch and not pdata.hatched then
		pdata = hatchEgg(player, pdata)
	end
	saveData(player, pdata)
	HatchEvent.OnServerEvent:Connect(function(plr)
		if plr ~= player then return end
		pdata.hatch = true
		pdata = hatchEgg(player, pdata)
		saveData(player, pdata)
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	local pdata = loadData(player)
	saveData(player, pdata)
end)
