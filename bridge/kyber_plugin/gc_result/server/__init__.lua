local PLUGIN_BUILD = "2026-12-28n"
local GC_RESULT_PORT = 45702
local RESULT_VERSION = 1
local MIN_BOTS = 20
local DEFAULT_AIM_T1 = 2.5
local DEFAULT_AIM_T2 = 2.0
local BOT_TOPUP_INTERVAL = 10.0
local DEFAULT_BP_GRANT = 500
local START_DELAY = 12.0
local REPORT_DELAY = 2.5
local BLAST_KILL_TARGET = 100
local RUNAWAY_CAP_S = 3600.0
local LOAD_TIMEOUT_S = 15.0
local SYNTH_FAIL_S = 15.0
local REAL_LOAD_MIN_S = 2.0
local ADOPT_MIN_S = 5.0
local ECHO_MATCH_MIN_S = 60.0

local START_CMDS = {
	"Whiteshark.LobbyThreshold 1",
	"Whiteshark.SkipLobby 1",
	"Whiteshark.DisableStartupFlow 1",
	"Kyber.startgame",
	"startgame",
}

local START_CMDS_COOP = {
	"Whiteshark.LobbyThreshold 1",
}
local START_CMDS_COOP_FULL = {
	"Whiteshark.LobbyThreshold 1",
	"Kyber.startgame",
	"startgame",
}

local managed_mode = ""
local function is_coop_mode()
	return managed_mode == "Mode9" or managed_mode == "ModeDefend"
end

local stop_eor_override = nil

local function eor_suppressed()
	if stop_eor_override ~= nil then
		return stop_eor_override
	end
	return false
end

local function apply_stop_eor()
	local on = eor_suppressed()
	Console.Execute("Whiteshark.StopEOR " .. (on and "true" or "false"))
	print("gc_result: Whiteshark.StopEOR " .. (on and "true (capital-ship Supremacy)" or "false (natural EOR - " .. (managed_mode ~= "" and managed_mode or "pre-load") .. ")"))
end

local function run_start_cmds(pre_load)
	if pre_load == nil then pre_load = false end
	local cmds = START_CMDS
	if is_coop_mode() then
		cmds = pre_load and START_CMDS_COOP or START_CMDS_COOP_FULL
	end
	for _, c in ipairs(cmds) do
		Console.Execute(c)
	end
	apply_stop_eor()
end

local function jstr(s)
	s = tostring(s):gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\n', '\\n'):gsub('\r', '\\r'):gsub('\t', '\\t')
	return '"' .. s .. '"'
end

local function team_obj(t)
	return string.format(
		'{"score":%d,"kills":%d,"deaths":%d,"players":%d,'
		.. '"persist_score":%d,"persist_kills":%d,"persist_deaths":%d,"persist_assists":%d}',
		t.score, t.kills, t.deaths, t.players,
		t.persist_score, t.persist_kills, t.persist_deaths, t.persist_assists)
end

local function result_line(r)
	return table.concat({
		'{"type":"gc_result","v":', tostring(RESULT_VERSION),
		',"seq":', tostring(r.seq),
		',"map":', jstr(r.map),
		',"mode":', jstr(r.mode),
		',"teams":{"1":', team_obj(r.teams[1]), ',"2":', team_obj(r.teams[2]), '}',
		',"winner_team":', tostring(r.winner_team),
		',"reason":', jstr(r.reason),
		'}\n',
	})
end

local created_ok, created = pcall(function() return SocketManager.Create(GC_RESULT_PORT) end)
if not created_ok then
	print("gc_result: SocketManager.Create failed (" .. tostring(created)
		.. ") — another instance already owns the port; this one will not run.")
	return
end

local sock = created
print(string.format("gc_result: listening on 127.0.0.1:%d (build %s)", GC_RESULT_PORT, PLUGIN_BUILD))


local clients = {}
local level_name = ""
local mode_name = ""
local expected_level = nil
local pending_load = nil
local real_level = ""
local real_mode = ""
local match_armed = false
local managing = false
local result_seq = 0
local override_winner = nil
local target_bots_t1 = MIN_BOTS
local target_bots_t2 = MIN_BOTS
local team_label_1 = "team 1"
local team_label_2 = "team 2"
local bp_grant_t1 = DEFAULT_BP_GRANT
local bp_grant_t2 = DEFAULT_BP_GRANT
local human_team = 0
local human_teams = {}
local human_names = {}
local coop_defender = 0
local aim_t1 = DEFAULT_AIM_T1
local hero_prob = nil
local aim_t2 = DEFAULT_AIM_T2

local HeroGate = { mark = "kit_hero_", allow = { nil, nil }, seen = {}, count = 0, chat_at = -1000.0 }

function HeroGate.violates(kit_lower, allow)
	if allow == nil or type(kit_lower) ~= "string" then return false end
	if not string.find(kit_lower, HeroGate.mark, 1, true) then return false end
	for _, frag in ipairs(allow) do
		if string.find(kit_lower, frag, 1, true) then return false end
	end
	return true
end

function HeroGate.parse(spec)
	spec = string.lower(tostring(spec or "all"))
	if spec == "all" or spec == "" then return nil end
	local out = {}
	if spec == "none" then return out end
	for frag in string.gmatch(spec, "[^,]+") do
		if frag ~= "" then out[#out + 1] = frag end
	end
	return out
end

function HeroGate.reset()
	HeroGate.seen = {}
	HeroGate.count = 0
	HeroGate.chat_at = -1000.0
end


HeroGate.PRICE_DELAY_S = 15.0
HeroGate.LOCK_PRICE = 999999
HeroGate.COST_ASSET = "Online/BattlepointCostData"
HeroGate.saved = {}
HeroGate.price_task = nil
HeroGate.price_enabled = true
HeroGate.SIDE = {
	luke = 1, leia = 1, hansolo = 1, chewbacca = 1, lando = 1, rey = 1, yoda = 1, finn = 1,
	obiwan = 1, anakin = 1, bb8 = 1,
	bobafett = 2, bossk = 2, darthvader = 2, emperor = 2, kyloren = 2, maul = 2, iden = 2,
	phasma = 2, grievous = 2, dooku = 2, bb9e = 2 }
HeroGate.ALIAS = {
	darthvader = { "vader" }, bobafett = { "boba" }, kyloren = { "kylo" }, obiwan = { "kenobi" },
	emperor = { "palpatine" }, hansolo = { "han" }, chewbacca = { "chewie" } }

function HeroGate.norm(name)
	return (string.gsub(string.lower(tostring(name or "")), "[^%a%d]", ""))
end

function HeroGate.key_of(entry_name)
	local n = HeroGate.norm(entry_name)
	if n == "" then return nil end
	for key, _ in pairs(HeroGate.SIDE) do
		if string.find(n, key, 1, true) then return key end
	end
	for key, aliases in pairs(HeroGate.ALIAS) do
		for _, al in ipairs(aliases) do
			if string.find(n, al, 1, true) then return key end
		end
	end
	return nil
end

function HeroGate.allowed(key, allow)
	local side = HeroGate.SIDE[key]
	if side == nil then return true end
	local list = allow[side]
	if list == nil then return true end
	for _, frag in ipairs(list) do
		if string.find(HeroGate.norm(frag), key, 1, true) then return true end
		for _, al in ipairs(HeroGate.ALIAS[key] or {}) do
			if string.find(HeroGate.norm(frag), al, 1, true) then return true end
		end
	end
	return false
end

function HeroGate.write_prices(mode)
	local ok, res = pcall(function()
		local entries = ResourceManager.LookupDataContainer(HeroGate.COST_ASSET).HeroCostConfig[1].BattlepointHeroCostEntries
		local locked, restored, unknown, total = 0, 0, 0, #entries
		local first_names = {}
		for i = 1, total do
			local e = entries[i]
			local name = tostring(e.Hero)
			if #first_names < 3 then first_names[#first_names + 1] = name end
			if HeroGate.saved[i] == nil then HeroGate.saved[i] = { era = e.EraCost, none = e.NoneEraCost } end
			local key = HeroGate.key_of(name)
			if key == nil then unknown = unknown + 1 end
			local lock = (mode == "apply") and key ~= nil and not HeroGate.allowed(key, HeroGate.allow)
			if lock then
				e.EraCost = HeroGate.LOCK_PRICE
				e.NoneEraCost = HeroGate.LOCK_PRICE
				locked = locked + 1
			elseif HeroGate.saved[i].era ~= nil then
				e.EraCost = HeroGate.saved[i].era
				e.NoneEraCost = HeroGate.saved[i].none
				restored = restored + 1
			end
		end
		return string.format("%s: %d entries, locked %d, restored %d, unrecognised %d (first names: %s)",
			mode, total, locked, restored, unknown, table.concat(first_names, "|"))
	end)
	if not ok then res = "FAILED (" .. tostring(res) .. ")" end
	print("gc_result: herogate prices " .. res)
	return res
end

function HeroGate.price_tick(elapsed)
	local task = HeroGate.price_task
	if task == nil or elapsed < HeroGate.PRICE_DELAY_S then return end
	HeroGate.price_task = nil
	if task == "restore" and next(HeroGate.saved) == nil then return end
	return HeroGate.write_prices(task)
end

local topup_accum = 0.0
local start_accum = 0.0
local managed_elapsed = 0.0
local pending_start = false

local kill_tally = { [1] = 0, [2] = 0 }
local spawn_logs = 0
local report_pending = false
local report_accum = 0.0
local ground_end_sent = false

local GROUND_RESTART_DELAY_S = 10.0
local ground_restart_pending = false
local ground_restart_accum = 0.0

local last_snapshot = nil
local bots_t1, bots_t2 = 0, 0
local last_line = nil

local function empty_team()
	return { score = 0, deaths = 0, players = 0,
		persist_score = 0, persist_kills = 0, persist_deaths = 0, persist_assists = 0 }
end

local function snapshot()
	local players = PlayerManager.GetPlayers()
	if players == nil then return end
	local snap = { [1] = empty_team(), [2] = empty_team() }
	local b1, b2 = 0, 0
	for _, p in ipairs(players) do
		local team = p.team
		if team == 1 or team == 2 then
			snap[team].players = snap[team].players + 1
			if p.isBot then
				if team == 1 then b1 = b1 + 1 else b2 = b2 + 1 end
			end
			pcall(function()
				local t = snap[team]
				t.persist_score = t.persist_score + (tonumber(p.score) or 0)
				t.persist_kills = t.persist_kills + (tonumber(p.kills) or 0)
				t.persist_deaths = t.persist_deaths + (tonumber(p.deaths) or 0)
				t.persist_assists = t.persist_assists + (tonumber(p.assists) or 0)
			end)
		end
	end
	last_snapshot = snap
	bots_t1, bots_t2 = b1, b2
end

local function pick_winner(persist1, persist2)
	if persist1 ~= persist2 and (persist1 > 0 or persist2 > 0) then
		if persist1 > persist2 then return 1, "score" else return 2, "score" end
	end
	return 0, "no score"
end

local sock_dead = false

local function send_to(client, line)
	if sock_dead then return false end
	local ok = pcall(function() client.peer:Send(line) end)
	return ok
end

local function broadcast(line)
	if sock_dead then return end
	for i = #clients, 1, -1 do
		if not send_to(clients[i], line) then
			table.remove(clients, i)
		end
	end
end

local function accept_pending()
	if sock_dead then return end
	while true do
		local ok, peer = pcall(function() return sock:Accept() end)
		if not ok then sock_dead = true; return end
		if peer == nil then break end
		local client = { peer = peer, buf = "" }
		clients[#clients + 1] = client
		send_to(client, '{"type":"hello","build":' .. jstr(PLUGIN_BUILD) .. '}\n')
		if last_line ~= nil and not match_armed then
			send_to(client, last_line)
		end
		print("gc_result: GC connected")
	end
end

local function apply_bots()
	Console.Execute("AutoPlayers.ForceFillGameplayBotsTeam1 " .. tostring(target_bots_t1))
	Console.Execute("AutoPlayers.ForceFillGameplayBotsTeam2 " .. tostring(target_bots_t2))
	Console.Execute("AutoPlayers.ForceApplyGameplayBotsCount true")
	Console.Execute("AutoPlayers.AllowAddAutoFillPlayers false")
	Console.Execute("AutoPlayers.AllowRemoveAutoFillPlayers true")
	print(string.format("gc_result: bots apply — T1 target=%d (%s) | T2 target=%d (%s)",
		target_bots_t1, team_label_1, target_bots_t2, team_label_2))
end

local function bots_sample_log(tag)
	local players = PlayerManager.GetPlayers()
	if players == nil then return end
	local b1, b2, h1, h2 = 0, 0, 0, 0
	for _, p in ipairs(players) do
		if p.team == 1 then
			if p.isBot then b1 = b1 + 1 else h1 = h1 + 1 end
		elseif p.team == 2 then
			if p.isBot then b2 = b2 + 1 else h2 = h2 + 1 end
		end
	end
	print(string.format("gc_result: bots %s — T1 %s: %d bots +%d human (target %d) | T2 %s: %d bots +%d human (target %d)",
		tag, team_label_1, b1, h1, target_bots_t1, team_label_2, b2, h2, target_bots_t2))
end

local function apply_difficulty()
	Console.Execute("AutoPlayers.AimNoiseScaleTeam1 " .. tostring(aim_t1))
	Console.Execute("AutoPlayers.AimNoiseScaleTeam2 " .. tostring(aim_t2))
	print(string.format("gc_result: aim apply — T1 %.2f | T2 %.2f (lower = deadlier)", aim_t1, aim_t2))
	if hero_prob ~= nil then
		Console.Execute("AutoPlayers.HeroSpawnProbability_Gameplay " .. string.format("%.2f", hero_prob))
		print(string.format("gc_result: hero spawn probability -> %.2f", hero_prob))
	end
end


local function apply_bp_cap()
	Console.Execute("Whiteshark.MaximumBattlepoints 30000")
end

local function settings_dump(name)
	local ok, s = pcall(function() return Console.GetSettings(name) end)
	if not ok or s == nil then
		print("gc_result: settings " .. tostring(name) .. " — not found")
		return
	end
	local fields = {}
	local mok = pcall(function()
		for k, v in pairs(s) do
			if type(v) ~= "function" and type(v) ~= "userdata" and type(v) ~= "table" then
				fields[#fields + 1] = string.format("%s=%s", tostring(k), tostring(v))
			end
		end
	end)
	print(string.format("gc_result: settings %s | %s", name,
		(#fields > 0) and table.concat(fields, " ") or (mok and "(no scalar fields)" or "(not iterable)")))
end
local SETTINGS_HUNT = { "AutoPlayers", "Whiteshark" }

local function wanted_team_for(p)
	local by_id = human_teams[p.playerId]
	if by_id == 1 or by_id == 2 then return by_id end
	local by_name = human_names[string.lower(tostring(p.name))]
	if by_name == 1 or by_name == 2 then return by_name end
	if human_team == 1 or human_team == 2 then return human_team end
	return 0
end
local function any_team_pin_active()
	if human_team == 1 or human_team == 2 then return true end
	for _ in pairs(human_teams) do return true end
	for _ in pairs(human_names) do return true end
	return false
end
local human_team_warns = 0
local human_team_accum = 0.0
local HUMAN_TEAM_INTERVAL = 5.0
local function enforce_human_team(step)
	if not any_team_pin_active() then return end
	human_team_accum = human_team_accum + (step or 0.033)
	if human_team_accum < HUMAN_TEAM_INTERVAL then return end
	human_team_accum = 0.0
	local players = PlayerManager.GetPlayers()
	if players == nil then return end
	for _, p in ipairs(players) do
		pcall(function()
			local want = wanted_team_for(p)
			if not p.isBot and want ~= 0 and (p.team == 1 or p.team == 2) and p.team ~= want then
				local from = p.team
				local ok = pcall(function() p:SetTeam(want) end)
				if human_team_warns < 6 then
					human_team_warns = human_team_warns + 1
					print(string.format("gc_result: HUMAN re-team %d -> %d (%s) %s (if this keeps repeating, %s is the wrong team_one_faction for this level/mode)",
						from, want, tostring(p.name), ok and "" or "(SetTeam FAILED)",
						(want == 1) and team_label_1 or team_label_2))
				end
			end
		end)
	end
end


local function dump_surface(o, label)
	if o == nil then return end
	print(string.format("gc_result: probe %s | value=%s type=%s", label, tostring(o), type(o)))
	pcall(function()
		local mt = getmetatable(o)
		if mt == nil then return end
		local mk = {}
		for k, v in pairs(mt) do
			mk[#mk + 1] = (k == "__name") and ("__name=" .. tostring(v)) or (tostring(k) .. "(" .. type(v) .. ")")
		end
		table.sort(mk)
		print(string.format("gc_result: probe %s | metatable: %s", label, table.concat(mk, " ")))
		if type(mt.__index) == "table" then
			local im = {}
			for k in pairs(mt.__index) do im[#im + 1] = tostring(k) end
			table.sort(im)
			print(string.format("gc_result: probe %s | __index: %s", label, table.concat(im, " ")))
		end
	end)
end

local RESMGR_NAMES = {
	"gameplay/gamemodes/conquest/conquestgamemode",
	"gameplay/gamemodes/conquest/wsconquestgamemodesettings",
	"addons/mode1/gameplay/gamemodes/mode1",
	"gameplay/gamemodes/shared/wsgamemodesettings",
	"addons/mode1/gameplay/teams/pf_kitlimitations_mode1",
	"gameplay/gamemodes/shared/pf_kitlimitations_planetarybattles",
}
local HERO_FIELD_NAMES = {
	"Enabled", "MaxKitCount", "ApplyMaxKitCount", "TeamId", "Limitations", "MaxCount",
	"Heroes", "AllowHeroes", "HeroCount", "PLANETARY_BATTLES_HERO_COUNT_INITIAL",
	"PLANETARY_BATTLES_HERO_COUNT_LAST_PHASE",
}

local outcome_probe_ran = false
local function outcome_probe(tag)
	if outcome_probe_ran then return end
	outcome_probe_ran = true
	pcall(function()
		if EntityManager and EntityManager.GetList then
			for realm = 0, 3 do
				local ok, res = pcall(function() return EntityManager:GetList(realm) end)
				if ok and type(res) == "table" then
					local hist = {}
					for i = 1, math.min(#res, 1000) do
						local nm = "?"
						pcall(function()
							local m = getmetatable(res[i])
							nm = tostring((m and m.__name) or res[i].typeName or "?")
						end)
						hist[nm] = (hist[nm] or 0) + 1
					end
					local parts = {}
					for k, v in pairs(hist) do parts[#parts + 1] = k .. ":" .. v end
					table.sort(parts)
					print(string.format("gc_result: probe EntityManager:GetList(%d)@%s len=%d — %s",
						realm, tag, #res, table.concat(parts, " ")))
					if res[1] then dump_surface(res[1], "entity[1] realm" .. realm) end
				elseif not ok then
					print(string.format("gc_result: probe EntityManager:GetList(%d)@%s failed: %s", realm, tag, tostring(res)))
				end
			end
		end
		if ResourceManager and ResourceManager.LookupDataContainer then
			for _, nm in ipairs(RESMGR_NAMES) do
				local ok, c = pcall(function() return ResourceManager.LookupDataContainer(nm) end)
				if ok and c ~= nil then
					print(string.format("gc_result: probe LookupDataContainer(%q)@%s -> RESOLVED", nm, tag))
					dump_surface(c, "LDC " .. nm)
					local hits = {}
					for _, k in ipairs(HERO_FIELD_NAMES) do
						local rok, v = pcall(function() return c[k] end)
						if rok and v ~= nil then hits[#hits + 1] = k .. "=" .. tostring(v) end
					end
					if #hits > 0 then
						print(string.format("gc_result: probe LDC %q fields — %s", nm, table.concat(hits, "  ")))
					end
				end
			end
		end
	end)
end


local function emit_result()
	pending_load = nil
	result_seq = result_seq + 1
	local snap = last_snapshot or { [1] = empty_team(), [2] = empty_team() }
	local p1, p2 = snap[1].score, snap[2].score
	local winner, reason = pick_winner(p1, p2)
	if override_winner ~= nil then
		winner, reason = override_winner, "forced"
		override_winner = nil
	end
	if winner == 0 and mode_name == "Blast" and kill_tally[1] ~= kill_tally[2] then
		winner = (kill_tally[1] > kill_tally[2]) and 1 or 2
		reason = string.format("blast kills %d-%d", kill_tally[1], kill_tally[2])
	end
	local rep = {
		[1] = { score = p1, kills = kill_tally[1], deaths = snap[1].deaths, players = snap[1].players,
			persist_score = snap[1].persist_score, persist_kills = snap[1].persist_kills,
			persist_deaths = snap[1].persist_deaths, persist_assists = snap[1].persist_assists },
		[2] = { score = p2, kills = kill_tally[2], deaths = snap[2].deaths, players = snap[2].players,
			persist_score = snap[2].persist_score, persist_kills = snap[2].persist_kills,
			persist_deaths = snap[2].persist_deaths, persist_assists = snap[2].persist_assists },
	}
	last_line = result_line({
		seq = result_seq, map = level_name, mode = mode_name,
		teams = rep, winner_team = winner, reason = reason,
	})
	broadcast(last_line)
	print("gc_result: " .. last_line)
	managing = false
end

local function match_is_live()
	if level_name ~= "" then return true end
	local ok, players = pcall(function() return PlayerManager.GetPlayers() end)
	return ok and players ~= nil and #players > 0
end

local function human_spawned()
	local ok, players = pcall(function() return PlayerManager.GetPlayers() end)
	if not ok or players == nil then return false end
	for _, p in ipairs(players) do
		if not p.isBot and p.isSpawned then return true end
	end
	return false
end

local Boarding = (function()

local defused, kept = {}, {}
local function defuse(value)
	local ok = pcall(function()
		local mt = getmetatable(value)
		if defused[mt] then return end
		rawset(mt, "__gc", nil)
		assert(rawget(mt, "__gc") == nil)
		defused[mt] = true
		print("gc_result: boarding crash guard on for " .. tostring(rawget(mt, "__name")))
	end)
	if not ok then kept[#kept + 1] = value end
end

local function pos_of(p)
	local ok, x, y, z = pcall(function()
		local t = p:GetPosition()
		defuse(t)
		local trans = t.trans
		if type(trans) == "userdata" then defuse(trans) end
		return trans.x, trans.y, trans.z
	end)
	if ok and type(x) == "number" then return { x = x, y = y, z = z } end
	return nil
end

local function players()
	local ok, list = pcall(function() return PlayerManager.GetPlayers() end)
	if ok and list ~= nil then return list end
	return {}
end

local function dist(a, b)
	return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
end

local function nearest(point, list)
	local best = math.huge
	for _, other in ipairs(list) do best = math.min(best, dist(point, other)) end
	return best
end

local function log(text)
	print("gc_result: boarding - " .. text)
end

local function say(text)
	log(text)
	pcall(function() Console.Execute("Broadcast GALACTIC CONQUEST: " .. text) end)
end

local function at(x, y, z) return { x = x, y = y, z = z } end
local SHIPS = {
	dreadnought = { name = "Dreadnought", faction = "Republic", attacker = 1, arrival = at(691, 591, 1204),
		axis = { dx = 1.0, dz = 0.0 }, centre = at(691, 591, 1178.3), sets = {
		A = { defender = at(894, 591, 1234),
			obj = { at(805.0, 588.0, 1294.4), at(811.0, 588.0, 1291.1), at(816.5, 588.0, 1294.2) },
			entry = { at(767.6, 595.6, 1232.4), at(802.5, 595.6, 1198.6), at(831.2, 590.5, 1189.7) } } } },
	venator = { name = "Venator", faction = "CIS", attacker = 2, arrival = at(830, 624, -800), sets = {
		A = { defender = at(1008, 622, -775),
			obj = { at(895.0, 632.2, -633.1), at(914.8, 632.1, -597.3), at(932.2, 632.2, -636.6) },
			entry = { at(980.9, 632.1, -736.9), at(923.4, 632.1, -748.0), at(860.4, 632.1, -726.5) } },
		B = { defender = at(1008, 622, -835),
			obj = { at(895.0, 632.2, -966.9), at(914.8, 632.1, -1002.7), at(932.2, 632.2, -963.4) },
			entry = { at(980.9, 632.1, -863.1), at(924.3, 632.1, -859.5), at(853.0, 632.1, -878.6) } },
	} },
	dreadnoughtkashyyyk = { name = "Dreadnought (Kashyyyk)", faction = "Republic", attacker = 1, arrival = at(2144, 438, -404),
		axis = { dx = 1.0, dz = 0.0 }, centre = at(2144, 438, -429.7), sets = {
		A = { defender = at(2349, 438, -373),
			obj = { at(2259.3, 435.5, -311.8), at(2265.5, 435.5, -314.6), at(2271.3, 435.5, -312.1) },
			entry = { at(2222.0, 443.2, -374.5), at(2265.6, 443.2, -405.0), at(2283.5, 438.0, -406.5) } } } },
	venatorkashyyyk = { name = "Venator (Kashyyyk)", faction = "CIS", attacker = 2, arrival = at(1371, 446, -487),
		axis = { dx = -0.01, dz = 1.0 }, centre = at(1377.5, 446, -487), sets = {
		A = { defender = at(1347, 443, -306),
			obj = { at(1210.1, 453.5, -384.2), at(1170.1, 453.4, -401.7), at(1205.2, 453.5, -421.6) },
			entry = { at(1282.5, 453.4, -429.2), at(1295.9, 453.4, -440.5), at(1301.0, 453.4, -358.9), at(1362.9, 445.8, -339.5) } } } },
	dreadnoughtfelucia = { name = "Dreadnought (Felucia)", faction = "Republic", attacker = 1, arrival = at(530, 571, 612),
		axis = { dx = 0.844, dz = -0.536 }, centre = at(690.5, 571, 482.5), sets = {
		A = { defender = at(720, 571, 529),
			obj = { at(685.3, 568.1, 622.1), at(679.4, 568.1, 623.1), at(675.7, 568.1, 628.5) },
			entry = { at(637.2, 575.8, 544.3), at(610.9, 575.8, 595.4), at(641.1, 570.7, 527.8) } } } },
	venatorfelucia = { name = "Venator (Felucia)", faction = "CIS", attacker = 2, arrival = at(-363, 566, -463),
		axis = { dx = 1.0, dz = 0.0 }, sets = {
		A = { defender = at(-206, 563, -554),
			obj = { at(-386.2, 573.5, -664.3), at(-424.2, 573.4, -684.1), at(-418.3, 573.5, -644.0) },
			entry = { at(-378.5, 573.4, -561.2), at(-324.6, 573.4, -570.9), at(-299.3, 573.4, -614.9) } } } },
	firstorderjakku = { name = "First Order ship", faction = "Resistance", attacker = 1, arrival = at(-153, 1646, -90), sets = {
		A = { obj = { at(-268.7, 1650.0, -91.0) },
			entry = { at(-219.0, 1648.3, -48.1), at(-194.2, 1648.3, -89.9), at(-214.4, 1648.3, -142.1),
				at(-222.4, 1648.3, -144.5), at(-219.1, 1652.1, -109.7), at(-219.6, 1648.3, -36.4),
				at(-197.6, 1648.3, -142.8) } } } },
	mc85jakku = { name = "MC85", faction = "First Order", attacker = 2, arrival = at(-146, 1568, -711), sets = {
		A = { obj = { at(-250.0, 1564.0, -710.2) },
			entry = { at(-233.5, 1563.9, -743.0), at(-204.2, 1565.2, -719.8), at(-206.4, 1565.2, -679.7),
				at(-193.6, 1566.5, -722.5), at(-195.1, 1566.5, -694.9), at(-209.5, 1566.5, -651.2),
				at(-168.0, 1566.5, -723.1), at(-192.8, 1567.7, -708.8) } } } },
}
local function mirrored_set(set, ship)
	local len = math.sqrt(ship.axis.dx * ship.axis.dx + ship.axis.dz * ship.axis.dz)
	local ux, uz = ship.axis.dx / len, ship.axis.dz / len
	local a = ship.centre or ship.arrival
	local function flip(p)
		local along = (p.x - a.x) * ux + (p.z - a.z) * uz
		return at(math.floor((2 * (a.x + along * ux) - p.x) * 10 + 0.5) / 10, p.y,
			math.floor((2 * (a.z + along * uz) - p.z) * 10 + 0.5) / 10)
	end
	local out = { defender = flip(set.defender), arrival = flip(ship.arrival), mirrored = true, obj = {}, entry = {} }
	for _, p in ipairs(set.obj) do out.obj[#out.obj + 1] = flip(p) end
	for _, p in ipairs(set.entry) do out.entry[#out.entry + 1] = flip(p) end
	return out
end
for _, ship in pairs(SHIPS) do
	if ship.sets.B == nil and ship.axis ~= nil then ship.sets.B = mirrored_set(ship.sets.A, ship) end
end

local MAX_MOVE, SAFE, CALM, FAR, STUCK_S, PER_SWEEP = 350, 30, 40, 120, 15, 3
local ARRIVAL_RADIUS, ARRIVAL_NEEDED, ARRIVAL_WINDOW = 40, 3, 30
local ENTRY_RADIUS, ENTRY_NEEDED = 25, 2
local ON_SHIP_RADIUS, ON_SHIP_HEIGHT, ON_SHIP_NEEDED = 500, 60, 5
local BOT_BP = 5000

local config = nil
local now, run, side, defender_seen, arrival_seen, ship_seen, announced = 0, nil, {}, {}, {}, {}, {}
local queue, spawned, trail, cooldown = {}, {}, {}, {}
local share_acc, too_far, sweep_wait, auto_wait, bp_wait = 0, 0, 5, 15, 0
local FAIL_SPAWNS, FAIL_QUIET_S, END_DELAY_S, EMPTY_SPAWNS = 8, 20, 12, 4
local CUTSCENE_S, SAY_S = 12, 1
local boarding, last_aboard, ashore, ending, over = nil, 0, 0, nil, false
local aboard_spawns = 0
local empty_wait, empty_seen = 1, 0

local function needs_side(ship)
	return ship.sets.B ~= nil and ship.sets.A.defender ~= nil
end

local function points()
	local ship = SHIPS[run]
	if needs_side(ship) then return side[run] and ship.sets[side[run]] or nil end
	return ship.sets.A
end

local function reset()
	now, run, side, defender_seen, arrival_seen, ship_seen, announced = 0, nil, {}, {}, {}, {}, {}
	queue, spawned, trail, cooldown = {}, {}, {}, {}
	share_acc, too_far, sweep_wait, auto_wait, bp_wait = 0, 0, 5, 15, 0
	boarding, last_aboard, ashore, ending, over = nil, 0, 0, nil, false
	aboard_spawns = 0
	empty_wait, empty_seen = 1, 0
end

local function configure(a)
	reset()
	config = nil
	if a == nil or a[1] == "off" or a[4] == nil then return end
	config = {
		help = { tonumber(a[1]) == 1, tonumber(a[2]) == 1 },
		share = { tonumber(a[3]) or 50, tonumber(a[4]) or 50 },
	}
	log(string.format("ready: help T1=%s T2=%s, share %d/%d", tostring(config.help[1]), tostring(config.help[2]),
		config.share[1], config.share[2]))
end

local function helping()
	return run ~= nil and config.help[SHIPS[run].attacker]
end

local function ship_phase(id)
	if announced[id] then return end
	announced[id] = true
	boarding, last_aboard, ashore, aboard_spawns = id, now, 0, 0
	local ship = SHIPS[id]
	say("Capital ship phase - the " .. ship.faction .. " are boarding the " .. ship.name)
end

local function core_stage(id, how)
	if run ~= nil then return end
	ship_phase(id)
	run = id
	share_acc, too_far, sweep_wait, bp_wait, trail, cooldown = 0, 0, 5, 0, {}, {}
	log("core stage detected on the " .. SHIPS[id].name .. " (" .. how .. ")")
	say("Core phase on the " .. SHIPS[id].name .. (config.help[SHIPS[id].attacker]
		and (" - reinforcing the " .. SHIPS[id].faction .. " assault")
		or " - your assault, no bot support"))
end

local function read_side(id)
	local seen = defender_seen[id]
	while seen[1] ~= nil and now - seen[1].t > 45 do table.remove(seen, 1) end
	local a, b = 0, 0
	for _, entry in ipairs(seen) do
		if entry.side == "A" then a = a + 1 else b = b + 1 end
	end
	local which = (a >= 3 and a >= 2 * b and "A") or (b >= 3 and b >= 2 * a and "B") or nil
	if which ~= nil and side[id] ~= which then
		side[id] = which
		trail, cooldown = {}, {}
		log("cores are on side " .. which .. " of the " .. SHIPS[id].name)
	end
end

local function note_spawn(player)
	local p = pos_of(player)
	if p == nil then return end
	local team = player.team
	if boarding ~= nil then
		local ship = SHIPS[boarding]
		if math.abs(p.y - ship.arrival.y) <= ON_SHIP_HEIGHT and dist(p, ship.arrival) <= ON_SHIP_RADIUS then
			last_aboard, ashore = now, 0
			aboard_spawns = aboard_spawns + 1
		else
			ashore = ashore + 1
			if ashore == 1 then log("first spawn off the ship") end
		end
	end
	for id, ship in pairs(SHIPS) do
		if math.abs(p.y - ship.arrival.y) <= ON_SHIP_HEIGHT and dist(p, ship.arrival) <= ON_SHIP_RADIUS then
			local seen = ship_seen[id] or {}
			ship_seen[id] = seen
			seen[#seen + 1] = now
			while now - seen[1] > ARRIVAL_WINDOW do table.remove(seen, 1) end
			log(string.format("spawn team %s at (%.0f, %.0f, %.0f) on the %s", tostring(team), p.x, p.y, p.z, ship.name))
			if #seen >= ON_SHIP_NEEDED then ship_phase(id) end
		end
		if team ~= ship.attacker and needs_side(ship) then
			for name, set in pairs(ship.sets) do
				if dist(p, set.defender) <= 25 then
					defender_seen[id] = defender_seen[id] or {}
					table.insert(defender_seen[id], { t = now, side = name })
					read_side(id)
				end
			end
		end
		local front, gap, which = ship.arrival, dist(p, ship.arrival), "A"
		local other = ship.sets.B and ship.sets.B.arrival
		if other ~= nil and dist(p, other) < gap then front, gap, which = other, dist(p, other), "B" end
		if run == nil and team == ship.attacker and gap <= ARRIVAL_RADIUS then
			local seen = arrival_seen[id] or {}
			arrival_seen[id] = seen
			seen[#seen + 1] = { t = now, side = which }
			while now - seen[1].t > ARRIVAL_WINDOW do table.remove(seen, 1) end
			if #seen >= ARRIVAL_NEEDED then
				if other ~= nil and dist(other, ship.arrival) > 10 and side[id] == nil then
					local b = 0
					for _, entry in ipairs(seen) do if entry.side == "B" then b = b + 1 end end
					side[id] = (b * 2 > #seen) and "B" or "A"
					log("forward spawns put the cores on side " .. side[id] .. " of the " .. ship.name)
				end
				core_stage(id, "forward spawns")
			end
		end
	end
end

local function watch_entries()
	for id, ship in pairs(SHIPS) do
		local set = (not needs_side(ship) and ship.sets.A) or (side[id] and ship.sets[side[id]])
		if run == nil and set then
			local near = 0
			for _, p in ipairs(players()) do
				if p.team == ship.attacker and p.isAlive then
					local at = pos_of(p)
					if at ~= nil and nearest(at, set.entry) <= ENTRY_RADIUS then near = near + 1 end
				end
			end
			if near >= ENTRY_NEEDED then core_stage(id, "attackers at the entry points") end
		end
	end
end

local function positions(want)
	local out = {}
	for _, p in ipairs(players()) do
		if p.isAlive and want(p) then
			local at = pos_of(p)
			if at ~= nil then out[#out + 1] = at end
		end
	end
	return out
end

local function move_in(bot, straggler)
	local set = helping() and points()
	if not set or not bot.isAlive then return false end
	local from = pos_of(bot)
	if from == nil then return false end
	local humans = positions(function(p) return not p.isBot end)
	local best, gap = nil, -1
	for _, entry in ipairs(set.entry) do
		local g = nearest(entry, humans)
		if g > gap then best, gap = entry, g end
	end
	if best == nil or (straggler and (gap < SAFE or nearest(from, humans) < SAFE)) then return false end
	if dist(from, best) > MAX_MOVE then
		too_far = too_far + 1
		if too_far >= 5 then
			log("stopped: attackers are spawning far away, the ship assault is over")
			run, side, defender_seen = nil, {}, {}
		end
		return false
	end
	too_far = 0
	local n = math.floor(now * 3)
	local ok, err = pcall(function()
		bot:Teleport(best.x + (n % 3 - 1) * 1.5, best.y + 0.5, best.z + (math.floor(n / 3) % 3 - 1) * 1.5)
	end)
	if not ok then log("teleport failed: " .. tostring(err)) return false end
	log((straggler and "moved stuck bot " or "moved ") .. tostring(bot.name))
	return true
end

local function sweep_stragglers()
	local set = helping() and points()
	if not set then return end
	local attacker = SHIPS[run].attacker
	local humans = positions(function(p) return not p.isBot end)
	local foes = positions(function(p) return p.team ~= attacker and (p.team == 1 or p.team == 2) end)
	local seen, moved = {}, 0
	for _, bot in ipairs(players()) do
		if bot.isBot and bot.isAlive and bot.team == attacker then
			local name = tostring(bot.name)
			local at = pos_of(bot)
			seen[name] = true
			if at ~= nil then
				local d = nearest(at, set.obj)
				local samples = trail[name] or {}
				trail[name] = samples
				samples[#samples + 1] = { t = now, d = d }
				while #samples > 1 and now - samples[2].t >= STUCK_S do table.remove(samples, 1) end
				local oldest = samples[1]
				if moved < PER_SWEEP and now - oldest.t >= STUCK_S - 1 and d > FAR and oldest.d - d < 10
						and (cooldown[name] or 0) <= now and nearest(at, foes) > CALM and nearest(at, humans) >= SAFE
						and move_in(bot, true) then
					moved = moved + 1
					cooldown[name] = now + 45
					trail[name] = nil
				end
			end
		end
	end
	for name in pairs(trail) do if not seen[name] then trail[name] = nil end end
end

local function on_spawn(player)
	if config == nil or player == nil then return end
	spawned[#spawned + 1] = { player = player, wait = 1.0 }
	if player.isBot and helping() and player.team == SHIPS[run].attacker then
		share_acc = share_acc + config.share[player.team]
		if share_acc >= 100 then
			share_acc = share_acc - 100
			queue[#queue + 1] = { bot = player, wait = 1.5 }
		end
	end
end

local function nobody_aboard()
	local ship = SHIPS[boarding]
	for _, p in ipairs(players()) do
		if p.isAlive then
			local at = pos_of(p)
			if at ~= nil and math.abs(at.y - ship.arrival.y) <= ON_SHIP_HEIGHT
					and dist(at, ship.arrival) <= ON_SHIP_RADIUS then
				return false
			end
		end
	end
	return true
end

local function announce_failed()
	local ship = SHIPS[boarding]
	broadcast('{"type":"ship_failed","attacker_team":' .. ship.attacker .. '}\n')
	local humans = {}
	for _, p in ipairs(players()) do
		if not p.isBot then humans[p.team] = true end
	end
	local verdict = ""
	if humans[ship.attacker] and not humans[3 - ship.attacker] then
		verdict = "DEFEAT - "
	elseif humans[3 - ship.attacker] and not humans[ship.attacker] then
		verdict = "VICTORY - "
	end
	say(verdict .. "Boarding failed, the " .. ship.name .. " holds.")
	ending = { wait = END_DELAY_S }
end

local function boarding_failed(after, hold)
	if over or boarding == nil then return end
	over, run, queue = true, nil, {}
	log("boarding failed on the " .. SHIPS[boarding].name)
	if after == nil then
		announce_failed()
	else
		ending = { wait = after, announce = true, hold = hold }
	end
end

local function core_now()
	if over or config == nil or boarding == nil or run ~= nil then return end
	core_stage(boarding, "the game's own log")
end

local function lost()
	boarding_failed(SAY_S, CUTSCENE_S - SAY_S)
end

local function update(step)
	if config == nil then return end
	now = now + step
	if ending ~= nil then
		ending.wait = ending.wait - step
		if ending.wait <= 0 then
			if ending.announce then
				local hold = ending.hold
				announce_failed()
				ending.wait = hold
			else
				ending = nil
				return "restart"
			end
		end
	end
	if over then return end
	for i = #spawned, 1, -1 do
		local item = spawned[i]
		item.wait = item.wait - step
		if item.wait <= 0 then
			table.remove(spawned, i)
			pcall(note_spawn, item.player)
		end
	end
	if boarding ~= nil and ashore >= FAIL_SPAWNS and now - last_aboard >= FAIL_QUIET_S then
		boarding_failed()
		return
	end
	if boarding ~= nil and ashore >= EMPTY_SPAWNS then
		empty_wait = empty_wait - step
		if empty_wait <= 0 then
			empty_wait = 1
			empty_seen = nobody_aboard() and empty_seen + 1 or 0
			if empty_seen >= 2 then
				boarding_failed()
				return
			end
		end
	else
		empty_seen = 0
	end
	for i = #queue, 1, -1 do
		local item = queue[i]
		item.wait = item.wait - step
		if item.wait <= 0 then
			table.remove(queue, i)
			pcall(move_in, item.bot, false)
		end
	end
	auto_wait = auto_wait - step
	if auto_wait <= 0 then
		auto_wait = 2
		if run == nil then pcall(watch_entries) end
	end
	if not helping() then return end
	sweep_wait = sweep_wait - step
	if sweep_wait <= 0 then
		sweep_wait = 5
		pcall(sweep_stragglers)
	end
	bp_wait = bp_wait - step
	if bp_wait <= 0 then
		bp_wait = 2
		for _, p in ipairs(players()) do
			if p.isBot and p.team == SHIPS[run].attacker then
				pcall(function() if p.battlepoints < BOT_BP then p:SetBattlepoints(BOT_BP) end end)
			end
		end
	end
end

return { configure = configure, reset = reset, update = update, spawned = on_spawn, lost = lost, core = core_now }
end)()


local function split_ws(s)
	local out = {}
	for w in s:gmatch("%S+") do out[#out + 1] = w end
	return out
end

local function clamp_bots(v)
	local n = tonumber(v)
	if n == nil then return MIN_BOTS end
	return math.max(1, math.floor(n))
end

local function clamp_bp(v)
	return math.max(0, math.floor(tonumber(v) or DEFAULT_BP_GRANT))
end

local Waiting = { accum = 0.0, wait = 5.0, done = false }

function Waiting.update(step)
	if Waiting.done then return end
	Waiting.accum = Waiting.accum + step
	if Waiting.accum < Waiting.wait then return end
	Waiting.accum = 0.0
	local list = PlayerManager.GetPlayers()
	if list == nil then return end
	for _, p in ipairs(list) do
		if not p.isBot then
			Console.Execute("Broadcast GALACTIC CONQUEST: Server ready. Return to the Galactic Conquest program to start a battle.")
			Waiting.done = true
			return
		end
	end
end

local function handle_command(line)
	local verb, rest = line:match("^(%S+)%s*(.-)%s*$")
	if verb == nil then return end
	local a = split_ws(rest)

	if verb == "load" then
		Waiting.done = true
		local lvl, mode = a[1], a[2] or ""
		if lvl == nil then return end
		Boarding.configure(nil)
		if match_armed and level_name ~= "" and lvl ~= level_name then
			print("gc_result: new load while a result was still owed for " .. level_name .. " — emitting it first")
			pcall(emit_result)
			match_armed = false
		end
		if a[3] and a[4] then
			target_bots_t1 = clamp_bots(a[3])
			target_bots_t2 = clamp_bots(a[4])
			if a[5] then aim_t1 = tonumber(a[5]) or aim_t1 end
			if a[6] then aim_t2 = tonumber(a[6]) or aim_t2 end
		end
		local duplicate_load = managing and match_armed and level_name ~= "" and level_name == lvl
		expected_level = lvl
		managed_mode = mode
		match_armed = true
		managing = true
		ground_end_sent = false
		hero_prob = nil
		HeroGate.allow = { nil, nil }
		HeroGate.price_task = nil
		HeroGate.reset()
		ground_restart_pending = false
		ground_restart_accum = 0.0
		human_teams = {}
		human_names = {}
		local live = match_is_live()
		local already_there = live and ((real_level == lvl and real_mode == mode) or duplicate_load)
		pending_load = already_there and nil or { level = lvl, mode = mode, accum = 0, synthetic = false }
		print(string.format("gc_result: load %s %s (bots %d/%d aim %.2f/%.2f) match_live=%s%s",
			lvl, mode, target_bots_t1, target_bots_t2, aim_t1, aim_t2,
			tostring(live), already_there and " (already on this level)" or ""))
		broadcast(string.format('{"type":"load_ack","running":%s,"level":%s,"mode":%s}\n',
			tostring(live), jstr(lvl), jstr(mode)))
		if not live then
			print("gc_result: LoadLevel has no running match to act on — the player must start "
				.. "an Arcade / Instant Action match first (offline), or Host (online).")
		end
		run_start_cmds(true)
		if duplicate_load and live then
			print("gc_result: duplicate load of " .. lvl .. " while it is already live — NOT reloading the level (that crashed the game)")
		else
			Console.Execute("LoadLevel " .. lvl .. " " .. mode)
		end
		if already_there then
			apply_bp_cap()
			apply_bots()
			apply_difficulty()
			level_name, mode_name = lvl, mode
			broadcast('{"type":"level","map":' .. jstr(lvl) .. ',"mode":' .. jstr(mode) .. '}\n')
		end
	elseif verb == "shipfailed" then
		pcall(Boarding.lost)
	elseif verb == "corestage" then
		pcall(Boarding.core)
	elseif verb == "boarding" then
		Boarding.configure(a)
	elseif verb == "autoend" then
		print("gc_result: autoend ignored — no time/kill cap in this build")
	elseif verb == "bots" then
		target_bots_t1 = clamp_bots(a[1])
		target_bots_t2 = clamp_bots(a[2] or a[1])
		apply_bots()
	elseif verb == "label" then
		local t = tonumber(a[1])
		local text = rest:match("^%s*%S+%s+(.-)%s*$") or ""
		if t == 1 then team_label_1 = text ~= "" and text or team_label_1
		elseif t == 2 then team_label_2 = text ~= "" and text or team_label_2 end
		print(string.format("gc_result: label — T1=%s T2=%s", team_label_1, team_label_2))
	elseif verb == "bp" then
		bp_grant_t1 = clamp_bp(a[1])
		bp_grant_t2 = clamp_bp(a[2] or a[1])
		print(string.format("gc_result: bp floor -> %d / %d", bp_grant_t1, bp_grant_t2))
	elseif verb == "bpmax" then
		print("gc_result: bpmax ignored — BP control does not work in this KYBER build")
	elseif verb == "humanteam" then
		human_team = math.floor(tonumber(a[1]) or 0)
		if human_team ~= 1 and human_team ~= 2 then human_team = 0 end
		human_team_accum = HUMAN_TEAM_INTERVAL
		print(string.format("gc_result: human team -> %s", human_team == 0 and "unset" or tostring(human_team)))
	elseif verb == "teamid" then
		local id = tonumber(a[1])
		local team = math.floor(tonumber(a[2]) or 0)
		if id == nil then
			print("gc_result: teamid needs a numeric player id — ignored: " .. rest)
		elseif team == 1 or team == 2 then
			human_teams[id] = team
			human_team_accum = HUMAN_TEAM_INTERVAL
			print(string.format("gc_result: team pin — id %d -> team %d", id, team))
		else
			human_teams[id] = nil
			print(string.format("gc_result: team pin cleared — id %d", id))
		end
	elseif verb == "teamname" then
		local team = math.floor(tonumber(a[1]) or 0)
		local name = rest:match("^%s*%S+%s+(.-)%s*$") or ""
		if name == "" or (team ~= 1 and team ~= 2) then
			print("gc_result: teamname needs a team and a player name — ignored: " .. rest)
		else
			human_names[string.lower(name)] = team
			human_team_accum = HUMAN_TEAM_INTERVAL
			print(string.format("gc_result: team pin — %s -> team %d", name, team))
		end
	elseif verb == "herogate" then
		if a[1] == "off" then
			HeroGate.allow = { nil, nil }
			HeroGate.price_task = "restore"
			print("gc_result: herogate off")
		else
			HeroGate.allow = { HeroGate.parse(a[1]), HeroGate.parse(a[2]) }
			HeroGate.reset()
			local noprice = (a[3] == "noprice")
			HeroGate.price_task = noprice and "restore" or "apply"
			local function show(g) return g == nil and "all" or (#g == 0 and "none" or table.concat(g, ",")) end
			print(string.format("gc_result: herogate (report only) team1=%s team2=%s", show(HeroGate.allow[1]), show(HeroGate.allow[2])))
		end
	elseif verb == "herolock" or verb == "herohash" then
		print("gc_result: " .. verb .. " ignored (no unit-buying system)")
	elseif verb == "coopdef" then
		coop_defender = math.floor(tonumber(a[1]) or 0)
		print("gc_result: coop defender team -> " .. tostring(coop_defender))
	elseif verb == "stopeor" then
		local v = tostring(a[1] or "")
		if v == "auto" or v == "" then
			stop_eor_override = nil
		else
			stop_eor_override = (v == "1" or v == "true")
		end
		apply_stop_eor()
		print("gc_result: StopEOR override -> " .. (stop_eor_override == nil and "auto (capital-ship Supremacy only)" or tostring(stop_eor_override)))
	elseif verb == "settings" then
		if a[1] then settings_dump(a[1]) else for _, n in ipairs(SETTINGS_HUNT) do settings_dump(n) end end
	elseif verb == "probe" then
		outcome_probe_ran = false
		outcome_probe("cmd")
	elseif verb == "start" then
		if is_coop_mode() and human_spawned() then
			print("gc_result: start — co-op match already spawned; not forcing")
		else
			run_start_cmds(false)
			print("gc_result: start (lobby cvars re-run)")
		end
		pending_start = false
	elseif verb == "diff" then
		aim_t1 = tonumber(a[1]) or aim_t1
		aim_t2 = tonumber(a[2]) or aim_t1
		apply_difficulty()
	elseif verb == "say" then
		if rest ~= "" then pcall(function() Console.Execute("Broadcast " .. rest) end) end
	elseif verb == "groundwin" then
		local n = math.floor(tonumber(a[1]) or 0)
		if (n == 1 or n == 2) and not ground_end_sent then
			ground_end_sent = true
			print("gc_result: groundwin -> Kyber.endgameteam" .. tostring(n) .. " (skipping the capital-ship phase)")
			pcall(function() Console.Execute("Kyber.endgameteam" .. tostring(n)) end)
			ground_restart_pending = true
			ground_restart_accum = 0.0
		elseif ground_end_sent then
			print("gc_result: groundwin ignored — already ended this match")
		else
			print("gc_result: groundwin needs team 1 or 2 (got " .. tostring(a[1]) .. ")")
		end
	elseif verb == "end" then
		local w = tonumber(a[1])
		if w == 1 or w == 2 then override_winner = w end
		print("gc_result: end match (winner " .. tostring(a[1] or "by tally") .. ")")
		if match_armed then
			emit_result()
			match_armed = false
		end
		Console.Execute("Restart")
	elseif verb == "heroprob" then
		local v = tonumber(a[1])
		if v ~= nil then
			hero_prob = math.max(0.0, math.min(1.0, v))
			apply_difficulty()
		end
	elseif verb == "restart" then
		print("gc_result: restart — match over, skipping the natural end-of-round sequence")
		managing = false
		match_armed = false
		Console.Execute("Restart")
	elseif verb == "testeor" then
		print("gc_result: testeor -> Console.Execute(\"endofround\") [diagnostic, no result emitted]")
		local ok, err = pcall(function() Console.Execute("endofround") end)
		if not ok then
			print("gc_result: testeor FAILED: " .. tostring(err))
		end
	elseif verb == "hero" then
		local asset_path = tostring(a[1] or "")
		if asset_path == "" then
			print("gc_result: hero needs an asset path, e.g. hero Gameplay/Kits/Hero/DarthVader/Kit_Hero_DarthVader")
		else
			local players = PlayerManager.GetPlayers()
			local target = nil
			if players ~= nil then
				for _, p in ipairs(players) do
					if not p.isBot then
						target = p
						break
					end
				end
			end
			if target == nil then
				print("gc_result: hero " .. asset_path .. " — no human player found (not in a live match?)")
			else
				print("gc_result: hero -> " .. target.name .. " : SetCustomizationAsset(" .. asset_path .. ")")
				local ok, err = pcall(function() target:SetCustomizationAsset(asset_path) end)
				if not ok then
					print("gc_result: hero FAILED: " .. tostring(err))
				end
			end
		end
	elseif verb == "bpdump" then
		print("gc_result: bpdump ignored — BP is not readable/writable in this build")
	elseif verb == "ping" then
		broadcast('{"type":"pong"}\n')
	else
		print("gc_result: unknown command '" .. verb .. "'")
	end
end

local function pump_commands()
	if sock_dead then return end
	for i = #clients, 1, -1 do
		local client = clients[i]
		local ok, data = pcall(function() return client.peer:Recv(2048) end)
		if not ok then
			table.remove(clients, i)
		elseif data == "" then
			table.remove(clients, i)
			print("gc_result: GC disconnected")
		elseif type(data) == "string" and #data > 0 then
			client.buf = client.buf .. data
			while true do
				local nl = client.buf:find("\n", 1, true)
				if nl == nil then break end
				local one = client.buf:sub(1, nl - 1):gsub("\r$", "")
				client.buf = client.buf:sub(nl + 1)
				if #one > 0 then
					local ran, err = pcall(handle_command, one)
					if not ran then print("gc_result: command failed (" .. one .. "): " .. tostring(err)) end
				end
			end
		end
	end
end

EventManager.Listen("Level:Loaded", function(level, mode)
	level = level or ""
	mode = mode or ""

	if pending_load ~= nil and level == pending_load.level and pending_load.accum < REAL_LOAD_MIN_S then
		pending_load.synthetic = true
		print(string.format(
			"gc_result: Level:Loaded %s in %.2fs — LoadLevel echo, not a real switch (Instant Action / no KYBER server?)",
			level, pending_load.accum))
		if managing then
			apply_bp_cap()
			apply_bots()
			apply_difficulty()
		end
		return
	end

	local requested = (level == expected_level)
	expected_level = nil

	real_level, real_mode = level, mode
	human_team_accum = HUMAN_TEAM_INTERVAL
	if pending_load ~= nil and level == pending_load.level then
		pending_load = nil
	end

	local prior_round_ended =
		(level_name ~= "" and level ~= level_name)
		or (level_name == "" and managed_elapsed >= ECHO_MATCH_MIN_S)
		or (level_name ~= "" and level == level_name and managed_elapsed >= ECHO_MATCH_MIN_S)
	if match_armed and not requested and prior_round_ended then
		emit_result()
		match_armed = false
	end

	level_name = level
	mode_name = mode
	last_snapshot = nil
	topup_accum = 0.0
	start_accum = 0.0
	managed_elapsed = 0.0
	outcome_probe_ran = false
	pending_start = managing
	kill_tally = { [1] = 0, [2] = 0 }
	report_pending = false
	report_accum = 0.0
	ground_end_sent = false
	ground_restart_pending = false
	ground_restart_accum = 0.0
	Boarding.reset()
	spawn_logs = 0
	human_team_warns = 0

	accept_pending()
	broadcast('{"type":"level","map":' .. jstr(level_name) .. ',"mode":' .. jstr(mode_name) .. '}\n')

	if managing then
		print(string.format("gc_result: managing %s (%s) [build %s]", level_name, mode_name, PLUGIN_BUILD))
		print(string.format("gc_result: plan — T1 %s: %d bots aim %.2f | T2 %s: %d bots aim %.2f | human->T%s",
			team_label_1, target_bots_t1, aim_t1, team_label_2, target_bots_t2, aim_t2,
			human_team == 0 and "?" or tostring(human_team)))
		run_start_cmds(true)
		apply_bp_cap()
		apply_bots()
		apply_difficulty()
	else
		print(string.format("gc_result: NOT managing %s — bot fill will not be applied", level_name))
	end
end)

EventManager.Listen("Server:UpdatePre", function(dt)
	accept_pending()
	pump_commands()
	snapshot()

	local step = tonumber(dt) or 0.033
	pcall(Waiting.update, step)
	local _, boarding_wants = pcall(Boarding.update, step)
	if boarding_wants == "restart" then
		print("gc_result: boarding - restart (match over)")
		managing = false
		match_armed = false
		Console.Execute("Restart")
	end

	if ground_restart_pending then
		ground_restart_accum = ground_restart_accum + step
		if ground_restart_accum >= GROUND_RESTART_DELAY_S then
			ground_restart_pending = false
			print("gc_result: groundwin follow-up — Console.Execute(Restart) (giving the outro a defined next level instead of an empty rotation advance)")
			pcall(function() Console.Execute("Restart") end)
		end
	end

	if pending_load ~= nil then
		pending_load.accum = pending_load.accum + step
		local human_in_match = last_snapshot ~= nil
			and ((last_snapshot[1].players + last_snapshot[2].players) - (bots_t1 + bots_t2)) > 0

		if pending_load.synthetic and pending_load.accum >= ADOPT_MIN_S and human_in_match then
			level_name, mode_name = pending_load.level, pending_load.mode
			real_level, real_mode = pending_load.level, pending_load.mode
			topup_accum, start_accum, managed_elapsed = 0.0, 0.0, 0.0
			pending_start = false
			kill_tally = { [1] = 0, [2] = 0 }
			pending_load = nil
			print(string.format("gc_result: load %s — no second Level:Loaded, but a match is live; adopting it [build %s]",
				level_name, PLUGIN_BUILD))
			broadcast('{"type":"level","map":' .. jstr(level_name) .. ',"mode":' .. jstr(mode_name) .. '}\n')
			if managing then
				run_start_cmds(false)
				apply_bots()
				apply_difficulty()
			end
		elseif pending_load.accum >= (pending_load.synthetic and SYNTH_FAIL_S or LOAD_TIMEOUT_S) then
			local reason = "SWBF2 didn't switch to the battle map. If you're hosting, click "
				.. "Play again; otherwise start the match on the target map/mode first. Bot "
				.. "counts and aim were still applied to the match you're in."
			print(string.format("gc_result: load %s gave up after %.0fs (no real switch, no match live)",
				pending_load.level, pending_load.accum))
			broadcast(string.format('{"type":"load_failed","level":%s,"code":%s,"reason":%s}\n',
				jstr(pending_load.level), jstr("no_switch"), jstr(reason)))
			pending_load = nil
		end
	end

	if not managing then return end
	enforce_human_team(step)

	topup_accum = topup_accum + step
	if topup_accum >= BOT_TOPUP_INTERVAL then
		topup_accum = 0.0
		bots_sample_log("check")
		if bots_t1 ~= target_bots_t1 or bots_t2 ~= target_bots_t2 then
			apply_bots()
		end
		apply_difficulty()
	end

	if pending_start then
		start_accum = start_accum + step
		if start_accum >= START_DELAY then
			pending_start = false
			if is_coop_mode() and human_spawned() then
				print("gc_result: co-op already spawned — not forcing start")
			else
				run_start_cmds(false)
				print("gc_result: forcing match start")
			end
		end
	end

	managed_elapsed = managed_elapsed + step
	if HeroGate.price_task ~= nil then
		local status = HeroGate.price_tick(managed_elapsed)
		if status ~= nil then
			pcall(function() broadcast('{"type":"herogate_prices","status":' .. jstr(status) .. '}\n') end)
		end
	end

	if match_armed and managed_elapsed >= RUNAWAY_CAP_S then
		print(string.format("gc_result: runaway cap — %.0fs managed with no round-end signal: emitting undetermined", managed_elapsed))
		emit_result()
		match_armed = false
	end

	if report_pending then
		report_accum = report_accum + step
		snapshot()
		if report_accum >= REPORT_DELAY then
			report_pending = false
			if match_armed then
				emit_result()
				match_armed = false
			end
		end
	end

end)

EventManager.Listen("ServerPlayer:Killed", function(victim, inflictor, weapon)
	pcall(function()
		if inflictor ~= nil and (inflictor.team == 1 or inflictor.team == 2) then
			kill_tally[inflictor.team] = kill_tally[inflictor.team] + 1
			if match_armed and mode_name == "Blast" and kill_tally[inflictor.team] >= BLAST_KILL_TARGET then
				print(string.format("gc_result: Blast reached %d kills (%d-%d) — emitting now, not waiting for a round-end signal",
					BLAST_KILL_TARGET, kill_tally[1], kill_tally[2]))
				snapshot()
				emit_result()
				match_armed = false
			end
		end
	end)
end)

EventManager.Listen("ServerPlayer:Spawned", function(player)
	pcall(Boarding.spawned, player)
	if not managing then return end
	pcall(function()
		if not player then return end
		local want = wanted_team_for(player)
		if not player.isBot and want ~= 0 and player.team ~= want then
			local from = player.team
			local ok = pcall(function() player:SetTeam(want) end)
			print(string.format("gc_result: HUMAN team %s -> %d (id %s, %s)%s",
				tostring(from), want, tostring(player.playerId),
				(want == 1) and team_label_1 or team_label_2,
				ok and "" or " (SetTeam FAILED)"))
		end
		if (player.team == 1 or player.team == 2) and not player.isBot and spawn_logs < 3 then
			spawn_logs = spawn_logs + 1
			print(string.format("gc_result: human spawn on team %d", player.team))
		end
	end)
end)

EventManager.Listen("ServerPlayer:Spawned", function(player)
	if not managing or player == nil then return end
	if HeroGate.allow[1] == nil and HeroGate.allow[2] == nil then return end
	pcall(function()
		local team = player.team
		local allow = HeroGate.allow[team]
		if allow == nil then return end
		local kit = string.lower(tostring(player.activeKit.name))
		if not HeroGate.violates(kit, allow) then return end
		local key = tostring(player.playerId) .. "|" .. kit
		if HeroGate.seen[key] then return end
		HeroGate.seen[key] = true
		HeroGate.count = HeroGate.count + 1
		print(string.format("gc_result: HEROGATE violation — %s (team %s, %s) spawned %s",
			tostring(player.name), tostring(team), player.isBot and "bot" or "human", kit))
		broadcast(string.format('{"type":"herogate_violation","team":%d,"kit":%s,"player":%s,"is_bot":%s,"count":%d}\n',
			team, jstr(kit), jstr(player.name), player.isBot and "true" or "false", HeroGate.count))
		if not player.isBot and managed_elapsed - HeroGate.chat_at > 20.0 then
			HeroGate.chat_at = managed_elapsed
			pcall(function() Console.Execute("Broadcast GALACTIC CONQUEST: that hero is not available to your fleet") end)
		end
	end)
end)

local function on_round_end(tag)
	print("gc_result: round-end signal: " .. tag)
	accept_pending()
	if match_armed then
		snapshot()
		emit_result()
		if not report_pending then
			report_pending = true
			report_accum = 0.0
		end
	end
end

EventManager.Listen("Level:Complete", function() on_round_end("Level:Complete") end)

for _, name in ipairs({ "OnlineNetworkEndOfRoundStateMessage", "NetworkMetricsLevelCompleteMessage" }) do
	pcall(function()
		EventManager.Listen(name, function(a, b, c)
			print(string.format("gc_result: >>> ENGINE MSG %s (%s / %s / %s)", name,
				tostring(a), tostring(b), tostring(c)))
			on_round_end(name)
		end)
	end)
end
pcall(function()
	EventManager.Listen("WSUINetworkScoreEventMessage", function(a, b, c)
		print(string.format("gc_result: >>> SCORE MSG (%s / %s / %s)", tostring(a), tostring(b), tostring(c)))
	end)
end)

Console.Register("gc", "gc_result", "Re-send the last GC match result", {}, function()
	if last_line ~= nil then
		broadcast(last_line)
		return last_line
	end
	return "gc_result: no result yet"
end)
