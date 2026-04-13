local settings = {
	values = {}
}
settings.values.fullscreen = nil
settings.values.shake = nil
settings.values.calculated_shake = nil
settings.values.music_volume = nil
settings.values.sfx_volume = nil
settings.values.language = nil
settings.values.language_confirmed = nil
settings.values.game_speed = nil
settings.values.window_sizes = nil
settings.values.show_damage_numbers = nil
settings.values.chromatic = nil
settings.values.scanlines = nil
settings.values.distortion = nil
settings.values.crt = nil
settings.values.dev_promo = nil
settings.values.toggle_supporter = nil
settings.values.show_friendly_healthbars = nil
settings.values.show_enemy_healthbars = nil
settings.values.dynamic_camera_zoom = nil
settings.values.zoom_level = nil
settings.values.camera_pan_style = nil
settings.values.skip_tier_upgrade_animation = nil
settings.values.toggle_to_see_more_info = nil
settings.values.input_style = nil
settings.values.fps_cap = nil
settings.values.vsync = nil
settings.values.threat_mode = nil
settings.values.threat_timer = nil
settings.values.difficulty = nil
settings.values.disable_tutorial = nil
settings.values.show_achievements_during_run = nil
settings.values.show_oath_progress = nil
settings.values.highlight_player = nil
settings.values.pause_on_focus_loss = nil
settings.defaults = {
	fullscreen = true,
	shake = 0.5,
	calculated_shake = 1,
	music_volume = 0.6,
	sfx_volume = 0.6,
	language = "en",
	language_confirmed = nil,
	game_speed = 1,
	window_sizes = {},
	show_damage_numbers = true,
	chromatic = 1,
	scanlines = 1,
	distortion = true,
	crt = 1,
	dev_promo = true,
	toggle_supporter = true,
	show_friendly_healthbars = 0.9,
	show_enemy_healthbars = 0.9,
	dynamic_camera_zoom = 1,
	zoom_level = 0.5,
	camera_pan_style = "movement",
	skip_tier_upgrade_animation = false,
	toggle_to_see_more_info = true,
	input_style = hash("autodetect"),
	fps_cap = 60,
	vsync = false,
	threat_mode = "default",
	threat_timer = 30,
	difficulty = "normal",
	disable_tutorial = false,
	show_achievements_during_run = true,
	show_oath_progress = true,
	highlight_player = false,
	pause_on_focus_loss = true
}

function settings.populate_missing_settings()
	if settings.values == nil then
		settings.values = {}
	end

	for key, value in pairs(settings.defaults) do
		if settings.values[key] == nil then
			settings.values[key] = value
		end
	end
end

function settings.set_settings_to_default()
	settings.values = {}

	settings.populate_missing_settings()
end

function settings.get_unique_display_id()
	local current_display_id = defos.get_current_display_id()

	if not current_display_id or type(current_display_id) == "userdata" then
		return nil
	end

	local display_ids = defos.get_displays()

	for _, data in pairs(display_ids) do
		if data.id == current_display_id then
			if not data.mode or not data.mode.width or not data.mode.height then
				return nil
			end

			return current_display_id .. "_" .. data.mode.width .. "x" .. data.mode.height
		end
	end
end

function settings.store_window_size()
	if not defos or settings.values.fullscreen then
		return
	end

	local unique_display_id = settings.get_unique_display_id()

	if unique_display_id then
		local x, y, w, h = defos.get_window_size()

		if not x or not y or not w or not h then
			return
		end

		if x < 0 or y < 0 or w < 0 or h < 0 then
			return
		end

		settings.values.window_sizes[unique_display_id] = {
			h = nil,
			w = nil,
			x = nil,
			y = nil,
			x = x,
			y = y,
			w = w,
			h = h
		}
	end
end

function settings.apply_window_size()
	if defos and not is_html5 and not switch then
		defos.set_fullscreen(settings.values.fullscreen)
	end

	if settings.values.fullscreen then
		return
	end

	local unique_display_id = settings.get_unique_display_id()

	if unique_display_id then
		local window_size = settings.values.window_sizes[unique_display_id]

		if window_size and window_size.x and window_size.y and window_size.w and window_size.h then
			defos.set_window_size(window_size.x, window_size.y, window_size.w, window_size.h)
		end
	end
end

function settings.apply_settings(ignore_gain)
	settings.values.calculated_shake = settings.values.shake^0.25

	msg.post("main:/post_processing", "update_settings")

	local function slider_to_gain(slider_value, max_gain)
		if slider_value <= 0 then
			return 0
		end

		local exponent = 1.5
		max_gain = max_gain or 1
		local shaped = slider_value^exponent

		return shaped * max_gain
	end

	settings.values.calculated_sfx_volume = slider_to_gain(settings.values.sfx_volume, 0.76)
	settings.values.calculated_music_volume = slider_to_gain(settings.values.music_volume, 0.86)

	if not ignore_gain then
		sound.set_group_gain("sfx_ui", settings.values.calculated_sfx_volume)
		sound.set_group_gain("sfx_game", settings.values.calculated_sfx_volume)
		sound.set_group_gain("music", settings.values.calculated_music_volume)
		sound.set_group_gain("music_fanfares", settings.values.calculated_music_volume)
	end

	local lang = require("utilities.lang.lang")
	settings.values.language = "en"
	lang.current_language = settings.values.language
	local input = require("utilities.input.input")
	input.detection_style = settings.values.input_style
	local fps = require("utilities.fps.fps")

	fps.set_target_fps(settings.values.fps_cap)
	sys.set_vsync_swap_interval(settings.values.vsync and 1 or 0)

	settings.values.static_threat = settings.values.threat_mode ~= "default"
end

return settings
