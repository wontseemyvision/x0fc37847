-- Keeps Version 3 and the newest version ready on this computer, runs the one you chose in the settings, and swaps in changes by itself.
-- Stop it with _G.dsLiveStop()
-- A download stops every script until it is done (measured: 40 to 900 ms). So this goes online only when nothing is going on, and in small pieces.
local OWNER, REPO, BRANCH = "wontseemyvision", "x0fc37847", "main"
local REV = 2          -- pack.py counts it up whenever this file changes: a script started by an older loader fetches this one
local OWN = false          -- own.py writes true: the maker's own computer. Everything comes from the disk, never from the internet, and the newest version is the usual one
local T = _G.dsLiveTest or {}          -- only in tests: another address, shorter waits, other file names
local RAW = T.raw or string.format("https://raw.githubusercontent.com/%s/%s/%s/", OWNER, REPO, BRANCH)
local CFG = {
	every = T.every or (if OWN then 3 else 30),          -- seconds between two looks for something new
	gap = T.gap or 0.12,              -- rest between two pieces of a download
	quiet = T.quiet or 3,            -- nobody attacked for this long
	game = 4127666953,
	ending = "start_app()",          -- the script's last line: anything else came in cut off
	choice = "demonslayer_choice.txt", trying = "demonslayer_trying.txt", me = "demonslayer_live_loader.lua",
	screen = "demonslayer_screen.txt", fights = "demonslayer_fights.txt",          -- the pictures of the loading screen, and your last and best fight
	atLeast = 2.8,          -- the loading screen stays this long, so that its words can be read. The new version already works behind it
}
-- the two versions: where each is kept, and the files that belong to it
local BOTH = {
	["3"] = { file = "demonslayer_live.lua", id = "demonslayer_live_version.txt", own = "demonslayer_" },
	new = { file = "demonslayer_new.lua", id = "demonslayer_new_version.txt", own = "ds_new_" },
}
if OWN then          -- here the newest version keeps the usual files and Version 3 gets files of its own
	CFG.choice, CFG.trying, CFG.me = "demonslayer_own_choice.txt", "demonslayer_own_trying.txt", "demonslayer_own_loader.lua"
	CFG.screen, CFG.fights = "demonslayer_own_screen.txt", "demonslayer_own_fights.txt"
	BOTH = { ["3"] = { file = "demonslayer_v3.lua", id = "demonslayer_v3_id.txt", own = "ds_v3_" }, new = { file = "demonslayer.lua", id = "demonslayer_own_id.txt", own = "demonslayer_" } }
end
-- what Version 3 has learned about people, skills and weapons: the newest version starts with a copy
local LEARNED = { "switches", "menu", "mykeys", "players", "skills", "timing", "weapons" }
local PICS = {
	["3"] = { 244, 32, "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" },
	["new"] = { 282, 32, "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" },
	["up"] = { 218, 32, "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" },
	cursor = { 38, 42, "iVBORw0KGgoAAAANSUhEUgAAACYAAAAqCAYAAADf/ynVAAAD+ElEQVR42u2Wz0sjZxzGn/fHTCaj2UneQKO7ISJIz5ZcCgubHnpa8FBhjrK7h9JDKYXiueLBc68rvbuXhV7aP0BIaKl2T7qUHpSgUEPAriZ1kpn3fb+9REmtGzfqag95YJj3ZYaXz/t8n3e+A4w00kgj3ayy2ewTpdRfSqldpdST/wMTIyKmlNqt1+tUr9dpdnaWlFJPAbA7gwLAAUilFJ2qD+7ZXcFxAHJqasrrB7sA7vZERAwAn5mZSSml7p0Hu0vnWKVSkZOTk34mk8lfBHYO7tYyxwBIAONjY2MfvA2sHy4IgvfvHBGxcrns5PP5jO/7k4PAbtW5XsYcpdS9dDp9/zKw28zcGVg+n38nsNtyjpXL5aEcuwDus+t8p95azasuWiqVsLKyAiJ6CkBcxTk5KGOMMaaUgu/7IBrMWavV/jWvVqtgjGUBiKWlJVpeXr7WZs+H3x1Uyjdv3pyNHz16REopUkpRLpcjpRRls9m1QqEwBkD21rt+KRljA3f44sULLCwsnM0fP358uqFXAH4joh+std9prTkAznoL3uipVEo96HdsbW3tzJ1qtXrm3vT0dEsp9WkQBB9lMpkP0+n0/VwuFwBIXZLn/0hc9mcRRZGTTqdTAL4JggCbm5tYXFwEEbUBHB4fH4/Pz8/D8zw0Gg13Y2Mj0lr/wjmPfd+PiSiJokgvLS3Z9fV1GsaVQeGXSql0FEXjnuf9yhh70HvWttZ+DWBWCPHVzs4OgiBArVbD3NxcSwhRttZGWuuT4+PjDoAEgB4m/IMyRqf38fFxyzlfIKJNInpFRF9yzn/nnP9ERO3nz58DAB4+fIhSqZSx1ubjOO6kUql4WKBLwXqniDjnxDm3Wut6HMfPrLWfE9F2t9vtGmMOGWM/rq6uYmtrC7VaDXt7ezDGJK7rxs1mMwnD0AAww8JdVkpeLBbdVqvlxXE85jhOioik4zg8jmMQkZBSfiyE+J6IwBgDEe1LKT9pNpt/AoivAvUupaT9/X3rum4ipYy01ieO47QBtLTWfwshIs75z9bab4noDwAbAL6IouioUCiwSqVy6Yd5aMf6XQMgC4WCTJJEEBGz1jJrrTDGuI7jpI0xnpRScs61MSYyxrTa7fbJe3GszzUbhqFuNBrxxMREJ5/Pd46OjiLf9zuO40RJkkRCiI4xpqu1joUQCefcFotFCsOQrtqGxLu8tL29DQD08uVLe3h4aMMwJGOM3d3dJd/34boudTodY61NiKjreV734OBAv3792l4V7DptgpfLZdFoNGQURVJrLQDAdV3dbDaTXgnNjTTuq8BVKhUJwJ2amvJ6rccJw1AM27Rv0rH+NVjfmPqukUYaaaT3rX8AwQEbEoGZJFkAAAAASUVORK5CYII=" },
}
if _G.dsLiveStop then pcall(_G.dsLiveStop) end
local running, now, want, busy, trouble = true, nil, "3", nil, nil          -- now: "3" or "new", the one that runs. want: the one you chose
local curtain = {}          -- the loading screen, see below
local bad, card, status, job, steps = {}, nil, "starting", nil, {}
-- a pause that is never shorter than asked, whatever the clock or the pauses do (both skipped once in a real run)
local function rest(sec)
	local a, b = tick(), os.clock()
	repeat task.wait(0.05) until math.min(math.abs(tick() - a), math.abs(os.clock() - b)) >= sec
end
local function say(text) status = text print("demonslayer live: " .. text) end
local function slurp(f) local ok, s = pcall(function() return isfile(f) and readfile(f) or nil end) return ok and type(s) == "string" and s or nil end
local function put(f, s) return pcall(writefile, f, s) end
local function here() local ok, id = pcall(function() return game.JobId end) return ok and (job == nil or id == job) end          -- still on the same server
local function get(url)
	if OWN or not running or not here() then return nil end
	local ok, body = pcall(httpget, url)          -- no headers: Matcha answers with nothing when it gets a table of them
	return ok and type(body) == "string" and body or nil
end
if slurp(CFG.choice) == "new" or OWN and slurp(CFG.choice) ~= "3" then want = "new" end
-- a choice this loader made because something did not start. On the own computer only the button changes what is saved: the other version just helps out until the next start
local function instead(v) want, trouble = v, "It did not start, try later" if not OWN then put(CFG.choice, v) end end
if _G.dsLiveWant then want = _G.dsLiveWant _G.dsLiveWant = nil put(CFG.choice, want) end          -- Version 3's card started this loader
local stopped
_G.dsLiveStop = function() running = false if stopped then pcall(stopped) end _G.dsLiveStop, _G.dsLiveState, _G.dsLiveSwitch = nil, nil, nil end
_G.dsLiveState = function() return { version = now and slurp(BOTH[now].id), channel = now, want = want, status = status, busy = busy, steps = steps, drawing = curtain.failed } end
-- the card in both menus asks here
local blocked
_G.dsLiveSwitch = {
	rev = REV,
	on = function() return want == "new" end,
	set = function(on) if busy == "changing" or curtain.all then return end want, trouble = if on then "new" else "3", nil put(CFG.choice, want) end,
	note = function()
		if trouble then return "bad", trouble end
		if now and want ~= now then return "ready", if busy == "changing" then "Changing now" elseif busy == "loading" then "Getting it ready" else (if blocked() then "Getting it ready" else "Changing now") end
		return if want == "new" then "live" else "idle", if want == "new" then "On" else "Off"
	end,
}

-- WHEN ------------------------------------------------------------------------------------------------------------------------
-- UPDATES wait for the end of a battle, and for nothing else you do: not for the mouse, not for an open menu (the user, 2026-12-26). Only the eye, limb training and a bar
-- that is being played are finished first
local function calm()
	local ok, yes = pcall(function()
		local me = game:GetService("Players").LocalPlayer
		local tags = me and me:FindFirstChild("CombatTags")
		if not me or not me.Character or (tags and #tags:GetChildren() > 0) then return false end
		local eye, limb, fight = _G.demonEyeState and _G.demonEyeState(), _G.limbTrainState and _G.limbTrainState(), _G.fistParryState and _G.fistParryState()
		local bars = _G.barsState and _G.barsState()
		if fight and fight.dangerAt and tick() - fight.dangerAt < CFG.quiet then return false end
		return not (eye and (eye.eye or eye.out)) and not (limb and (limb.busy or limb.on)) and not (bars and bars.busy)
	end)
	return ok and yes and here()
end
-- YOUR OWN CLICK on the card never waits for a fight, whatever happens around you (the user, 2026-12-26: a stranger attacked, and the switch refused). Only the demon eye,
-- limb training and a bar that is being played are finished first, and in a fight not even those count
local function fighting()
	local ok, yes = pcall(function()
		local tags, fight = game:GetService("Players").LocalPlayer:FindFirstChild("CombatTags"), _G.fistParryState and _G.fistParryState()
		return (tags and #tags:GetChildren() > 0) or (fight and fight.dangerAt and tick() - fight.dangerAt < CFG.quiet) or false
	end)
	return ok and yes
end
function blocked()
	local ok, yes = pcall(function()
		local eye, limb, bars = _G.demonEyeState and _G.demonEyeState(), _G.limbTrainState and _G.limbTrainState(), _G.barsState and _G.barsState()
		return (eye and (eye.eye or eye.out)) or (limb and (limb.busy or limb.on)) or (bars and bars.busy) or false
	end)
	return ok and yes and not fighting()
end
-- waits until it has been calm for a moment, not just between two hits. False when it took too long or you chose otherwise
local function settle(long, menu, most, still)
	local since, from = nil, tick()
	while running and here() and tick() - from < most and (not still or still()) do
		if calm(menu) then since = since or tick() if tick() - since >= long then return true end else since = nil end
		task.wait(0.1)
	end
	return false
end

-- FILES -----------------------------------------------------------------------------------------------------------------------
-- whole and without a typing mistake, or not at all
local function check(text, id)
	if not text or #text < 1000 or string.sub(string.match(string.sub(text, -200), "^(.-)%s*$"), -#CFG.ending) ~= CFG.ending then return nil end
	if id and not string.find(text, 'local VERSION = "' .. id .. '"', 1, true) then return nil end
	local run = loadstring(text, "demonslayer")
	return type(run) == "function" and run or nil
end
local fresh = {}          -- a newer one that came in whole but has not run yet
local function saved(which) local id = slurp(BOTH[which].id) return if id and isfile(BOTH[which].file) then id else nil end
-- the card: "9 <id of version 3> <pieces> <length> <id of the newest> <pieces> <length>". It can be 5 minutes old, so only higher numbers count
local function look()
	if OWN then          -- install.py puts a new version next to the one that runs
		local id = slurp("demonslayer_next_id.txt")
		if id and id ~= saved("new") and not bad[id] and not (fresh.new and fresh.new.id == id) then local text = slurp("demonslayer_next.lua") if text then fresh.new = { id = id, text = text } end end
		return true
	end
	local d = get(RAW .. "d.txt" .. (if T.raw then "" else "?" .. math.floor(tick() / 30))) or ""          -- the number: otherwise GitHub hands out a copy up to 5 minutes old
	local n, a, ap, al, b, bp, bl = string.match(d, "^%s*(%d+) (%x+) (%d+) (%d+) (%x+) (%d+) (%d+)")
	n = tonumber(n)
	local s, sp, sl = string.match(d, "^%s*%d+ %x+ %d+ %d+ %x+ %d+ %d+ (%x+) (%d+) (%d+)%s*$")
	if n and (not card or n > card.n) then card = { n = n, ["3"] = { id = a, pieces = tonumber(ap), size = tonumber(al) }, new = { id = b, pieces = tonumber(bp), size = tonumber(bl) }, screen = s and { id = s, pieces = tonumber(sp), size = tonumber(sl) } } end
	return n ~= nil
end
-- one download, piece by piece, each one only at a calm moment
local function pull(c, menu, still)
	local got = {}
	for i = 1, c.pieces do
		local piece
		for try = 1, 3 do
			if not settle(0.1, menu, 600, still) then return nil end
			piece = get(RAW .. string.format("p/%s_%02d.txt", c.id, i))
			if piece and #piece > 0 and string.sub(piece, 1, 4) ~= "404:" then break end
			piece = nil
			task.wait(1.5 * try)
		end
		if not piece then return nil end
		got[i] = piece
		task.wait(if menu then 0.05 else CFG.gap)          -- a short breath, so the game does not stutter in one go
	end
	return table.concat(got)
end
-- brings version "which" onto this computer. menu: you are waiting for it, so an open menu is no reason to wait
local function fetch(which, menu, still)
	local c = card and card[which]
	if not c or bad[c.id] or saved(which) == c.id or (fresh[which] and fresh[which].id == c.id) then return saved(which) ~= nil or fresh[which] ~= nil end
	local text = pull(c, menu, still)
	if not text then return false end
	if #text ~= c.size or not check(text, c.id) then bad[c.id] = true return false end
	-- a version that never ran here is saved at once, an update only after it has shown that it works
	if saved(which) then fresh[which] = { id = c.id, text = text } else put(BOTH[which].file, text) put(BOTH[which].id, c.id) end
	return true
end
-- your switches go along: everything both versions know takes the value you had, the rest of each version's own settings stays as it was
local function carry(from, to)
	local a, b = BOTH[from].own, BOTH[to].own
	for _, n in ipairs(LEARNED) do if not isfile(b .. n .. ".txt") and isfile(a .. n .. ".txt") then local s = slurp(a .. n .. ".txt") if s then put(b .. n .. ".txt", s) end end end
	local old, new, have, out = slurp(a .. "switches.txt"), slurp(b .. "switches.txt"), {}, {}
	if old and new then
		for k, sep, v in string.gmatch(old, "(%w+)([=:~])(%w+)") do have[k .. sep] = v end
		for k, sep, v in string.gmatch(new, "(%w+)([=:~@])(%w+)") do out[#out + 1] = k .. sep .. (if k ~= "newest" and have[k .. sep] then have[k .. sep] else v) end
		if #out > 0 then put(b .. "switches.txt", table.concat(out, "\n") .. "\n") end
	end
	local place = slurp(a .. "menu.txt")          -- the menu opens where the other one was
	if place then put(b .. "menu.txt", place) end
end

-- YOUR FIGHTS -------------------------------------------------------------------------------------------------------------------
-- counts along with the defense, for the loading screen: parried, dodged, landed. It only reads
local fights = { last = nil, best = nil, seen = nil, cur = nil, at = 0 }
do
	local a, b, c, d, e, f = string.match(slurp(CFG.fights) or "", "^(%d+) (%d+) (%d+) (%d+) (%d+) (%d+)")
	if a then fights.last, fights.best = { tonumber(a), tonumber(b), tonumber(c) }, { tonumber(d), tonumber(e), tonumber(f) } end
end
function fights.done()
	local c = fights.cur
	fights.cur = nil
	if not c or c[1] + c[2] + c[3] < 3 then return end          -- a single hit is no fight
	fights.last = c
	if not fights.best or c[1] + c[3] > fights.best[1] + fights.best[3] then fights.best = c end
	local b = fights.best
	put(CFG.fights, string.format("%d %d %d %d %d %d", c[1], c[2], c[3], b[1], b[2], b[3]))
end
function fights.count()
	local s = _G.fistParryState and _G.fistParryState()
	s = s and s.stats
	if not s then fights.seen = nil return end
	local v, old = { tonumber(s.stopped) or 0, tonumber(s.dash) or 0, tonumber(s.landed) or 0 }, fights.seen
	fights.seen = v
	if old and v[1] >= old[1] and v[2] >= old[2] and v[3] >= old[3] then          -- less than before: it started again and counts from zero
		local more = v[1] - old[1] + v[2] - old[2] + v[3] - old[3]
		if more > 0 then
			fights.cur, fights.at = fights.cur or { 0, 0, 0 }, tick()
			for i = 1, 3 do fights.cur[i] += v[i] - old[i] end
		end
	end
	if fights.cur and tick() - fights.at > 15 and calm(true) then fights.done() end
end

-- THE LOADING SCREEN ------------------------------------------------------------------------------------------------------------
-- lies over the menu while the versions change behind it: no flicker, no half-drawn menu. The words come once it is solid and go before it fades, so they never lie over the menu
curtain = { on = false, a = 0, bar = 0, to = 0, tip = 0 }
local LOOK = { ["3"] = { panel = { 24, 14, 20 }, line = { 150, 74, 92 }, fill = { 226, 92, 112 } }, new = { panel = { 24, 25, 40 }, line = { 146, 138, 190 }, fill = { 182, 160, 244 } } }
local function mix(a, b, q) return Color3.fromRGB(a[1] + (b[1] - a[1]) * q, a[2] + (b[2] - a[2]) * q, a[3] + (b[3] - a[3]) * q) end
local function soft(v) v = math.clamp(v, 0, 1) return v * v * (3 - 2 * v) end
-- its pictures, one per line: name, width, height, data. Without them (still on their way) there are just the title and the bar
local scene
local function pictures()
	local id = card and card.screen and card.screen.id
	if scene and (not id or scene.id == id) then return scene end
	local s = slurp(CFG.screen)
	if not s or string.sub(s, -5) ~= "\nend\n" then return scene end
	local all, tips = { id = string.match(s, "^(%x+)\n") }, 0
	for n, w, h, d in string.gmatch(s, "(%w+) ([%d.]+) ([%d.]+) ([%w+/=]+)\n") do
		all[n] = { tonumber(w), tonumber(h), d }
		if string.match(n, "^tip%d+$") then tips += 1 end
	end
	all.tips = tips
	scene = all
	return scene
end
function curtain.remove()
	curtain.on, _G.dsCurtain, _G.dsHold, _G.dsVeil = false, nil, nil, nil
	if curtain.link then pcall(function() curtain.link:Disconnect() end) curtain.link = nil end
	for _, d in ipairs(curtain.all or {}) do pcall(function() d:Remove() end) end
	curtain.all = nil
end
stopped = curtain.remove
-- the mouse belongs to the loading screen: grab it anywhere and carry it, the menu behind it lies exactly there (it asks here in the same frame)
function curtain.place()
	local c = curtain
	local mouse, down = game:GetService("Players").LocalPlayer:GetMouse(), ismouse1pressed()
	local x, y = mouse.X, mouse.Y
	if down and not c.was and x >= c.at[1] and x < c.at[1] + c.at[3] and y >= c.at[2] and y < c.at[2] + c.at[4] then c.hand = { x - c.goal[1], y - c.goal[2] } end
	if not down then c.hand = nil end
	c.was = down
	if c.hand then c.goal[1], c.goal[2] = x - c.hand[1], y - c.hand[2] end
	return c.goal[1], c.goal[2], c.hand ~= nil
end
function curtain.draw(dt)
	dt = math.clamp(dt, 0, 0.1)
	local c = curtain
	local s = if c.follow and _G.dsAppState then _G.dsAppState() else nil
	-- it keeps the size your menu had. A menu that opens starts a touch smaller and grows: copying that made everything change size for a moment. Only a size that stands still counts
	local r = s and s.rect
	if r and s.open and r.w > 100 then
		c.same = if c.seen and c.seen[1] == r.w and c.seen[2] == r.h then (c.same or 0) + 1 else 0
		c.seen = { r.w, r.h }
		if c.same > 5 and (math.abs(r.w - c.goal[3]) > 1.5 or math.abs(r.h - c.goal[4]) > 1.5) then c.goal[3], c.goal[4], c.goal[5] = r.w, r.h, r.z end
	else c.same = 0 end
	curtain.place()
	-- let go beyond the edge of the screen: it glides back in, and the menu with it
	local cam = game:GetService("Workspace").CurrentCamera
	local v = cam and cam.ViewportSize
	local gliding = false
	if v and not c.hand then
		for i, size in ipairs({ v.X, v.Y }) do
			local space = math.max(size - c.at[i + 2], 0)
			local to, edge = c.goal[i], math.min(space / 2, 6)
			to = math.clamp(to, edge, space - edge)
			if math.abs(to - c.goal[i]) >= 0.5 then gliding = true end
			c.goal[i] = if math.abs(to - c.goal[i]) < 0.5 then to else c.goal[i] + (to - c.goal[i]) * (1 - math.exp(-dt * 14))
		end
	end
	c.at[1], c.at[2] = c.goal[1], c.goal[2]
	local k = 1 - math.exp(-dt * 14)
	for i = 3, 5 do c.at[i] += (c.goal[i] - c.at[i]) * k end
	-- it and the menu read the mouse one after the other, so in motion they never lie exactly on each other: then only one of the two may be seen.
	-- Moving, it is solid and the menu behind it is gone; dragged at the end, it hands over to the menu at once instead of fading over it
	local moving = c.hand ~= nil or gliding
	local was = c.a
	c.a = math.clamp(c.a + dt * (if c.on then 4.5 else -4), 0, 1)
	if c.gone then c.a = 0
	elseif moving and c.on then c.a = math.max(c.a, 0.5)
	elseif c.hand and was <= 0.5 then c.a, c.gone, _G.dsHold = 0, true, nil          -- the menu has been drawn under it once: no empty frame in between
	elseif moving and was >= 0.5 then c.a = math.max(c.a, 0.5) end
	_G.dsVeil = if c.a <= 0.5 and not (moving and c.on) then 1 elseif moving then 0 else 1 - soft((c.a - 0.5) / 0.2)
	c.bar += (c.to - c.bar) * (1 - math.exp(-dt * 4))
	c.q += (1 - c.q) * (1 - math.exp(-dt * 6))
	c.t += dt
	local a, q, x, y, w, h, z = soft(c.a / 0.5), soft((c.a - 0.5) / 0.5), c.at[1], c.at[2], c.at[3], c.at[4], c.at[5]
	local from, to = LOOK[c.from], LOOK[c.which]
	local function square(d, px, py, pw, ph, r, color, alpha)
		d.Position, d.Size, d.Corner, d.Color, d.Transparency, d.Visible = Vector2.new(math.floor(px + 0.5), math.floor(py + 0.5)), Vector2.new(math.floor(pw + 0.5), math.floor(ph + 0.5)), r, color, alpha, alpha > 0.01
	end
	square(c.panel, x, y, w, h, math.floor(20 * z + 0.5), mix(from.panel, to.panel, c.q), a)
	square(c.rim, x, y, w, h, math.floor(20 * z + 0.5), mix(from.line, to.line, c.q), a * 0.5)
	-- one picture per frame is unpacked, and each one fades in by itself: no frame has much to do
	for _, p in ipairs(c.pics) do if not p.ready then p.d.Data = base64decode(p.data) p.ready, p.data = true, nil break end end
	local function image(p, px, py, scale, alpha)
		if p.ready and c.t > p.wait then p.a = math.min(p.a + dt * 5, 1) end
		local v = soft(p.a) * alpha
		p.d.Size, p.d.Position, p.d.Transparency, p.d.Visible = Vector2.new(p.w * scale, p.h * scale), Vector2.new(px, py), v, v > 0.01
	end
	-- the scenery stands in the corners, as large as the window allows
	local m = math.min(w / 880, h / 580)
	for _, p in ipairs(c.art) do
		local up = (1 - soft(p.a)) * 10 * m
		image(p, if p.right then x + w - p.w * m - 1 else x + 1, if p.top then y + 1 - up else y + h - p.h * m - 1 + up, m, q * (if p.glow then 0.95 + 0.05 * math.sin(c.t * 2.4 + (if p.right then 1.7 else 0)) else 1))
	end
	-- the words stand below each other in the middle. They shrink together when the window is small
	local mid, high = x + w / 2, 0
	for _, r in ipairs(c.rows) do high += r.h end
	k = math.min(math.max(z, math.min(m, 1.35)), (w - 36) / 430, h * 0.56 / high)
	local at = y + h * 0.44 - high * k / 2
	for _, r in ipairs(c.rows) do
		if r.bar then
			local long = 230 * k
			square(c.track, mid - long / 2, at, long, 4 * k, 2, mix(from.line, to.line, c.q), q * 0.3)
			square(c.fill, mid - long / 2, at, math.max(long * c.bar, 4 * k), 4 * k, 2, mix(from.fill, to.fill, c.q), q)
		elseif r.line then
			square(c.line, mid - 28 * k, at + 6 * k, 56 * k, math.max(k, 1), 0, mix(from.line, to.line, c.q), q * 0.55 * soft((c.t - 0.6) * 3))
		end
		for _, p in ipairs(r) do image(p, mid + (p.x - (if p.left then 0 else p.w / 2)) * k, at + (1 - soft(p.a)) * 6 * k, k, q) end
		at += r.h * k
	end
	-- the menu's own cursor lies under this, and Roblox's too: this one is drawn on the same spot
	local mouse = game:GetService("Players").LocalPlayer:GetMouse()
	local over = mouse.X >= x and mouse.X < x + w and mouse.Y >= y and mouse.Y < y + h
	c.cursor.Position, c.cursor.Transparency, c.cursor.Visible = Vector2.new(math.floor(mouse.X + 0.5) - 11, math.floor(mouse.Y + 0.5) - 7), a, over and a > 0.01
end
function curtain.show(from, which, rect, title)
	curtain.remove()
	local c = curtain
	c.all, c.pics, c.art, c.rows, c.from, c.which, c.q, c.a, c.t, c.bar, c.to, c.follow, c.on = {}, {}, {}, {}, from, which, 0, 0, 0, 0, 0.15, true, true
	_G.dsCurtain = true          -- behind it the menus load their pictures faster: nobody sees those frames
	c.goal = { rect.x, rect.y, rect.w, rect.h, rect.z }
	c.at = { rect.x, rect.y, rect.w, rect.h, rect.z }
	c.hand, c.was, c.gone, c.same, c.seen = nil, true, nil, 0, nil
	if rect.held and ismouse1pressed() then local m = game:GetService("Players").LocalPlayer:GetMouse() c.hand = { m.X - rect.x, m.Y - rect.y } end          -- you are dragging the menu right now: it goes on
	_G.dsHold = curtain.place
	local function new(kind, z) local d = Drawing.new(kind) d.Visible = false d.ZIndex = z c.all[#c.all + 1] = d return d end
	c.panel, c.rim, c.track, c.fill, c.line = new("Square", 170), new("Square", 172), new("Square", 173), new("Square", 174), new("Square", 173)
	c.panel.Filled, c.rim.Filled, c.track.Filled, c.fill.Filled, c.line.Filled = true, false, true, true, true
	c.cursor = new("Image", 180)
	c.cursor.Data = base64decode(PICS.cursor[3])
	c.cursor.Size = Vector2.new(PICS.cursor[1], PICS.cursor[2])
	local P = pictures()
	local function pic(src, z, wait, more)
		local p = more or {}
		p.d, p.w, p.h, p.data, p.a, p.wait = new("Image", z), src[1], src[2], src[3], 0, wait
		c.pics[#c.pics + 1] = p
		return p
	end
	local function row(h, ...) local r = { ... } r.h = h c.rows[#c.rows + 1] = r return r end
	row(38, pic(PICS[title or which], 175, 0, { x = 0 }))
	row(if P then 30 else 4).bar = true
	if P then
		local best = fights.best and fights.last and fights.best[1] == fights.last[1] and fights.best[2] == fights.last[2] and fights.best[3] == fights.last[3] and fights.best[1] >= 10
		if fights.last then
			row(22, pic(P[(if best then "best" else "last") .. which], 175, 0.15, { x = 0 }))
			local numbers, names = row(42), row(24)
			for i = 1, 3 do
				local mid, s = (i - 2) * 118, tostring(math.min(fights.last[i], 9999))
				local step = P.n0[1] - 7          -- every digit is equally wide; 7 of it is empty edge
				for j = 1, #s do
					local n = P["n" .. string.sub(s, j, j)]
					numbers[#numbers + 1] = pic(n, 175, 0.15 + i * 0.07, { x = mid + (j - (#s + 1) / 2) * step })
				end
				names[i] = pic(P["l" .. i], 175, 0.2 + i * 0.07, { x = mid })
			end
			row(20).line = true
		end
		local n = math.random(1, math.max(P.tips, 1))
		if n == c.tip then n = n % P.tips + 1 end
		c.tip = n
		row(20, pic(P["say" .. which], 175, 0.4, { x = 0 }))
		row(48, pic(P["tip" .. n], 175, 0.45, { x = 0 }))
		for _, n in ipairs(if which == "new" then { "town1", "town2", "rope1", "rope2" } else { "lily1", "lily2" }) do
			c.art[#c.art + 1] = pic(P[n], 171, 0, { right = string.sub(n, -1) == "2", top = string.sub(n, 1, 4) == "rope", glow = string.sub(n, 1, 4) == "rope" })
		end
	end
	c.link = game:GetService("RunService").RenderStepped:Connect(function(dt)
		if not curtain.all or not here() then return end
		local ok, err = pcall(curtain.draw, type(dt) == "number" and dt or 0.016)
		if not ok then curtain.failed = tostring(err) end
	end)
end
function curtain.hide()
	curtain.to = 1
	local from = tick()
	while curtain.bar < 0.985 and tick() - from < 0.6 do task.wait() end          -- the bar arrives before it goes
	curtain.on, from = false, tick()
	while curtain.a > 0.01 and tick() - from < 3 do task.wait() end
	curtain.remove()
end

-- CHANGING ----------------------------------------------------------------------------------------------------------------------
local function app() local ok, s = pcall(function() return _G.dsAppState and _G.dsAppState() end) return ok and s or nil end
local function works() local s = app() return s ~= nil and s.failed == nil and _G.fistParryState ~= nil end
-- starts a version. Stopping and starting are two separate steps with a pause between them, in this loop and never inside a frame event: that crashed Matcha
local function start(which, run)
	if _G.dsAppStop then pcall(_G.dsAppStop) rest(0.5) end
	if not running or not here() then return false end
	local ok, err = pcall(run)
	local from = tick()
	while ok and running and here() and tick() - from < 4 and not (works() and tick() - from > 0.25) do task.wait(0.05) end
	return ok and works(), err
end
-- from the version that runs to "which", with the text of it already on this computer
local function change(which)
	local new = fresh[which]
	local id = if new then new.id else saved(which)
	local text = if new then new.text else slurp(BOTH[which].file)
	local run = check(text, id)
	if not run then
		if new then bad[new.id], fresh[which] = true, nil else pcall(delfile, BOTH[which].id) end          -- a damaged file is fetched again
		return false
	end
	busy = "changing"
	steps = { tick() }
	local function step(n) steps[#steps + 1] = string.format("%s %.2f", n, tick() - steps[1]) end
	local before, state = now, app()
	local open, switched = state ~= nil and state.open == true, before ~= nil and before ~= which
	local mine = open and pcall(curtain.show, before or which, which, state.rect, if switched or before == nil then nil else "up")
	local hurry = switched and fighting()          -- in a fight only what has to be: no tips to read, and the menu stays closed afterwards
	if mine then
		local from = tick()
		while curtain.a < 0.5 and tick() - from < 0.6 do task.wait() end
		-- behind it the old menu closes by itself, and the status bar fades instead of vanishing
		curtain.follow = false
		local hud = state.switches.hud
		state.switches.hud = false
		pcall(state.setOpen, false)
		curtain.to = 0.4
		rest(if hurry then 0.12 else 0.25)
		state.switches.hud = hud
	end
	step("closed")
	-- an update takes a last look before anything is switched off: a fight may have begun in this half second. Your own click goes on
	if before and not switched and not calm(true) then
		if mine then pcall(state.setOpen, true) pcall(curtain.hide) end
		busy = nil
		return nil
	end
	pcall(fights.count) pcall(fights.done)
	fights.seen = nil
	if switched then
		if _G.dsAppStop then pcall(_G.dsAppStop) rest(0.5) end          -- it saves its own settings while it stops
		pcall(carry, before, which)
	end
	local tries = tonumber(string.match(slurp(CFG.trying) or "", "^" .. which .. " (%d+)$")) or 0
	put(CFG.trying, which .. " " .. (tries + 1))
	step("carried")
	local ok, err = start(which, run)
	step("started")
	if not running or not here() then curtain.remove() busy = nil return nil end
	if ok then
		now = which
		if new then put(BOTH[which].file, text) put(BOTH[which].id, id) fresh[which] = nil end
		say("running " .. (if which == "new" then "the newest version" else "Version 3"))
	else
		bad[id], fresh[which] = true, nil
		say((if which == "new" then "the newest version" else "Version 3") .. " did not start" .. (if err then ": " .. string.sub(tostring(err), 1, 100) else ""))
		-- back to what ran before: the same version's last good copy, or the other version
		local back = if switched then before else which
		local again = check(slurp(BOTH[back].file))
		if not again and back ~= "3" then back, again = "3", check(slurp(BOTH["3"].file)) end
		now = nil
		if again and start(back, again) then now = back
		elseif OWN and back == "3" and running and here() then          -- Version 3 itself does not start: better the newest than nothing
			again = check(slurp(BOTH.new.file))
			if again and start("new", again) then now, back = "new", "new" end
		end
		if back ~= want then instead(back) end
	end
	put(CFG.trying, "")
	hurry = switched and (hurry or fighting())
	if mine and hurry then
		curtain.bar, curtain.to = 1, 1
		pcall(curtain.hide)
		step("shown")
		mine = false
	end
	if mine then
		curtain.to = 0.75
		local s = app()
		step("waiting " .. tostring(s and s.waiting))
		if s then
			pcall(s.setOpen, true)
			local pages, at = s.rect.pages or 6, nil
			if not switched then
				for i, k in ipairs(if pages == 7 then { "home", "defense", "attack", "missions", "training", "extras", "settings" } else { "home", "defense", "attack", "missions", "training", "settings" }) do if k == state.page then at = i end end
			end
			pcall(s.go, at or pages)          -- after your click the settings, the last page of both. After an update the page you were on
			curtain.follow = true
			-- until every picture is there and the menu has finished opening
			local from, still = tick(), 0
			while running and here() and tick() - from < 4 do
				task.wait()
				s = app()
				still = if s and s.waiting == 0 then still + 1 else 0
				if still > 3 and curtain.same > 5 and tick() - from > 0.35 then break end          -- complete, and at its full size
			end
		end
		step("ready")
		while running and here() and tick() - steps[1] < (if switched then CFG.atLeast else 1.2) and not fighting() do task.wait() end
		pcall(curtain.hide)
		step("shown")
	elseif switched and now == which and type(notify) == "function" and not T.raw then pcall(notify, "demonslayer", if which == "new" then "The newest version is on" else "Version 3 is on", 4) end
	busy = nil
	return ok
end

task.spawn(function()
	for _ = 1, 120 do if game.GameId ~= 0 then break end task.wait(0.5) end
	if game.GameId ~= CFG.game then say("not the demon slayer game, not starting") if running then _G.dsLiveStop() end return end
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
	job = game.JobId
	-- the newest version ended the script twice in a row while it was starting: Version 3 again, by itself
	if want == "new" and (tonumber(string.match(slurp(CFG.trying) or "", "^new (%d+)$")) or 0) >= 2 then
		instead("3")
		put(CFG.trying, "")
	end
	-- one of the two already runs (you clicked the card in Version 3): it simply goes on
	local s = app()
	if s and s.version then for k in pairs(BOTH) do if saved(k) == s.version then now = k end end end
	local lookedAt, triedAt, fails = -999, -999, 0
	pictures()
	local countedAt = 0
	while s and running and here() and not (now and want ~= now) and not settle(0.3, true, 60, function() return not now or want == now end) do end          -- something already defends you: even the first look online waits for the end of a fight
	if not s or calm(true) then if not now or want ~= now then look() lookedAt = tick() end end
	if s and s.version and not now and card then for k in pairs(BOTH) do if card[k].id == s.version then now = k end end end
	-- a copy of this loader, so it comes back by itself after a server change
	local kept = OWN or T.raw and not T.me
	local function keepMe()
		kept = true
		local me = get(RAW .. "a.lua")
		if me and string.find(me, "dsLiveStop", 1, true) and loadstring(me, "loader") then put(CFG.me, me) end
	end
	if not kept and (not s or calm(true)) then keepMe() end
	while running and here() do
		local ok, err = pcall(function()
			if not now then          -- nothing runs yet: nothing to be careful about, only to be quick
				if not card then look() lookedAt = tick() end
				local which = want
				if not saved(which) then busy = "loading" fetch(which, true, nil) busy = nil end
				if not saved(which) and saved("3") then which = "3" end
				-- an older copy may already run without me: that one is not stopped in a fight either
				if saved(which) and app() and not settle(1.5, false, 30) then return end
				if saved(which) then change(which) else task.wait(5) end
				return
			end
			if want ~= now then
				local which = want
				local function still() return want == which end
				if not saved(which) and not fresh[which] then
					if tick() - triedAt < 3 and trouble then return end
					triedAt, busy = tick(), "loading"
					if not card then look() lookedAt = tick() end
					local there = fetch(which, true, still)
					busy = nil
					if not there then if still() then want, trouble = now, if card then "It did not start, try later" else "No connection, try again" put(CFG.choice, want) end return end
				end
				if blocked() then return end
				if change(which) == false and want == which and now ~= which then instead(now or want) end
				return
			end
			if tick() - countedAt > 1 then countedAt = tick() pcall(fights.count) end
			-- looking for something new, and keeping the other version ready so that changing takes no time
			if tick() - lookedAt > CFG.every * math.min(1 + fails, 5) and calm() and settle(0.3, false, 5, function() return want == now end) then if not kept then keepMe() end lookedAt = tick() fails = if look() then 0 else fails + 1 end
			if card and tick() - triedAt > (T.again or 5) then
				for _, which in ipairs({ now, if now == "3" then "new" else "3" }) do
					local c = card[which]
					if want == now and not bad[c.id] and saved(which) ~= c.id and not (fresh[which] and fresh[which].id == c.id) then triedAt = tick() local was_ = now fetch(which, false, function() return want == was_ end) break end          -- one at a time, the one you use first: it is put in before the other one is fetched
				end
			end
			if card and not fresh[now] and card.screen and not bad[card.screen.id] and saved("3") and saved("new") and want == now and tick() - triedAt > (T.again or 5) and (not scene or scene.id ~= card.screen.id) then
				triedAt = tick()
				local c, was_ = card.screen, now
				local text = pull(c, false, function() return want == was_ end)
				if text then if #text == c.size and string.sub(text, 1, #c.id) == c.id and string.sub(text, -5) == "\nend\n" then put(CFG.screen, text) pictures() else bad[c.id] = true end end
			end
			if fresh[now] and settle(0.5, false, 5, function() return want == now end) then change(now) end
		end)
		if not ok then busy = nil curtain.remove() if status ~= tostring(err) then say("had an error: " .. string.sub(tostring(err), 1, 120)) end task.wait(2) end
		task.wait(0.25)
	end
	curtain.remove()
end)
