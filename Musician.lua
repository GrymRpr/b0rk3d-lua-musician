-- Musician.lua  (b0rk3d)
-- Sit down and play somethin, anywhere ya want. Pick a scenario, hit Play, it counts
-- ya down 3-2-1 and you're jammin. Stop is in the menu or the Y button on a pad.
--
-- Thing is, RDR2's sitting-instrument scenarios figure there's a seat under ya.
-- No seat, you're sittin on air like a dope. So this spawns one first - chair or
-- bench, or a stool for the pianos - and THEN starts the scenario.
--
-- Getting the guy to actually land ON the seat was the whole fight. That's what
-- seat_height and piano_gap are for. They're sliders on purpose, every seat sits a
-- hair different and I'd rather you diak it in than me guessin.

natives.load_natives()

local TITLE = "Musician"

-- seat props, in preference order. pick_valid() walks these and takes the first
-- one that's actually in this build (a lot of plausible names just aren't).
local CHAIR_MODELS = { "p_chair07x", "p_chair02x", "p_chair05x", "p_chair04x", "p_armchair01x" }
local PIANO_SEAT_MODELS = { "p_pianochair01x", "p_stool01x", "p_chair07x" }
local PIANO_MODELS = { "p_piano02x", "p_piano03x" }

-- campfire models, same list Campfire Serenade uses. if the one ya pick ain't in
-- this build, resolve_campfire() falls back to the first one that is.
local CAMPFIRE_MODELS = {
	"p_campfire03x",
	"p_campfire02x",
	"p_campfire02_amb",
	"p_campfire02x_combo",
	"p_campfirecombined01x",
	"p_campfirecombined02x",
	"p_campfirecombined03x",
	"p_campfirecombined04x",
	"p_campfirecook01x",
	"p_campfirecook02x",
	"p_campfirerock01x",
	"p_campfirerock02x",
	"p_campfirebasin01x",
	"p_campfire_06x",
	"s_campfire02x",
	"s_campfireset01x",
	"p_gen_campfire01x",
}

-- the flame is a looped ptfx sat on top of the fire prop. "None" gives ya a cold fire.
local FLAME_ASSET = "core"
local FLAMES = {
	{ name = "Large",   fx = "ent_amb_campfire_lrg" },
	{ name = "Bonfire", fx = "ent_amb_bonfire" },
	{ name = "Small",   fx = "ent_amb_campfire_sma" },
	{ name = "Smolder", fx = "ent_amb_campfire_smolder" },
	{ name = "None",    fx = nil },
}

-- how far out front of the seat the fire goes, and how far left/right of center.
local DEFAULT_FIRE_DIST = 2.5
local DEFAULT_FIRE_SIDE = 0.0

-- the magician's purple smoke, same puff Campfire Serenade bamfs ya in with. it pops
-- on the seat, piano and fire as they appear, so the props look conjured instead of
-- just showin up. the smoke's networked, everybody sees it. the whoosh is a frontend
-- sound though, so only you hear that.
local MAGIC_ASSET = "scr_odd_fellows"
local MAGIC_FX = "scr_river5_magician_smoke"
local MAGIC_COLOUR = { 0.831, 0.247, 0.972 }

local COUNTDOWN_MS = 3000   -- little "3..2..1" before we sit, gives models time to stream

-- all distances in metres, in the ped's local frame (forward = +Y).
local PROP_FWD = 0.61           -- spawn the seat ~2ft ahead so we're not inside it
local PIANO_EXTRA_FWD = 0.45    -- piano sits this much further out than the stool
local DEFAULT_SEAT_HEIGHT = 0.510  -- how far up the scenario roots us; tuned by hand
local DEFAULT_PIANO_GAP = 0.266    -- pulls the stool back so hands don't clip the keys

local CHAIR_HEADING_OFFSET = 180.0  -- chairs face us, so flip the seat 180
local PIANO_HEADING_OFFSET = 0.0

-- scenario list. anything with piano=true also spawns a piano prop out front.
local scenarios = {
	{ name = "Chair - Guitar",             hash = "PROP_HUMAN_SEAT_CHAIR_GUITAR" },
	{ name = "Chair - Blues Guitar",       hash = "PROP_HUMAN_SEAT_CHAIR_BLUES_GUITAR" },
	{ name = "Chair - Banjo",              hash = "PROP_HUMAN_SEAT_CHAIR_BANJO" },
	{ name = "Chair - Banjo Downbeat",     hash = "PROP_HUMAN_SEAT_CHAIR_BANJO_DOWNBEAT" },
	{ name = "Chair - Banjo Upbeat",       hash = "PROP_HUMAN_SEAT_CHAIR_BANJO_UPBEAT" },
	{ name = "Bench - Harmonica",          hash = "PROP_HUMAN_SEAT_BENCH_HARMONICA" },
	{ name = "Bench - Harmonica Downbeat", hash = "PROP_HUMAN_SEAT_BENCH_HARMONICA_DOWNBEAT" },
	{ name = "Bench - Harmonica Upbeat",   hash = "PROP_HUMAN_SEAT_BENCH_HARMONICA_UPBEAT" },
	{ name = "Bench - Mandolin",           hash = "PROP_HUMAN_SEAT_BENCH_MANDOLIN" },
	{ name = "Bench - Concertina",         hash = "PROP_HUMAN_SEAT_BENCH_CONCERTINA" },
	{ name = "Bench - Concertina Downbeat",hash = "PROP_HUMAN_SEAT_BENCH_CONCERTINA_DOWNBEAT" },
	{ name = "Bench - Concertina Upbeat",  hash = "PROP_HUMAN_SEAT_BENCH_CONCERTINA_UPBEAT" },
	{ name = "Bench - Jaw Harp",           hash = "PROP_HUMAN_SEAT_BENCH_JAW_HARP" },
	{ name = "Bench - Jaw Harp Downbeat",  hash = "PROP_HUMAN_SEAT_BENCH_JAW_HARP_DOWNBEAT" },
	{ name = "Bench - Jaw Harp Upbeat",    hash = "PROP_HUMAN_SEAT_BENCH_JAW_HARP_UPBEAT" },
	{ name = "Bench - Fiddle",             hash = "PROP_HUMAN_SEAT_BENCH_FIDDLE" },
	{ name = "Piano",                      hash = "PROP_HUMAN_PIANO", piano = true },
	{ name = "Piano - Riverboat",          hash = "PROP_HUMAN_PIANO_RIVERBOAT", piano = true },
	{ name = "Piano - Sketchy",            hash = "PROP_HUMAN_PIANO_SKETCHY", piano = true },
	{ name = "Piano - Upperclass",         hash = "PROP_HUMAN_PIANO_UPPERCLASS", piano = true },
}

-- flatten names for the combo box
local names = {}
for i, s in ipairs(scenarios) do names[i] = s.name end

local campfire_names = {}
for i, m in ipairs(CAMPFIRE_MODELS) do campfire_names[i] = m end
local flame_names = {}
for i, f in ipairs(FLAMES) do flame_names[i] = f.name end

-- tiny state machine: idle -> countdown -> loading (wait for models) -> playing
local STATE = { IDLE = 0, COUNTDOWN = 1, LOADING = 2, PLAYING = 3 }

local st = {
	selected = 1,
	state = STATE.IDLE,
	t0 = 0,
	last_count = 0,
	chair_model = nil,
	piano_model = nil,
	chair_prop = nil,
	piano_prop = nil,
	load_t0 = 0,
	seat_height = DEFAULT_SEAT_HEIGHT,
	piano_gap = DEFAULT_PIANO_GAP,
	campfire_on = false,
	magic_on = false,
	fire_sel = 1,
	flame_sel = 1,
	flame_scale = 1.0,
	fire_dist = DEFAULT_FIRE_DIST,
	fire_side = DEFAULT_FIRE_SIDE,
	fire_model = nil,
	fire_prop = nil,
	fire_ptfx = nil,
}

local function now()
	return MISC.GET_GAME_TIMER()
end

local function player_ped()
	local h = PLAYER.PLAYER_PED_ID()
	if h == 0 or not ENTITY.DOES_ENTITY_EXIST(h) then
		return 0
	end
	return h
end

-- first model in the list that this build actually has. IS_MODEL_IN_CDIMAGE is
-- the honest check here - IS_MODEL_VALID waves through hashes that won't load.
local function pick_valid(list)
	for _, m in ipairs(list) do
		if STREAMING.IS_MODEL_IN_CDIMAGE(m) then
			return m
		end
	end
	return nil
end

local function delete_one(h)
	if h and h ~= 0 and ENTITY.DOES_ENTITY_EXIST(h) then
		local e = Entity.new(h)
		e:delete()
	end
end

-- the campfire pick, or the first valid one if that model's a dud.
local function resolve_campfire()
	local m = CAMPFIRE_MODELS[st.fire_sel]
	if m and STREAMING.IS_MODEL_IN_CDIMAGE(m) then
		return m
	end
	return pick_valid(CAMPFIRE_MODELS)
end

-- only bother loadin the flame asset if there's a fire AND a flame picked.
local function wants_flame()
	local flame = FLAMES[st.flame_sel]
	return st.fire_model ~= nil and flame ~= nil and flame.fx ~= nil
end

local function delete_props()
	if st.fire_ptfx and st.fire_ptfx ~= 0 then
		GRAPHICS.STOP_PARTICLE_FX_LOOPED(st.fire_ptfx, false)
	end
	st.fire_ptfx = nil
	delete_one(st.chair_prop)
	delete_one(st.piano_prop)
	delete_one(st.fire_prop)
	st.chair_prop = nil
	st.piano_prop = nil
	st.fire_prop = nil
end

local function release_models()
	if st.chair_model then
		STREAMING.SET_MODEL_AS_NO_LONGER_NEEDED(st.chair_model)
	end
	if st.piano_model then
		STREAMING.SET_MODEL_AS_NO_LONGER_NEEDED(st.piano_model)
	end
	if st.fire_model then
		STREAMING.SET_MODEL_AS_NO_LONGER_NEEDED(st.fire_model)
	end
	st.chair_model = nil
	st.piano_model = nil
	st.fire_model = nil
end

local function stop_playing(silent)
	local ped = player_ped()
	if ped ~= 0 then
		TASK.CLEAR_PED_TASKS_IMMEDIATELY(ped, true, true)   -- stand up out of the scenario
	end
	delete_props()
	release_models()
	st.state = STATE.IDLE
	if not silent then
		notify.info(TITLE, "Stopped.")
	end
end

local function request_models()
	if st.chair_model then
		STREAMING.REQUEST_MODEL(st.chair_model, false)
	end
	if st.piano_model then
		STREAMING.REQUEST_MODEL(st.piano_model, false)
	end
	if st.fire_model then
		STREAMING.REQUEST_MODEL(st.fire_model, false)
	end
	if wants_flame() and not STREAMING.HAS_NAMED_PTFX_ASSET_LOADED(FLAME_ASSET) then
		STREAMING.REQUEST_NAMED_PTFX_ASSET(FLAME_ASSET)
	end
	if st.magic_on and not STREAMING.HAS_NAMED_PTFX_ASSET_LOADED(MAGIC_ASSET) then
		STREAMING.REQUEST_NAMED_PTFX_ASSET(MAGIC_ASSET)
	end
end

local function models_ready()
	if st.chair_model and not STREAMING.HAS_MODEL_LOADED(st.chair_model) then
		return false
	end
	if st.piano_model and not STREAMING.HAS_MODEL_LOADED(st.piano_model) then
		return false
	end
	if st.fire_model and not STREAMING.HAS_MODEL_LOADED(st.fire_model) then
		return false
	end
	if wants_flame() and not STREAMING.HAS_NAMED_PTFX_ASSET_LOADED(FLAME_ASSET) then
		return false
	end
	if st.magic_on and not STREAMING.HAS_NAMED_PTFX_ASSET_LOADED(MAGIC_ASSET) then
		return false
	end
	return true
end

-- Play button: resolve the seat/piano models, start streaming them, begin countdown.
local function begin_play()
	local ped = player_ped()
	if ped == 0 then
		notify.warn(TITLE, "No player ped yet - try again once you're in the world.")
		return
	end
	local sc = scenarios[st.selected]
	if not sc then
		return
	end

	if st.state ~= STATE.IDLE then
		stop_playing(true)   -- clean up a previous sit before starting a new one
	end

	if sc.piano then
		st.chair_model = pick_valid(PIANO_SEAT_MODELS)   -- a stool, really
		st.piano_model = pick_valid(PIANO_MODELS)
		if not st.piano_model then
			notify.warn(TITLE, "No valid piano model found - playing without the piano prop.")
		end
	else
		st.chair_model = pick_valid(CHAIR_MODELS)
		st.piano_model = nil
	end

	-- best-effort: if no seat model loads we still play, you'll just sit on air
	if not st.chair_model then
		notify.warn(TITLE, "No valid seat model found - playing without a seat.")
	end

	-- campfire's optional. resolve it now so it streams in with the seat during the countdown.
	st.fire_model = nil
	if st.campfire_on then
		st.fire_model = resolve_campfire()
		if not st.fire_model then
			notify.warn(TITLE, "No valid campfire model found - playing without a fire.")
		end
	end

	request_models()
	st.state = STATE.COUNTDOWN
	st.t0 = now()
	st.last_count = 0
	notify.info(TITLE, sc.name .. " in 3...")
end

-- drop a freshly spawned prop into place: face it, sit it on the ground, then
-- kill its collision and freeze it. the collision bit matters - if the prop can
-- be bumped, the seated ped ends up propped on top of it instead of at the
-- scenario's own seat height, which is how we got the "floating" bug.
-- Drops the prop on the ground and faces it right. Took more tries than I care
-- to admit before stuff stopped floatin or sinkin into the dirt.
local function settle_prop(handle, heading, offset)
	ENTITY.SET_ENTITY_HEADING(handle, (heading + offset) % 360.0)
	OBJECT.PLACE_OBJECT_ON_GROUND_PROPERLY(handle, false)
	ENTITY.SET_ENTITY_COLLISION(handle, false, false)
	ENTITY.FREEZE_ENTITY_POSITION(handle, true)
end

-- puff of magician smoke right where a prop just landed. if the smoke never streamed
-- in we skip it quiet, the prop still shows up.
local function magic_puff(handle)
	if not st.magic_on or not STREAMING.HAS_NAMED_PTFX_ASSET_LOADED(MAGIC_ASSET) then
		return false
	end
	local c = ENTITY.GET_ENTITY_COORDS(handle, true, true)
	local x, y, z = c:get_coords()
	GRAPHICS.USE_PARTICLE_FX_ASSET(MAGIC_ASSET)
	GRAPHICS.SET_PARTICLE_FX_NON_LOOPED_COLOUR(MAGIC_COLOUR[1], MAGIC_COLOUR[2], MAGIC_COLOUR[3])
	GRAPHICS.START_NETWORKED_PARTICLE_FX_NON_LOOPED_AT_COORD(MAGIC_FX, x, y, z + 0.5, 0.0, 0.0, 0.0, 1.0, false, false, false)
	return true
end

-- spawn the seat (+ piano), then start the scenario at the seat position.
local function spawn_and_start()
	local ped = player_ped()
	if ped == 0 then
		stop_playing(true)
		return
	end
	local sc = scenarios[st.selected]
	if not sc then
		stop_playing(true)
		return
	end

	local heading = ENTITY.GET_ENTITY_HEADING(ped)

	-- seat sits PROP_FWD ahead; for pianos pull it back a touch so we're not
	-- jammed into the keys (piano_gap).
	local seat_fwd = PROP_FWD
	if sc.piano then
		seat_fwd = PROP_FWD - st.piano_gap
	end
	local seatpos = ENTITY.GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS(ped, 0.0, seat_fwd, 0.0)
	local sx, sy, sz = seatpos:get_coords()
	local seat_z = sz
	local puffed = false

	if st.chair_model and STREAMING.HAS_MODEL_LOADED(st.chair_model) then
		local chair = OBJECT.CREATE_OBJECT(st.chair_model, sx, sy, sz, true, false, true, false, true)
		if chair ~= 0 then
			st.chair_prop = chair
			settle_prop(chair, heading, CHAIR_HEADING_OFFSET)
			puffed = magic_puff(chair) or puffed
			-- use the chair's grounded Z as our reference, then seat_height lifts off it
			local cc = ENTITY.GET_ENTITY_COORDS(chair, true, true)
			local cx, cy, cz = cc:get_coords()
			seat_z = cz
		end
	end

	if sc.piano and st.piano_model and STREAMING.HAS_MODEL_LOADED(st.piano_model) then
		local ppos = ENTITY.GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS(ped, 0.0, PROP_FWD + PIANO_EXTRA_FWD, 0.0)
		local px, py, pz = ppos:get_coords()
		local piano = OBJECT.CREATE_OBJECT(st.piano_model, px, py, pz, true, false, true, false, true)
		if piano ~= 0 then
			st.piano_prop = piano
			settle_prop(piano, heading, PIANO_HEADING_OFFSET)
			puffed = magic_puff(piano) or puffed
		end
	end

	-- drop the fire out front of the seat, same settle as the chair so it sits on the dirt
	-- and can't get kicked. the flame goes out networked so everybody sees it burnin.
	if st.fire_model and STREAMING.HAS_MODEL_LOADED(st.fire_model) then
		local fpos = ENTITY.GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS(ped, st.fire_side, seat_fwd + st.fire_dist, 0.0)
		local fx, fy, fz = fpos:get_coords()
		local fire = OBJECT.CREATE_OBJECT(st.fire_model, fx, fy, fz, true, false, true, false, true)
		if fire ~= 0 then
			st.fire_prop = fire
			settle_prop(fire, heading, 0.0)
			puffed = magic_puff(fire) or puffed
			local flame = FLAMES[st.flame_sel]
			if flame and flame.fx and STREAMING.HAS_NAMED_PTFX_ASSET_LOADED(FLAME_ASSET) then
				GRAPHICS.USE_PARTICLE_FX_ASSET(FLAME_ASSET)
				st.fire_ptfx = GRAPHICS.START_NETWORKED_PARTICLE_FX_LOOPED_ON_ENTITY(flame.fx, fire, 0.0, 0.0, 0.1, 0.0, 0.0, 0.0, st.flame_scale, false, false, false)
			end
		end
	end

	-- one whoosh for the lot, not one per prop
	if puffed then
		AUDIO.PLAY_SOUND_FRONTEND("TOBACCO_WHOOSH", "BRT2_Sounds", true, 0)
	end

	-- the scenario wants a raw joaat, not the string. it roots the ped's pelvis
	-- at the Z we pass, so we add seat_height on top of the grounded seat.
	local scenario_hash = MISC.GET_HASH_KEY(sc.hash)
	TASK.CLEAR_PED_TASKS_IMMEDIATELY(ped, true, true)
	TASK.TASK_START_SCENARIO_AT_POSITION(ped, scenario_hash, sx, sy, seat_z + st.seat_height, heading, -1, true, true, "", -1.0, false)

	release_models()
	st.state = STATE.PLAYING
	notify.success(TITLE, "Playing: " .. sc.name)
end

-- controller Y (frontend) as a quick "stand up". checked on pads 0 and 2.
local function stop_pressed_on_controller()
	if PAD.IS_DISABLED_CONTROL_JUST_PRESSED(0, "INPUT_FRONTEND_Y") then
		return true
	end
	if PAD.IS_DISABLED_CONTROL_JUST_PRESSED(2, "INPUT_FRONTEND_Y") then
		return true
	end
	return false
end

-- ---- saved settings ------------------------------------------------------
-- your settings are kept in scripts/config/Musician_saves.json by b0rk3d's
-- storage library. they load before the menu is built, so every control opens
-- where you left it, and once a second the main loop writes them back if any
-- changed. only settings are saved, never whether something is running. on an
-- older b0rk3d build without storage the script just uses its defaults.
local SAVED = { "selected", "seat_height", "piano_gap", "campfire_on", "magic_on", "fire_sel", "flame_sel", "flame_scale", "fire_dist", "fire_side" }
local SAVED_MAX = { selected = #names, fire_sel = #campfire_names, flame_sel = #flame_names }
local HAS_STORAGE = type(storage) == "table"
local saved_defaults = {}
local saved_last = nil
local saved_check = 0
for _, k in ipairs(SAVED) do saved_defaults[k] = st[k] end

local function settings_now()
	local out = {}
	for _, k in ipairs(SAVED) do out[k] = st[k] end
	return out
end

local function settings_same(a, b)
	for _, k in ipairs(SAVED) do
		if a[k] ~= b[k] then return false end
	end
	return true
end

-- a saved value of the wrong kind, or a dropdown pick past the end of its
-- list, is skipped and keeps the default.
local function load_settings()
	if not HAS_STORAGE then return end
	local ok, saved = pcall(storage.load, "settings")
	if ok and type(saved) == "table" then
		for _, k in ipairs(SAVED) do
			local v = saved[k]
			local max = SAVED_MAX[k]
			if type(v) == type(saved_defaults[k]) and (not max or (v >= 1 and v <= max)) then
				st[k] = v
			end
		end
	end
	saved_last = settings_now()
end

local function save_settings_if_changed()
	if not HAS_STORAGE or not saved_last then return end
	local t = MISC.GET_GAME_TIMER()
	if t < saved_check then return end
	saved_check = t + 1000
	local cur = settings_now()
	if settings_same(cur, saved_last) then return end
	saved_last = cur
	local ok, wrote = pcall(storage.save, "settings", cur)
	if not ok or not wrote then
		log.warn(TITLE .. ": couldn't write the settings file")
	end
end

-- puts every setting back to its default and forgets the saved file. the menu
-- controls keep showing the old values until the script is reloaded.
local function reset_settings()
	for _, k in ipairs(SAVED) do st[k] = saved_defaults[k] end
	saved_last = settings_now()
	if HAS_STORAGE then pcall(storage.delete, "settings") end
	notify.info(TITLE, "Settings back to defaults. Reload the script to see them in the menu.")
end

load_settings()


-- ---- menu ----------------------------------------------------------------

local sub = menu.add_submenu(TITLE, "\xef\x9e\xa6")
local cat = sub:add_category("Seated Instruments")
cat:add_text("Sit on a chair/bench or at a piano and play - spawns the prop so you are not sitting on air.")
cat:add_separator()
cat:add_combo("Scenario", names, st.selected, function(idx) st.selected = idx end)
cat:add_float_slider("Seat height", 0.0, 1.0, st.seat_height, function(v) st.seat_height = v end)
cat:add_float_slider("Piano seat gap", 0.0, 0.8, st.piano_gap, function(v) st.piano_gap = v end)
cat:add_text("Raise or lower until you sit on the seat, then press Play again.")
cat:add_checkbox("Magician smoke when the props appear", st.magic_on, function(on) st.magic_on = on end)
cat:add_separator()
cat:add_checkbox("Campfire", st.campfire_on, function(on) st.campfire_on = on end)
cat:add_combo("Campfire type", campfire_names, st.fire_sel, function(idx) st.fire_sel = idx end)
cat:add_combo("Flame", flame_names, st.flame_sel, function(idx) st.flame_sel = idx end)
cat:add_float_slider("Flame scale", 0.3, 3.0, st.flame_scale, function(v) st.flame_scale = v end)
cat:add_float_slider("Fire distance", 1.0, 8.0, st.fire_dist, function(v) st.fire_dist = v end)
cat:add_float_slider("Fire left / right", -4.0, 4.0, st.fire_side, function(v) st.fire_side = v end)
cat:add_text("Campfire settings apply the next time you press Play. Stop removes the fire too.")
cat:add_separator()
cat:add_button("Play", function() begin_play() end)
cat:add_button("Stop", function() stop_playing(false) end)
cat:add_separator()
cat:add_text("Stop also triggers on the controller Y button.")
cat:add_button("Reset settings to defaults", reset_settings)

notify.success(TITLE, "Loaded - open \"Musician\" in the toolbar.")

script.run_in_callback(function()
	while true do
		menu.process_callbacks()
		save_settings_if_changed()

		local ok, err = pcall(function()
			if st.state == STATE.COUNTDOWN then
				-- keep nudging the models while we count down
				local elapsed = now() - st.t0
				request_models()
				local remain = math.ceil((COUNTDOWN_MS - elapsed) / 1000)
				if remain ~= st.last_count and remain >= 1 and remain <= 2 then
					st.last_count = remain
					notify.info(TITLE, tostring(remain) .. "...")
				end
				if elapsed >= COUNTDOWN_MS then
					st.state = STATE.LOADING
					st.load_t0 = now()
				end
			elseif st.state == STATE.LOADING then
				request_models()
				if models_ready() then
					spawn_and_start()
				elseif now() - st.load_t0 > 5000 then
					spawn_and_start()   -- 5s hard timeout: just go, prop or not
				end
			end

			if st.state ~= STATE.IDLE and stop_pressed_on_controller() then
				stop_playing(false)
			end
		end)

		if not ok then
			log.warn("Musician frame error: " .. tostring(err))
		end

		script.yield(0)
	end
end)
