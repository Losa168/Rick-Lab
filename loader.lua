-- Rick-Lab Central Loader
-- Keep only game routing + Luarmor loader URLs here. Do NOT upload real game source code.
local SCRIPTS = {
	[1111111111] = {
		name = "Game 1",
		url = "https://api.luarmor.net/files/v3/loaders/REPLACE_WITH_GAME_1_ID.lua",
	},
	[2222222222] = {
		name = "Game 2",
		url = "https://api.luarmor.net/files/v3/loaders/REPLACE_WITH_GAME_2_ID.lua",
	},
	-- [3333333333] = {
	-- 	name = "Game 3",
	-- 	url = "https://api.luarmor.net/files/v3/loaders/REPLACE_WITH_GAME_3_ID.lua",
	-- },
}

local function notify(title, text)
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = title,
			Text = text,
			Duration = 6,
		})
	end)
end

local currentGameId = game.GameId
local entry = SCRIPTS[currentGameId]

if not entry or type(entry.url) ~= "string" or entry.url == "" then
	local msg = ("[Rick-Lab] GameId %s is not supported."):format(tostring(currentGameId))
	warn(msg)
	notify("Rick-Lab", msg)
	return
end

local okGet, body = pcall(function()
	return game:HttpGet(entry.url)
end)

if not okGet or type(body) ~= "string" or #body == 0 then
	local msg = ("[Rick-Lab] Failed to download %s: %s"):format(entry.name, tostring(body))
	warn(msg)
	notify("Rick-Lab Error", "HttpGet failed for " .. entry.name)
	return
end

local chunk, compileErr = loadstring(body)
if type(chunk) ~= "function" then
	local msg = ("[Rick-Lab] Compile error for %s: %s"):format(entry.name, tostring(compileErr))
	warn(msg)
	notify("Rick-Lab Error", "loadstring failed for " .. entry.name)
	return
end

local okRun, runErr = pcall(chunk)
if not okRun then
	local msg = ("[Rick-Lab] Runtime error in %s: %s"):format(entry.name, tostring(runErr))
	warn(msg)
	notify("Rick-Lab Error", "Runtime error in " .. entry.name)
	return
end
