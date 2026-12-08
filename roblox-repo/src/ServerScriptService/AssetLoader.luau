--!strict
-- ServerScriptService/AssetLoader.luau
-- Safely resolves optional owner-imported 3D Models from either:
--   1) ReplicatedStorage/CustomAssets/<assetName> (instant Studio Import 3D testing)
--   2) InsertService:LoadAsset(numericId) from AssetIds.luau
-- Returns nil cleanly when unconfigured so procedural visuals keep working.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AssetLoader = {}

local cachedTemplates: { [string]: Model? } = {}

local function parseAssetId(raw: any): number?
	if type(raw) == "number" and raw > 0 then
		return math.floor(raw)
	end
	if type(raw) == "string" and raw ~= "" and raw ~= "0" and raw ~= "rbxassetid://0" then
		local digits = string.match(raw, "(%d+)")
		if digits then
			local n = tonumber(digits)
			if n and n > 0 then
				return math.floor(n)
			end
		end
	end
	return nil
end

local function prepareModel(template: Instance): Model?
	local model: Model
	if template:IsA("Model") then
		model = template:Clone()
	elseif template:IsA("BasePart") then
		model = Instance.new("Model")
		model.Name = template.Name
		local partClone = template:Clone()
		partClone.Parent = model
		model.PrimaryPart = partClone
	else
		return nil
	end

	if not model.PrimaryPart then
		local firstPart = model:FindFirstChildWhichIsA("BasePart", true)
		if firstPart then
			model.PrimaryPart = firstPart
		end
	end
	return model
end

function AssetLoader.TrySpawnModel(customName: string, assetIdValue: any): Model?
	-- 1. Check ReplicatedStorage/CustomAssets/<customName> first for instant Studio preview
	local customFolder = ReplicatedStorage:FindFirstChild("CustomAssets")
	if customFolder then
		local localTemplate = customFolder:FindFirstChild(customName)
		if localTemplate then
			return prepareModel(localTemplate)
		end
	end

	-- 2. Otherwise check numeric assetId via InsertService (cached)
	local numId = parseAssetId(assetIdValue)
	if not numId then
		return nil
	end

	local cacheKey = tostring(numId)
	if cachedTemplates[cacheKey] == nil then
		local ok, container = pcall(function()
			return InsertService:LoadAsset(numId)
		end)
		if ok and container then
			local picked = container:FindFirstChildWhichIsA("Model") or container:FindFirstChildWhichIsA("BasePart")
			if picked then
				local cloned = picked:Clone()
				if cloned:IsA("Model") then
					cachedTemplates[cacheKey] = cloned
				elseif cloned:IsA("BasePart") then
					local wrapper = Instance.new("Model")
					wrapper.Name = customName
					cloned.Parent = wrapper
					wrapper.PrimaryPart = cloned
					cachedTemplates[cacheKey] = wrapper
				end
			end
			container:Destroy()
		end
	end

	local cached = cachedTemplates[cacheKey]
	if cached then
		return cached:Clone()
	end
	return nil
end

return AssetLoader
