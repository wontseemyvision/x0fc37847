-- starts the newest version, looks for changes once in a while and swaps them in by itself. Stop it with _G.dsLiveStop()
local OWNER, REPO, BRANCH, FILE = "wontseemyvision", "x0fc37847", "main", "b.lua"
local T = _G.dsLiveTest or {}          -- only in tests: other addresses and shorter waits
local CFG = {
	newest = T.newest or string.format("https://api.github.com/repos/%s/%s/commits/%s", OWNER, REPO, BRANCH),
	script = T.script or string.format("https://raw.githubusercontent.com/%s/%s/%%s/%s", OWNER, REPO, FILE),
	loader = string.format("https://raw.githubusercontent.com/%s/%s/%s/a.lua", OWNER, REPO, BRANCH),
	every = T.every or 90,           -- seconds between two looks. GitHub allows 60 an hour per connection
	saved = T.saved or "demonslayer_live.lua", savedAs = T.savedAs or "demonslayer_live_version.txt",
	game = 4127666953,
	ending = "start_app()",          -- the script's last line: anything else came in cut off
}
if _G.dsLiveStop then pcall(_G.dsLiveStop) end
local running, now, bad = true, nil, {}          -- now: the version that runs
_G.dsLiveStop = function() running = false _G.dsLiveStop, _G.dsLiveState = nil, nil end
local status = "starting"
_G.dsLiveState = function() return { version = now, status = status } end
local function say(text) status = text print("demonslayer live: " .. text) end
local function get(url)
	local ok, body = pcall(httpget, url)          -- no headers: Matcha answers with nothing when it gets a table of them
	return ok and type(body) == "string" and body or nil
end
local function newest()
	local body = get(CFG.newest)
	return body and (string.match(body, "^%s*(%x+)%s*$") or string.match(body, '"sha"%s*:%s*"(%x+)"')) or nil
end
-- whole and without a typing mistake, or not at all
local function check(text)
	if not text or #text < 1000 then return nil, "download failed" end
	if string.sub(string.match(text, "^(.-)%s*$"), -#CFG.ending) ~= CFG.ending then return nil, "came in incomplete" end
	local run, err = loadstring(text, "demonslayer")
	if type(run) ~= "function" then return nil, "has an error: " .. string.sub(tostring(err), 1, 120) end
	return run
end
-- never in a fight, while you click, in the eye, during limb training or while you use the menu
local function calm()
	local ok, yes = pcall(function()
		local me = game:GetService("Players").LocalPlayer
		local tags = me and me:FindFirstChild("CombatTags")
		if not me or not me.Character or (tags and #tags:GetChildren() > 0) or ismouse1pressed() then return false end
		local app = _G.dsAppState and _G.dsAppState()
		local eye, limb = _G.demonEyeState and _G.demonEyeState(), _G.limbTrainState and _G.limbTrainState()
		return not (app and app.open) and not (eye and (eye.eye or eye.out)) and not (limb and (limb.busy or limb.on))
	end)
	return ok and yes
end
local function works()
	local ok, s = pcall(function() return _G.dsAppState and _G.dsAppState() end)
	return ok and s ~= nil and s.failed == nil
end
-- stopping and starting are two separate steps with a pause between them, in this loop and never inside a frame event: that crashed Matcha
local function swap(run)
	if _G.dsAppStop then pcall(_G.dsAppStop) task.wait(0.5) end
	local ok, err = pcall(run)
	task.wait(2)
	return ok and works(), err
end
task.spawn(function()
	for _ = 1, 120 do if game.GameId ~= 0 then break end task.wait(0.5) end
	if game.GameId ~= CFG.game then say("not the demon slayer game, not starting") _G.dsLiveStop() return end
	local waited = false
	for _ = 1, 1200 do          -- menus and loading screens have no character yet: wait up to 10 minutes
		if not running then return end
		local ok, there = pcall(function()
			local events, me = game:GetService("ReplicatedStorage"):FindFirstChild("EVENTS"), game:GetService("Players").LocalPlayer
			return events and events:FindFirstChild("Block") and me and me.Character
		end)
		if ok and there then if waited then task.wait(5) end break end          -- a server change is never disturbed while the game still loads
		waited = true
		task.wait(0.5)
	end
	-- a copy of this loader, so it comes back by itself after a server change
	if not T.newest then for _ = 1, 3 do local me = get(CFG.loader) if me and string.find(me, "dsLiveStop", 1, true) then pcall(writefile, "demonslayer_live_loader.lua", me) break end task.wait(2) end end
	local old          -- the last version that worked, to go back to
	if isfile(CFG.saved) and isfile(CFG.savedAs) then old = { id = readfile(CFG.savedAs), text = readfile(CFG.saved) } end
	local fails, ready, soon = 0, nil, false
	while running do
		local id = newest()
		fails = if id then 0 else fails + 1
		if not id and not now and old then id = old.id say("no connection, using the saved version") end
		if id and id ~= now and not bad[id] then
			local text = if old and old.id == id then old.text elseif ready and ready.id == id then ready.text else get(string.format(CFG.script, id))
			local run, why = check(text)
			if not run then
				if why ~= "download failed" then bad[id] = true end          -- a broken version is skipped, the next change is looked at again
				say("the new version " .. why .. (if now then ", the old one keeps running" else ""))
				if not now and old and old.id ~= id then id, text, run = old.id, old.text, check(old.text) end
			end
			if run then
				if now then status = "a new version is ready, waiting for a calm moment" end
				-- calm for a second and a half, not just between two hits. With nothing running yet there is nothing to wait for
				local since, asked, go = nil, tick(), _G.dsAppState == nil
				while running and not go and tick() - asked < CFG.every do
					if calm() then since = since or tick() go = tick() - since > 1.5 else since = nil end
					if not go then task.wait(0.2) end
				end
				if not running then return end
				local ok, err
				if go then ok, err = swap(run) end
				if not go then
					ready, soon = { id = id, text = text }, true          -- still busy: keep it, and look whether there is an even newer one
				elseif ok then
					local first = now == nil
					now = id
					if not old or old.id ~= id then pcall(writefile, CFG.saved, text) pcall(writefile, CFG.savedAs, id) end
					old = { id = id, text = text }
					say((if first then "running version " else "updated to version ") .. string.sub(id, 1, 7))
					if not first and type(notify) == "function" then pcall(notify, "demonslayer", "updated to the newest version", 4) end
				else
					bad[id] = true
					say("version " .. string.sub(id, 1, 7) .. " did not start" .. (if err then ": " .. string.sub(tostring(err), 1, 100) else "") .. (if old and old.id ~= id then ", going back" else ""))
					if old and old.id ~= id then local back = check(old.text) if back and swap(back) then now = old.id end end
				end
			end
		end
		local wait = CFG.every * math.min(1 + fails, 5)          -- no connection: look less often
		local from = tick()
		while running and not soon and tick() - from < wait do task.wait(0.5) end
		soon = false
	end
end)
