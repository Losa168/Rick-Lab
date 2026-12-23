--!nolint
-- =====================================================================
-- Rick-Lab Hub — Key System Loader UI (Royal Cobalt & Violet Pop)
-- Displays a Key input box, "Get Key" (copies Luarmor Ad-Reward URL),
-- "Verify Key" (validates via official Luarmor API), and Discord button.
-- Once verified, sets script_key and launches the main Luarmor loader.
-- =====================================================================

local CONFIG = {
	HUB_NAME = "Rick-Lab Hub",
	KEY_URL = "https://ads.luarmor.net/get_key?for=RickLab_Hub_Key_24h-TLhpNEQmTEHm",
	DISCORD_CODE = "RRKJx8VZ6J",
	DISCORD_URL = "https://discord.gg/RRKJx8VZ6J",
	-- Replace with your actual Luarmor Script ID after uploading RickLab_MainHub_Bundle.lua to Slot 1
	LUARMOR_SCRIPT_ID = "103904120ee4394b6fc051b9a0ae4e04",
	SUPPORTED_GAME_IDS = {
		[10774649708] = true, -- Chop a Tree and Grow an Egg
	},
	SAVE_FILE = "rick_lab/saved_key.txt",
	LOGO_URL = "https://raw.githubusercontent.com/Losa168/Rick-Lab/refs/heads/main/assets/logo.png",
	DISCORD_ICON_URL = "https://raw.githubusercontent.com/Losa168/Rick-Lab/refs/heads/main/assets/discord.png",
}

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer
local getcustomasset_fn = getcustomasset or getsynasset
local getgenv_fn = getgenv or function() return getfenv(1) end

local function getGuiParent()
	local ok, p = pcall(function()
		return (gethui and gethui()) or game:GetService("CoreGui")
	end)
	if ok and p then return p end
	return LocalPlayer:WaitForChild("PlayerGui")
end

-- Cleanup previous Key UI
if type(_G.RickLabKeyUICleanup) == "function" then
	pcall(_G.RickLabKeyUICleanup)
end

local conns = {}
local function track(c)
	if c then table.insert(conns, c) end
	return c
end

local function fetchAsset(localName, remoteUrl)
	local ok, res = pcall(function()
		if isfolder and makefolder and not isfolder("rick_lab") then
			makefolder("rick_lab")
		end
		local path = "rick_lab/" .. localName
		if isfile and isfile(path) and getcustomasset_fn then
			return getcustomasset_fn(path)
		end
		if writefile and game and game.HttpGet then
			local okGet, bytes = pcall(function() return game:HttpGet(remoteUrl) end)
			if okGet and type(bytes) == "string" and #bytes > 100 then
				writefile(path, bytes)
				if getcustomasset_fn then
					return getcustomasset_fn(path)
				end
			end
		end
		return ""
	end)
	return (ok and type(res) == "string") and res or ""
end

local function saveKey(k)
	pcall(function()
		if isfolder and makefolder and not isfolder("rick_lab") then
			makefolder("rick_lab")
		end
		if writefile then
			writefile(CONFIG.SAVE_FILE, tostring(k or ""))
		end
	end)
end

local function readSavedKey()
	local ok, val = pcall(function()
		if isfile and isfile(CONFIG.SAVE_FILE) and readfile then
			return (readfile(CONFIG.SAVE_FILE):gsub("^%s*(.-)%s*$", "%1"))
		end
		return ""
	end)
	return (ok and type(val) == "string") and val or ""
end

local function notify(title, text)
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = title,
			Text = text,
			Duration = 4,
		})
	end)
end

local function copyText(str)
	local ok = pcall(function()
		if setclipboard then
			setclipboard(str)
		end
	end)
	return ok
end

local function openDiscord()
	copyText(CONFIG.DISCORD_URL)
	local reqFn = request or http_request or (syn and syn.request)
	if type(reqFn) == "function" then
		task.spawn(function()
			pcall(function()
				reqFn({
					Url = "http://127.0.0.1:6463/rpc?v=1",
					Method = "POST",
					Headers = {
						["Content-Type"] = "application/json",
						["Origin"] = "https://discord.com",
					},
					Body = HttpService:JSONEncode({
						cmd = "INVITE_BROWSER",
						args = { code = CONFIG.DISCORD_CODE },
						nonce = HttpService:GenerateGUID(false),
					}),
				})
			end)
		end)
	end
end

-- Check supported game (optional soft warning if testing elsewhere)
if not CONFIG.SUPPORTED_GAME_IDS[game.GameId] then
	warn("[Rick-Lab Hub] GameId " .. tostring(game.GameId) .. " is not in SUPPORTED_GAME_IDS.")
end

-- Load official Luarmor SDK library if configured
local lrmApi = nil
local function getLuarmorApi()
	if lrmApi then return lrmApi end
	if CONFIG.LUARMOR_SCRIPT_ID == "REPLACE_WITH_SLOT_1_SCRIPT_ID" or CONFIG.LUARMOR_SCRIPT_ID == "" then
		return nil, "Script ID not configured yet (upload bundle to Luarmor Slot 1 first)."
	end
	local ok, apiOrErr = pcall(function()
		local api = loadstring(game:HttpGet("https://sdkapi-public.luarmor.net/library.lua"))()
		api.script_id = CONFIG.LUARMOR_SCRIPT_ID
		return api
	end)
	if ok and type(apiOrErr) == "table" then
		lrmApi = apiOrErr
		return lrmApi
	end
	return nil, tostring(apiOrErr)
end

-- Build Key System ScreenGui (Design #5: Royal Cobalt & Violet Pop)
local gui = Instance.new("ScreenGui")
gui.Name = "RickLabKeyUI"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
gui.Parent = getGuiParent()

local function cleanup()
	for _, c in ipairs(conns) do
		pcall(function() c:Disconnect() end)
	end
	table.clear(conns)
	pcall(function() gui:Destroy() end)
end
_G.RickLabKeyUICleanup = cleanup

local Card = Instance.new("Frame", gui)
Card.Name = "KeyCard"
Card.AnchorPoint = Vector2.new(0.5, 0.5)
Card.Position = UDim2.fromScale(0.5, 0.5)
Card.Size = UDim2.new(0, 410, 0, 270)
Card.BackgroundColor3 = Color3.fromRGB(8, 18, 41)
Card.BackgroundTransparency = 0.04
Card.BorderSizePixel = 0

local cardScale = Instance.new("UIScale", Card)
cardScale.Scale = 0.85
TweenService:Create(cardScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 14)
local cardStroke = Instance.new("UIStroke", Card)
cardStroke.Thickness = 2
cardStroke.Color = Color3.fromRGB(255, 255, 255)

local strokeGrad = Instance.new("UIGradient", cardStroke)
strokeGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(6, 182, 212)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(59, 130, 246)),
	ColorSequenceKeypoint.new(0.50, Color3.fromRGB(139, 92, 246)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(255, 138, 0)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(6, 182, 212)),
})

-- Header
local Header = Instance.new("Frame", Card)
Header.Size = UDim2.new(1, 0, 0, 62)
Header.BackgroundColor3 = Color3.fromRGB(5, 13, 33)
Header.BorderSizePixel = 0
Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 14)

local HeaderFix = Instance.new("Frame", Header)
HeaderFix.AnchorPoint = Vector2.new(0, 1)
HeaderFix.Position = UDim2.new(0, 0, 1, 0)
HeaderFix.Size = UDim2.new(1, 0, 0, 14)
HeaderFix.BackgroundColor3 = Color3.fromRGB(5, 13, 33)
HeaderFix.BorderSizePixel = 0

local HeaderLine = Instance.new("Frame", Header)
HeaderLine.AnchorPoint = Vector2.new(0, 1)
HeaderLine.Position = UDim2.new(0, 0, 1, 0)
HeaderLine.Size = UDim2.new(1, 0, 0, 1)
HeaderLine.BackgroundColor3 = Color3.fromRGB(24, 52, 108)
HeaderLine.BorderSizePixel = 0

local LogoWrap = Instance.new("Frame", Header)
LogoWrap.AnchorPoint = Vector2.new(0, 0.5)
LogoWrap.Position = UDim2.new(0, 16, 0.5, 0)
LogoWrap.Size = UDim2.new(0, 40, 0, 40)
LogoWrap.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
LogoWrap.BorderSizePixel = 0
Instance.new("UICorner", LogoWrap).CornerRadius = UDim.new(1, 0)
local logoGrad = Instance.new("UIGradient", LogoWrap)
logoGrad.Color = strokeGrad.Color

local LogoImg = Instance.new("ImageLabel", LogoWrap)
LogoImg.AnchorPoint = Vector2.new(0.5, 0.5)
LogoImg.Position = UDim2.fromScale(0.5, 0.5)
LogoImg.Size = UDim2.new(1, -4, 1, -4)
LogoImg.BackgroundColor3 = Color3.fromRGB(5, 13, 33)
LogoImg.Image = fetchAsset("logo.png", CONFIG.LOGO_URL)
LogoImg.ScaleType = Enum.ScaleType.Crop
Instance.new("UICorner", LogoImg).CornerRadius = UDim.new(1, 0)

local TitleLbl = Instance.new("TextLabel", Header)
TitleLbl.Position = UDim2.new(0, 66, 0, 12)
TitleLbl.Size = UDim2.new(1, -145, 0, 22)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Text = CONFIG.HUB_NAME
TitleLbl.Font = Enum.Font.GothamBlack
TitleLbl.TextSize = 18
TitleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
local titleGrad = Instance.new("UIGradient", TitleLbl)
titleGrad.Color = strokeGrad.Color

local SubLbl = Instance.new("TextLabel", Header)
SubLbl.Position = UDim2.new(0, 66, 0, 34)
SubLbl.Size = UDim2.new(1, -145, 0, 16)
SubLbl.BackgroundTransparency = 1
SubLbl.Text = "Key Verification System"
SubLbl.Font = Enum.Font.Gotham
SubLbl.TextSize = 11
SubLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
SubLbl.TextXAlignment = Enum.TextXAlignment.Left

-- Discord Button (Top Right)
local discordImg = fetchAsset("discord.png", CONFIG.DISCORD_ICON_URL)
local DiscordBtn = Instance.new("ImageButton", Header)
DiscordBtn.AnchorPoint = Vector2.new(1, 0.5)
DiscordBtn.Position = UDim2.new(1, -44, 0.5, 0)
DiscordBtn.Size = UDim2.new(0, 26, 0, 26)
DiscordBtn.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
DiscordBtn.BackgroundTransparency = (discordImg ~= "") and 1 or 0
DiscordBtn.Image = discordImg
DiscordBtn.ScaleType = Enum.ScaleType.Fit
DiscordBtn.AutoButtonColor = false
Instance.new("UICorner", DiscordBtn).CornerRadius = UDim.new(0, 6)
if discordImg == "" then
	local dl = Instance.new("TextLabel", DiscordBtn)
	dl.Size = UDim2.fromScale(1, 1)
	dl.BackgroundTransparency = 1
	dl.Text = "D"
	dl.Font = Enum.Font.GothamBlack
	dl.TextSize = 13
	dl.TextColor3 = Color3.new(1, 1, 1)
end

local CloseBtn = Instance.new("TextButton", Header)
CloseBtn.AnchorPoint = Vector2.new(1, 0.5)
CloseBtn.Position = UDim2.new(1, -12, 0.5, 0)
CloseBtn.Size = UDim2.new(0, 26, 0, 26)
CloseBtn.BackgroundColor3 = Color3.fromRGB(13, 28, 63)
CloseBtn.Text = "×"
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 15
CloseBtn.TextColor3 = Color3.fromRGB(203, 213, 225)
CloseBtn.AutoButtonColor = false
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)
Instance.new("UIStroke", CloseBtn).Color = Color3.fromRGB(24, 52, 108)

-- Key Input Box
local KeyLabel = Instance.new("TextLabel", Card)
KeyLabel.Position = UDim2.new(0, 20, 0, 80)
KeyLabel.Size = UDim2.new(1, -40, 0, 18)
KeyLabel.BackgroundTransparency = 1
KeyLabel.Text = "Enter your Key (24h access via LootLabs)"
KeyLabel.Font = Enum.Font.GothamMedium
KeyLabel.TextSize = 12
KeyLabel.TextColor3 = Color3.fromRGB(226, 232, 240)
KeyLabel.TextXAlignment = Enum.TextXAlignment.Left

local KeyBoxFrame = Instance.new("Frame", Card)
KeyBoxFrame.Position = UDim2.new(0, 20, 0, 104)
KeyBoxFrame.Size = UDim2.new(1, -40, 0, 40)
KeyBoxFrame.BackgroundColor3 = Color3.fromRGB(13, 28, 63)
KeyBoxFrame.BorderSizePixel = 0
Instance.new("UICorner", KeyBoxFrame).CornerRadius = UDim.new(0, 8)
local kbStroke = Instance.new("UIStroke", KeyBoxFrame)
kbStroke.Color = Color3.fromRGB(6, 182, 212)
kbStroke.Thickness = 1
kbStroke.Transparency = 0.35

local KeyBox = Instance.new("TextBox", KeyBoxFrame)
KeyBox.Position = UDim2.new(0, 12, 0, 0)
KeyBox.Size = UDim2.new(1, -24, 1, 0)
KeyBox.BackgroundTransparency = 1
KeyBox.Text = readSavedKey()
KeyBox.PlaceholderText = "Paste your key here..."
KeyBox.PlaceholderColor3 = Color3.fromRGB(100, 116, 139)
KeyBox.Font = Enum.Font.Code
KeyBox.TextSize = 13
KeyBox.TextColor3 = Color3.fromRGB(240, 249, 255)
KeyBox.TextXAlignment = Enum.TextXAlignment.Left
KeyBox.ClearTextOnFocus = false

-- Status Line
local StatusLbl = Instance.new("TextLabel", Card)
StatusLbl.Position = UDim2.new(0, 20, 0, 152)
StatusLbl.Size = UDim2.new(1, -40, 0, 22)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Text = (KeyBox.Text ~= "") and "Saved key loaded. Click Verify Key to continue." or "Click 'Get Key' to copy the 24h key link."
StatusLbl.Font = Enum.Font.Gotham
StatusLbl.TextSize = 11
StatusLbl.TextColor3 = Color3.fromRGB(125, 211, 252)
StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
StatusLbl.TextWrapped = true

-- Action Buttons Row
local VerifyBtn = Instance.new("TextButton", Card)
VerifyBtn.Position = UDim2.new(0, 20, 0, 188)
VerifyBtn.Size = UDim2.new(0.5, -26, 0, 40)
VerifyBtn.BackgroundColor3 = Color3.fromRGB(6, 182, 212)
VerifyBtn.Text = "Verify Key"
VerifyBtn.Font = Enum.Font.GothamBold
VerifyBtn.TextSize = 13
VerifyBtn.TextColor3 = Color3.fromRGB(5, 13, 33)
VerifyBtn.AutoButtonColor = false
Instance.new("UICorner", VerifyBtn).CornerRadius = UDim.new(0, 8)

local GetKeyBtn = Instance.new("TextButton", Card)
GetKeyBtn.Position = UDim2.new(0.5, 6, 0, 188)
GetKeyBtn.Size = UDim2.new(0.5, -26, 0, 40)
GetKeyBtn.BackgroundColor3 = Color3.fromRGB(139, 92, 246)
GetKeyBtn.Text = "Get Key (Copy Link)"
GetKeyBtn.Font = Enum.Font.GothamBold
GetKeyBtn.TextSize = 13
GetKeyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
GetKeyBtn.AutoButtonColor = false
Instance.new("UICorner", GetKeyBtn).CornerRadius = UDim.new(0, 8)

-- Footer Hint
local FooterLbl = Instance.new("TextLabel", Card)
FooterLbl.AnchorPoint = Vector2.new(0.5, 1)
FooterLbl.Position = UDim2.new(0.5, 0, 1, -10)
FooterLbl.Size = UDim2.new(1, -40, 0, 16)
FooterLbl.BackgroundTransparency = 1
FooterLbl.Text = "Need help? Click Discord icon above • " .. CONFIG.DISCORD_URL
FooterLbl.Font = Enum.Font.Gotham
FooterLbl.TextSize = 10
FooterLbl.TextColor3 = Color3.fromRGB(100, 116, 139)

-- RGB Running Animation
track(RunService.Heartbeat:Connect(function(dt)
	local rot = (strokeGrad.Rotation + dt * 55) % 360
	strokeGrad.Rotation = rot
	logoGrad.Rotation = (logoGrad.Rotation + dt * 90) % 360
	titleGrad.Rotation = (titleGrad.Rotation + dt * 40) % 360
end))

-- Events
track(CloseBtn.MouseButton1Click:Connect(cleanup))
track(DiscordBtn.MouseButton1Click:Connect(function()
	openDiscord()
	StatusLbl.TextColor3 = Color3.fromRGB(165, 180, 252)
	StatusLbl.Text = "Copied Discord link & opening app: " .. CONFIG.DISCORD_URL
	notify("Discord • Rick-Lab", "Copied invite: " .. CONFIG.DISCORD_URL)
end))

track(GetKeyBtn.MouseButton1Click:Connect(function()
	copyText(CONFIG.KEY_URL)
	StatusLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
	StatusLbl.Text = "Key link copied! Open it in your browser to get a 24h key."
	notify("Rick-Lab Hub", "Get Key link copied to clipboard!")
end))

local busy = false
local function setStatus(text, color)
	StatusLbl.TextColor3 = color or Color3.fromRGB(125, 211, 252)
	StatusLbl.Text = text
end

local function verifyAndLaunch(keyInput)
	if busy then return end
	local cleanKey = tostring(keyInput or ""):gsub("^%s*(.-)%s*$", "%1")
	if cleanKey == "" then
		setStatus("Please paste your key first, or click 'Get Key'.", Color3.fromRGB(251, 191, 36))
		return
	end
	busy = true
	VerifyBtn.Text = "Checking..."
	setStatus("Verifying key with Luarmor...", Color3.fromRGB(125, 211, 252))

	task.spawn(function()
		local api, apiErr = getLuarmorApi()
		if not api then
			setStatus("Setup needed: " .. tostring(apiErr), Color3.fromRGB(251, 191, 36))
			VerifyBtn.Text = "Verify Key"
			busy = false
			return
		end

		local okCheck, status = pcall(function()
			return api.check_key(cleanKey)
		end)
		if not okCheck or type(status) ~= "table" then
			setStatus("Network error while checking key. Try again.", Color3.fromRGB(248, 113, 113))
			VerifyBtn.Text = "Verify Key"
			busy = false
			return
		end

		if status.code == "KEY_VALID" then
			saveKey(cleanKey)
			getgenv_fn().script_key = cleanKey
			if status.data and status.data.auth_expire then
				getgenv_fn().LRM_SecondsLeft = math.max(0, status.data.auth_expire - os.time())
			end
			setStatus("Key valid! Launching Rick-Lab Hub...", Color3.fromRGB(52, 211, 153))
			task.wait(0.45)
			cleanup()
			pcall(function() api.load_script() end)
		else
			local code = tostring(status.code or "INVALID_KEY")
			local msgs = {
				KEY_EXPIRED = "Your key has expired. Click 'Get Key' to renew.",
				KEY_HWID_LOCKED = "Key is locked to another device (HWID mismatch).",
				KEY_INCORRECT = "Invalid key. Check your key and try again.",
				KEY_BANNED = "This key is blacklisted.",
			}
			setStatus(msgs[code] or ("Verification failed: " .. code), Color3.fromRGB(248, 113, 113))
			VerifyBtn.Text = "Verify Key"
			busy = false
		end
	end)
end

track(VerifyBtn.MouseButton1Click:Connect(function()
	verifyAndLaunch(KeyBox.Text)
end))
