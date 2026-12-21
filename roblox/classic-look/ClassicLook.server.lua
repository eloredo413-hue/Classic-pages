-- Classic Look (server): makes a place look and play like Roblox around 2013-2014.
-- Put this Script in ServerScriptService, and ClassicLook.client.lua (a LocalScript)
-- in StarterPlayer > StarterPlayerScripts. Turn things on or off below.

local Settings = {
	Lighting = true,        -- flat 2013 lighting: no bloom, sun rays, atmosphere or colour grading
	Physics = true,         -- old walk speed, jump power, slopes and fall-apart deaths
	StudSurfaces = true,    -- studs on top and inlets on the bottom of plastic parts, like old bricks
	ClassicNames = true,    -- names and health bars over heads, the old way
}

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local StarterPlayer = game:GetService("StarterPlayer")

---------------------------------------------------------------- lighting
if Settings.Lighting then
	-- Roblox only lets Studio change the lighting engine; this works if the place allows it
	pcall(function() Lighting.Technology = Enum.Technology.Compatibility end)
	Lighting.Brightness = 1
	Lighting.Ambient = Color3.fromRGB(0, 0, 0)
	Lighting.OutdoorAmbient = Color3.fromRGB(127, 127, 127)
	Lighting.ColorShift_Top = Color3.fromRGB(0, 0, 0)
	Lighting.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
	Lighting.ShadowSoftness = 0
	Lighting.GlobalShadows = true
	Lighting.ClockTime = 14
	Lighting.GeographicLatitude = 41.73
	Lighting.FogStart = 0
	Lighting.FogEnd = 100000
	Lighting.FogColor = Color3.fromRGB(192, 192, 192)
	Lighting.EnvironmentDiffuseScale = 0
	Lighting.EnvironmentSpecularScale = 0
	pcall(function() Lighting.ExposureCompensation = 0 end)
	-- modern effects didn't exist yet
	for _, d in ipairs(Lighting:GetChildren()) do
		if d:IsA("PostEffect") or d:IsA("Atmosphere") or d:IsA("Clouds") then d:Destroy() end
	end
	pcall(function() workspace.Terrain.Decoration = false end) -- no animated grass
end

---------------------------------------------------------------- physics and characters
if Settings.Physics then
	workspace.Gravity = 196.2
	workspace.FallenPartsDestroyHeight = -500
	StarterPlayer.CharacterWalkSpeed = 16
	StarterPlayer.CharacterUseJumpPower = true
	StarterPlayer.CharacterJumpPower = 50
	StarterPlayer.CharacterMaxSlopeAngle = 89
	StarterPlayer.AutoJumpEnabled = false
	pcall(function() StarterPlayer.LoadCharacterAppearance = true end)
end

---------------------------------------------------------------- old bricks
local function classicSurfaces(p)
	if p:IsA("Part") and (p.Material == Enum.Material.Plastic or p.Material == Enum.Material.SmoothPlastic) then
		if p.Shape == Enum.PartType.Block then
			p.Material = Enum.Material.Plastic
			p.TopSurface = Enum.SurfaceType.Studs
			p.BottomSurface = Enum.SurfaceType.Inlet
		end
	end
end
local function inCharacter(d)
	local m = d:FindFirstAncestorOfClass("Model")
	return m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil
end
if Settings.StudSurfaces then
	for _, d in ipairs(workspace:GetDescendants()) do
		if not inCharacter(d) then classicSurfaces(d) end
	end
	workspace.DescendantAdded:Connect(function(d)
		if not inCharacter(d) then classicSurfaces(d) end -- leave characters alone
	end)
end

---------------------------------------------------------------- each character
local function setupCharacter(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	if Settings.Physics then
		hum.WalkSpeed = 16
		hum.UseJumpPower = true
		hum.JumpPower = 50
		hum.MaxSlopeAngle = 89
		hum.AutoJumpEnabled = false
		hum.BreakJointsOnDeath = true -- characters fall apart when they die
		hum.RequiresNeck = true
	end
	if Settings.ClassicNames then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		hum.NameDisplayDistance = 100
		hum.HealthDisplayDistance = 100
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
		hum.NameOcclusion = Enum.NameOcclusion.NoOcclusion
		hum.DisplayName = char.Name -- usernames over heads, as before display names
	end
end

Players.PlayerAdded:Connect(function(plr)
	plr.CharacterAdded:Connect(setupCharacter)
	if plr.Character then setupCharacter(plr.Character) end
end)
for _, plr in ipairs(Players:GetPlayers()) do
	plr.CharacterAdded:Connect(setupCharacter)
	if plr.Character then task.spawn(setupCharacter, plr.Character) end
end
