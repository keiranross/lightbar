-- Lightbar: emergency lights and siren in stages, on the game's own siren
-- button. Driving an emergency vehicle, each tap of that button moves on:
--   1st tap: lights only, siren silent
--   2nd tap: lights and siren
--   3rd tap: both off
-- To switch the lights off without the siren: tap twice quickly from lights
-- only (quick_off below), or press the off key (O on the keyboard).
-- It works with any controller or with the keyboard, because it never reads
-- the button itself: the game's own toggle does that (the keyboard reaches it
-- through vise-mnk's virtual pad).
--
-- How (game version 1.0.2.1, traced in the game's code): a tap runs the
-- game's toggle, which sets the siren state 0 <-> 1 (lights component +0x60
-- bits 3-5). Sound is a separate "muted sirens" flag on the car's audio.
-- So:
--   * whenever your vehicle's lights are off, the car is muted ahead of
--     time (SET_VEHICLE_HAS_MUTED_SIRENS), so the game's next "on" is lights
--     only, with no blip of siren first;
--   * at the 2nd tap the game switches the lights off; this script unmutes
--     and puts them straight back on (_SET_VEHICLE_SPECIAL_LIGHTS = the same
--     state-1 switch the tap uses), now with the siren;
--   * the 3rd tap's "off" is left alone, and the car is muted again.
--
-- Other scripts: IS_VEHICLE_SIREN_ON is true in both lit stages (mute is not
-- the lights), so a script that reads it sees lights only as on. The 2nd tap's
-- off lasts until this script's next tick, and VISE ticks scripts in file-name
-- order: scripts named after this one never see it, so keep the name early.
--
-- The siren blip: pushing the left stick up while you drive sets a sound flag
-- of its own on the car (audio flag 0x1D, while the game reads
-- INPUT_VEH_MOVE_UD below -0.65). With stick_blip off this script switches
-- that stick action off (PAD::DISABLE_CONTROL_ACTION, as the game's own
-- scripts do) on every tick you drive, so the game reads the stick as centred.
-- It can't react to a push instead: every read of a switched-off action gives
-- 0, the switch-off lasts into the next tick, and VISE ticks (22-38 a second
-- live) miss game frames. Live 2026-12-10 that let the game see every other
-- frame of a push and the blip kept restarting. A tick where the stick's
-- separate down-only action reads a push down skips the switch-off, so the
-- game still gets pushes down.
-- Every-tick switch-off still let the odd blip through live (a game frame
-- with no VISE tick). So while the up-only half reads a push, each tick also
-- calls PAD::_DEBOUNCE_CONTROL_ACTION on the stick action: the game marks the
-- stick's input as debounced (0x41CC940, bit 2 of the source +0x6C; state 3
-- on each bound value, 0x14F3840) and clears that only once the stick is back
-- at 0 (0x41CC320), so the hold lasts on frames without a tick too.
--
-- Not while the game runs: a game that was already running when this file
-- first appeared doesn't get it until its next start (one log line says so).
-- After that first start, reloads run at once as usual.

-- Settings: change a value and save the file; VISE reloads the script.
local SETTINGS = {
	-- The siren blip when you push the left stick up while driving.
	-- false: pushing the stick up does nothing to the siren.
	-- true: the game's blip, as without this script.
	stick_blip = false,

	-- The lights-only stage.
	-- true: tap once for lights only, again for the siren, again for off.
	-- false: the siren button works as in the game (lights and siren
	-- together, then off); stick_blip still applies.
	lights_only = true,

	-- Which vehicles this script handles.
	-- false: every emergency vehicle (police cars, ambulances, fire trucks).
	-- true: police vehicles only; the others keep the game's siren.
	police_only = false,

	-- Lights off without the siren, on a controller or the keyboard: from
	-- lights only, tap the siren button twice within this many seconds. The
	-- siren then waits this long after a tap before it sounds, in case a
	-- second tap follows. 0: no quick off, the siren sounds at once.
	quick_off = 0.4,

	-- A keyboard key that switches the lights (and siren) off at once, from
	-- any stage. "" for none. O is free in viDuty and in vise-mnk's default
	-- keys; pick another if your bindings use it.
	off_key = "O",

	-- Keep the light bar on the car. true: the emergency vehicle you drive
	-- can't have pieces broken off it in a crash (the light bar, but also
	-- bumpers and other loose pieces; the car still dents). false: the game's
	-- own breaking.
	keep_lightbar = true,
}

local LOG = "lightbar: "
local EMERGENCY_CLASS = 18 -- GET_VEHICLE_CLASS: EMERGENCY
local DRIVER_SEAT = -1
local START_TICKS = 1200 -- loaded within VISE's first ticks = loaded at a game start
local RESTORE_FRAMES = 3 -- ticks to wait for the lights to come back on at the 2nd tap
local AUDIO_CHECK_FRAMES = 30 -- how often lights only checks that the siren is still silent
local PLAYER_CONTROL = 0
local INPUT_VEH_MOVE_UD = 0x8A81C00C -- left stick up/down in a vehicle: the siren reads this one
local INPUT_VEH_MOVE_UP_ONLY = 0xDEBD7EF6 -- the stick's up half alone
local INPUT_VEH_MOVE_DOWN_ONLY = 0x16D73E1D -- the stick's down half alone
local STICK_PUSHED = 0.3 -- a half-axis read past this is a push
local STICK_LEAVING = 0.1 -- an up-only read past this is debounced (the game blips at 0.65)
local STICK_LINES = 3 -- log lines about the stick per load (the first pushes only)

local function log(m: string)
	vise.log(LOG .. m)
end

local warned: { [string]: boolean } = {}
local function call(name: string, sig: string, ...: any): (boolean, any)
	local ok, a = pcall(vise.native.call, name, sig, ...)
	if not ok then
		if not warned[name] then
			warned[name] = true
			log(name .. " failed: " .. tostring(a))
		end
		return false, nil
	end
	return true, a
end

local function setting(name: string, default: boolean): boolean
	local v = (SETTINGS :: any)[name]
	if type(v) == "boolean" then
		return v
	end
	log("setting " .. name .. " should be true or false: using " .. tostring(default))
	return default
end
local function number_setting(name: string, default: number): number
	local v = (SETTINGS :: any)[name]
	if type(v) == "number" and v >= 0 and v <= 3 then
		return v
	end
	log("setting " .. name .. " should be a number of seconds from 0 to 3: using " .. tostring(default))
	return default
end
local function key_setting(name: string, default: string): string
	local v = (SETTINGS :: any)[name]
	if type(v) == "string" and #v <= 16 then
		return string.upper(v)
	end
	log("setting " .. name .. " should be a key name in quotes: using " .. default)
	return default
end
local STICK_BLIP = setting("stick_blip", false)
local LIGHTS_ONLY = setting("lights_only", true)
local POLICE_ONLY = setting("police_only", false)
local QUICK_OFF = number_setting("quick_off", 0.4)
local OFF_KEY = key_setting("off_key", "O")
local KEEP_LIGHTBAR = setting("keep_lightbar", true)

-- Seconds, for quick_off. os.clock if VISE has it, else counted ticks at 30 a second.
local clock_ticks = 0
local function clock(): number
	local ok, t = pcall(function(): number return os.clock() end)
	if ok and type(t) == "number" then
		return t
	end
	return clock_ticks / 30
end

-- The off key, pressed since the last tick. Not while a VISE menu has the keys.
local function off_key_pressed(): boolean
	if OFF_KEY == "" or vise.input == nil or vise.input.just_pressed == nil then
		return false
	end
	if vise.input.external_menu_open ~= nil then
		local ok_m, open = pcall(vise.input.external_menu_open)
		if ok_m and open then
			return false
		end
	end
	local ok, pressed = pcall(vise.input.just_pressed, OFF_KEY)
	return ok and pressed == true
end

-- Started in a game that was already running? Then wait for the next start.
local armed = vise.storage.get("armed") == true
if not armed then
	local ok, stats = pcall(vise.stats)
	local ticks = if ok and type(stats) == "table" then stats.ticks else nil
	if type(ticks) == "number" and ticks <= START_TICKS then
		armed = true
		vise.storage.set("armed", true)
	else
		log("added while the game was running (VISE tick " .. tostring(ticks) .. "): it starts at the next game start")
	end
end

if armed then
	local NAMES = { [0] = "off", [1] = "lights only", [2] = "lights and siren" }

	local car: string? = nil -- the emergency vehicle you're driving
	local kept: { [string]: boolean } = {} -- cars this script stopped from breaking (one log line each)
	local KEEP_EVERY = 30 -- frames between two keep_lightbar_on calls
	local keep_failed = false -- this VISE can't do it: don't ask again
	local stage = 0
	local restoring = 0 -- ticks left for the lights to come back on (2nd tap)
	local siren_at: number? = nil -- quick_off: when the 2nd tap's siren sounds, unless a tap comes first
	local frames = 0
	local emergency: { [string]: boolean } = {} -- emergency check per vehicle handle
	local emergency_count = 0

	-- Vehicles another script names as emergency vehicles, for police cars the
	-- game doesn't count as police (viDuty's white Key Lento car): event
	-- lightbar.emergency_vehicle { car = the handle as 32 hex digits }.
	local named: { [string]: boolean } = {}
	local named_count = 0
	local function to_hex(s: string): string
		return (string.gsub(s, ".", function(c: string): string
			return string.format("%02x", string.byte(c))
		end))
	end
	local ok_on, why_not = pcall(vise.events.on, "lightbar.emergency_vehicle", function(p: any)
		if type(p) ~= "table" or type(p.car) ~= "string" or #p.car ~= 32 then
			return
		end
		local k = string.lower(p.car)
		if not named[k] then
			if named_count >= 16 then
				named, named_count = {}, 0
			end
			named_count += 1
			named[k] = true
			emergency, emergency_count = {}, 0 -- checked again
			log("another script named an emergency vehicle: " .. k)
		end
	end)
	if not ok_on then
		log("can't hear other scripts' emergency vehicles: " .. tostring(why_not))
	end
	local stick_lines = 0
	local stick_up = false -- for the log lines: a push in progress
	local stick_down = false

	local function is_emergency_vehicle(h: string): boolean
		local known = emergency[h]
		if known ~= nil then
			return known
		end
		if emergency_count >= 64 then -- handles are reused: keep the cache small and fresh
			emergency, emergency_count = {}, 0
		end
		emergency_count += 1
		if named[to_hex(h)] then
			emergency[h] = true
			return true
		end
		local ok, law = call("VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE", "h->b", h)
		local yes = ok and law == true
		if not yes and not POLICE_ONLY then
			local ok_c, class = call("VEHICLE::GET_VEHICLE_CLASS", "h->i32", h)
			yes = ok_c and class == EMERGENCY_CLASS
		end
		emergency[h] = yes
		return yes
	end

	-- The emergency vehicle you're driving, or nil.
	local function driven_emergency_vehicle(): string?
		local ok, me = call("PLAYER::PLAYER_PED_ID", "->h")
		if not ok or not vise.native.handle_valid(me) then
			return nil
		end
		local ok_v, v = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
		if not ok_v or not vise.native.handle_valid(v) then
			return nil
		end
		local ok_d, driver = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", v, DRIVER_SEAT)
		if not ok_d or driver ~= me then
			return nil
		end
		return if is_emergency_vehicle(v) then v else nil
	end

	local function lights_on(h: string): boolean?
		local ok, on = call("VEHICLE::IS_VEHICLE_SIREN_ON", "h->b", h)
		if not ok then
			return nil
		end
		return on == true
	end

	local function sound_on(h: string): boolean
		local ok, on = call("VEHICLE::IS_VEHICLE_SIREN_AUDIO_ON", "h->b", h)
		return ok and on == true
	end

	local function mute(h: string, muted: boolean)
		call("VEHICLE::SET_VEHICLE_HAS_MUTED_SIRENS", "h,b->", h, muted)
	end

	local function set_stage(n: number, why: string)
		stage = n
		log("stage " .. n .. ", " .. NAMES[n] .. " (" .. why .. ")")
	end

	local function stick_line(m: string)
		if stick_lines < STICK_LINES then
			stick_lines += 1
			log(m)
		end
	end

	-- Each tick in the vehicle with stick_blip off: the stick's up/down is
	-- switched off, so the game reads it as centred, unless the down-only half
	-- reads a push down (left to the game). If that half is switched off along
	-- with it, it reads 0 and pushes down are held back too.
	local function hold_stick()
		local ok_d, down_read = call("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", PLAYER_CONTROL, INPUT_VEH_MOVE_DOWN_ONLY)
		-- Positive only: a read that went negative for a push up must not let it through.
		local down = ok_d and type(down_read) == "number" and down_read > STICK_PUSHED
		if not down then
			call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", PLAYER_CONTROL, INPUT_VEH_MOVE_UD, false)
		end
		if down and not stick_down then
			stick_line(string.format("stick down (down-only read %.2f): let through to the game", down_read))
		end
		stick_down = down
		-- The up half: debounced as soon as it leaves the centre, so the game
		-- holds it at 0 until the stick is let go, ticks or no ticks.
		local ok_u, up_read = call("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", PLAYER_CONTROL, INPUT_VEH_MOVE_UP_ONLY)
		local leaving = ok_u and type(up_read) == "number" and up_read > STICK_LEAVING
		if leaving then
			call("PAD::_DEBOUNCE_CONTROL_ACTION", "i32,u32->", PLAYER_CONTROL, INPUT_VEH_MOVE_UD)
		end
		local up = leaving and up_read > STICK_PUSHED
		if up and not stick_up then
			stick_line(string.format("stick up (up-only read %.2f): held back from the siren", up_read))
		end
		stick_up = up
	end

	-- The light bar is a part fitted to the car, with breaking of its own. The
	-- game's switches for that (SET_DISABLE_BREAKING and the rest) are for
	-- objects only; VISE::_SET_ENTITY_CAN_BREAK sets them on a car and on every
	-- part fitted to it. It stays set after you get out, so the bar doesn't
	-- drop later. Called again as you drive: a part can be fitted later.
	local function keep_lightbar_on(h: string)
		if not KEEP_LIGHTBAR or keep_failed then
			return
		end
		local ok, set = call("VISE::_SET_ENTITY_CAN_BREAK", "h,b->i32", h, false)
		keep_failed = not ok
		if ok and type(set) == "number" and set > 0 and not kept[h] then
			kept[h] = true
			log("light bar kept on: this car and its " .. (set - 1) .. " fitted parts can't break")
		end
	end

	local function get_in(h: string)
		car = h
		restoring = 0
		siren_at = nil
		keep_lightbar_on(h)
		local on = lights_on(h)
		if not LIGHTS_ONLY then
			-- The game's own siren: undo a mute from an earlier load.
			mute(h, false)
			stage = if on == true then 2 else 0
		elseif on == true then
			stage = if sound_on(h) then 2 else 1
		else
			stage = 0
			mute(h, true) -- the next tap is lights only
		end
		log("driving an emergency vehicle: " .. NAMES[stage])
	end

	local function get_out(h: string)
		-- Lights off: the car gets its siren back for whoever drives it next.
		-- Lights only stays muted, as you left it.
		if LIGHTS_ONLY and vise.native.handle_valid(h) and stage == 0 then
			mute(h, false)
		end
		stick_up = false
		stick_down = false
		car = nil
		restoring = 0
		siren_at = nil
		log("out of the emergency vehicle: " .. NAMES[stage])
	end

	vise.on_tick(function()
		frames += 1
		clock_ticks += 1
		local now = driven_emergency_vehicle()
		local h = car
		if h ~= nil and now ~= h then
			get_out(h)
			h = nil
		end
		if now ~= nil and not STICK_BLIP then
			hold_stick()
		end
		if now ~= nil and h == nil then
			get_in(now)
			return
		end
		if h == nil then
			return
		end
		if frames % KEEP_EVERY == 0 then
			keep_lightbar_on(h)
		end
		local on = lights_on(h)
		if on == nil then
			return
		end
		if off_key_pressed() then
			if on or stage ~= 0 then
				call("VEHICLE::_SET_VEHICLE_SPECIAL_LIGHTS", "h,b->", h, false)
				if LIGHTS_ONLY then
					mute(h, true) -- the next tap is lights only again
				end
				restoring = 0
				siren_at = nil
				set_stage(0, "off key")
			end
			return
		end
		if not LIGHTS_ONLY then
			local s = if on then 2 else 0
			if s ~= stage then
				set_stage(s, "siren button")
			end
			return
		end
		if restoring > 0 then
			if on then
				restoring = 0
			else
				restoring -= 1
				if restoring == 0 then
					mute(h, true)
					siren_at = nil
					set_stage(0, "the lights didn't come back on")
				end
			end
			return
		end
		if stage == 0 then
			if on then
				-- 1st tap. Muted already; muting again costs nothing.
				mute(h, true)
				set_stage(1, "tap 1")
			end
		elseif stage == 1 then
			if not on then
				-- 2nd tap: the game switched the lights off. Sound first, then
				-- the lights back on with it (the game's own scripts unmute
				-- before they set a siren state). With quick_off the lights come
				-- back still muted, and the sound waits for a possible 3rd tap.
				if QUICK_OFF > 0 then
					siren_at = clock() + QUICK_OFF
				else
					mute(h, false)
				end
				call("VEHICLE::_SET_VEHICLE_SPECIAL_LIGHTS", "h,b->", h, true)
				-- Back on already? Then a tap from the next tick on is a tap,
				-- not the lights still coming back.
				restoring = if lights_on(h) == true then 0 else RESTORE_FRAMES
				set_stage(2, "tap 2")
			elseif frames % AUDIO_CHECK_FRAMES == 0 and sound_on(h) then
				mute(h, true)
				log("lights only had its siren sound back: muted again")
			end
		elseif not on then
			-- 3rd tap (or anything else that switched them off). A tap before
			-- the siren sounded is a quick double tap: off, never a siren.
			local quick = siren_at ~= nil
			siren_at = nil
			mute(h, true)
			set_stage(0, if quick then "quick double tap, no siren" else "tap 3")
		elseif siren_at ~= nil and clock() >= siren_at then
			siren_at = nil
			mute(h, false)
			log("siren on")
		end
	end)

	local which = if POLICE_ONLY then "a police vehicle" else "an emergency vehicle"
	local taps = if LIGHTS_ONLY
		then "tap the siren button for lights, again for the siren, again for off"
		else "the siren button works as in the game"
	local blip = if STICK_BLIP then "the stick up blips the siren" else "no siren blip from the stick"
	local off = if OFF_KEY ~= "" then "; " .. OFF_KEY .. " switches the lights off" else ""
	local quick = if LIGHTS_ONLY and QUICK_OFF > 0 then "; from lights only, a quick double tap is off" else ""
	log("loaded: in " .. which .. ", " .. taps .. "; " .. blip .. quick .. off)
end
