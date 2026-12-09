-- Lightbar: emergency lights and siren in stages, on the game's own siren
-- button. Driving an emergency vehicle, each tap of that button moves on:
--   1st tap: lights only, siren silent
--   2nd tap: lights and siren
--   3rd tap: both off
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
-- Not while the game runs: a game that was already running when this file
-- first appeared doesn't get it until its next start (one log line says so).
-- After that first start, reloads run at once as usual.

local LOG = "lightbar: "
local EMERGENCY_CLASS = 18 -- GET_VEHICLE_CLASS: EMERGENCY
local DRIVER_SEAT = -1
local START_TICKS = 1200 -- loaded within VISE's first ticks = loaded at a game start
local RESTORE_FRAMES = 3 -- ticks to wait for the lights to come back on at the 2nd tap
local AUDIO_CHECK_FRAMES = 30 -- how often lights only checks that the siren is still silent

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
	local stage = 0
	local restoring = 0 -- ticks left for the lights to come back on (2nd tap)
	local frames = 0
	local emergency: { [string]: boolean } = {} -- emergency check per vehicle handle
	local emergency_count = 0

	local function is_emergency_vehicle(h: string): boolean
		local known = emergency[h]
		if known ~= nil then
			return known
		end
		if emergency_count >= 64 then -- handles are reused: keep the cache small and fresh
			emergency, emergency_count = {}, 0
		end
		emergency_count += 1
		local ok, law = call("VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE", "h->b", h)
		local yes = ok and law == true
		if not yes then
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

	local function get_in(h: string)
		car = h
		restoring = 0
		local on = lights_on(h)
		if on == true then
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
		if vise.native.handle_valid(h) and stage == 0 then
			mute(h, false)
		end
		car = nil
		restoring = 0
		log("out of the emergency vehicle: " .. NAMES[stage])
	end

	vise.on_tick(function()
		frames += 1
		local now = driven_emergency_vehicle()
		local h = car
		if h ~= nil and now ~= h then
			get_out(h)
			h = nil
		end
		if now ~= nil and h == nil then
			get_in(now)
			return
		end
		if h == nil then
			return
		end
		local on = lights_on(h)
		if on == nil then
			return
		end
		if restoring > 0 then
			if on then
				restoring = 0
			else
				restoring -= 1
				if restoring == 0 then
					mute(h, true)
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
				-- before they set a siren state).
				mute(h, false)
				call("VEHICLE::_SET_VEHICLE_SPECIAL_LIGHTS", "h,b->", h, true)
				restoring = RESTORE_FRAMES
				set_stage(2, "tap 2")
			elseif frames % AUDIO_CHECK_FRAMES == 0 and sound_on(h) then
				mute(h, true)
				log("lights only had its siren sound back: muted again")
			end
		elseif not on then
			-- 3rd tap (or anything else that switched them off).
			mute(h, true)
			set_stage(0, "tap 3")
		end
	end)

	log("loaded: in an emergency vehicle, tap the siren button for lights, again for the siren, again for off")
end
