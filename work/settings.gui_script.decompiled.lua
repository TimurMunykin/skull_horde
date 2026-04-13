local lang = require("utilities.lang.lang")
local input = require("utilities.input.input")
local savefile = require("savefile.savefile")
local sfx = require("sfx.sfx")
local music = require("music.music")
local util = require("util.util")
local settings = require("utilities.settings.settings")
local menu_button_groups = require("utilities.menu_button_groups.menu_button_groups")
local ui_buttons = require("utilities.ui_buttons.ui_buttons")
local gui_scaling = require("utilities.render_info.gui_scaling")
local render_info = require("utilities.render_info.render_info")
local pausing = require("utilities.pausing.pausing")
local steam_data = require("steamworks_controller.steam_data")
local buttons = {}
local pool_languages = {
	{
		display = "Русский",
		font = "body",
		value = "ru"
	},
	{
		display = "English",
		font = "body",
		value = "en"
	},
	{
		display = "简体中文",
		font = "zhCN_body",
		value = "zhCN"
	},
	{
		display = "日本語",
		font = "ja_body",
		value = "ja"
	},
	{
		display = "한국어",
		font = "ko_body",
		value = "ko"
	},
	{
		display = "Deutsch",
		font = "body",
		value = "de"
	},
	{
		display = "Français",
		font = "body",
		value = "fr"
	},
	{
		display = "Español",
		font = "body",
		value = "es"
	},
	{
		display = "Português brasileiro",
		font = "body",
		value = "ptBR"
	},
	{
		display = "Polski",
		font = "body",
		value = "pl"
	}
}
local pool_input_styles = {
	{
		display = "settings_input_autodetect",
		value = nil,
		value = input.AUTODETECT
	},
	{
		display = "settings_input_force_gamepad",
		value = nil,
		value = input.GAMEPAD
	},
	{
		display = "settings_input_force_keyboard",
		value = nil,
		value = input.KEYBOARD
	}
}
local pool_threat_mode = {
	{
		display = "settings_threat_mode_peril",
		value = "default"
	},
	{
		display = "settings_threat_mode_explorer",
		value = "explorer"
	}
}
local pool_threat_timer = {
	{
		display = 30,
		font = "body",
		value = 30
	},
	{
		display = 40,
		font = "body",
		value = 40
	},
	{
		display = 50,
		font = "body",
		value = 50
	},
	{
		display = 15,
		font = "body",
		value = 15
	},
	{
		display = 20,
		font = "body",
		value = 20
	},
	{
		display = 25,
		font = "body",
		value = 25
	}
}
local pool_difficulty = {
	{
		display = "settings_difficulty_normal",
		value = "normal"
	},
	{
		display = "settings_difficulty_hard",
		value = "hard"
	},
	{
		display = "settings_difficulty_very_hard",
		value = "very_hard"
	},
	{
		display = "settings_difficulty_easy",
		value = "easy"
	}
}
local pool_fps_cap = {
	{
		display = 30,
		font = "body",
		value = 30
	},
	{
		display = 40,
		font = "body",
		value = 40
	},
	{
		display = 60,
		font = "body",
		value = 60
	},
	{
		display = 75,
		font = "body",
		value = 75
	},
	{
		display = 90,
		font = "body",
		value = 90
	},
	{
		display = 120,
		font = "body",
		value = 120
	},
	{
		display = 144,
		font = "body",
		value = 144
	},
	{
		display = "settings_fps_cap_variable",
		font = "body",
		value = 0
	}
}
local pool_camera_pan_style = {
	{
		display = "settings_camera_pan_style_movement",
		value = "movement"
	},
	{
		display = "settings_camera_pan_style_mouse",
		value = "mouse"
	},
	{
		display = "settings_camera_pan_style_none",
		value = "none"
	}
}
local supporter_effects = steam_data.dlc_owned.skull_horde_supporters_pack and {
	{
		descriptor = "settings_toggle_supporter",
		settings_variable = "toggle_supporter",
		template_type = "tick"
	}
} or {}
local button_loadouts = {
	default = nil,
	default_audio = nil,
	default_camera = nil,
	default_difficulty = nil,
	default_display = nil,
	default_gameplay = nil,
	default_general = nil,
	default_input = nil,
	switch = nil,
	default = {
		{
			descriptor = "settings_general",
			submenu = "default_general",
			template_type = "submenu_button"
		},
		{
			descriptor = "settings_display",
			submenu = "default_display",
			template_type = "submenu_button"
		},
		{
			descriptor = "settings_camera",
			submenu = "default_camera",
			template_type = "submenu_button"
		},
		{
			descriptor = "settings_audio",
			submenu = "default_audio",
			template_type = "submenu_button"
		},
		{
			descriptor = "settings_gameplay",
			submenu = "default_gameplay",
			template_type = "submenu_button"
		},
		{
			descriptor = "settings_heading_difficulty",
			submenu = "default_difficulty",
			template_type = "submenu_button"
		},
		{
			descriptor = "settings_input",
			submenu = "default_input",
			template_type = "submenu_button"
		}
	},
	default_general = {
		{
			descriptor = "settings_language",
			pool = nil,
			settings_variable = "language",
			template_type = "cycle",
			pool = pool_languages
		},
		{
			descriptor = "settings_dev_promo",
			settings_variable = "dev_promo",
			template_type = "tick"
		},
		unpack(supporter_effects),
		{
			descriptor = "settings_tutorial",
			template_type = "generic_button",
			value = "settings_reset_tutorial"
		},
		{
			descriptor = "settings_disable_tutorial",
			settings_variable = "disable_tutorial",
			template_type = "tick"
		},
		{
			descriptor = "settings_default_settings",
			template_type = "generic_button",
			value = "settings_reset_settings"
		}
	},
	default_display = {
		{
			descriptor = "settings_fullscreen",
			settings_variable = "fullscreen",
			template_type = "tick"
		},
		{
			descriptor = "settings_fps_cap",
			pool = nil,
			settings_variable = "fps_cap",
			template_type = "cycle",
			pool = pool_fps_cap
		},
		{
			descriptor = "settings_vsync",
			settings_variable = "vsync",
			template_type = "tick"
		},
		{
			descriptor = "settings_screen_shake",
			settings_variable = "shake",
			template_type = "slider"
		},
		{
			descriptor = "settings_crt",
			settings_variable = "crt",
			template_type = "slider"
		},
		{
			descriptor = "settings_scanlines",
			settings_variable = "scanlines",
			template_type = "slider"
		},
		{
			descriptor = "settings_chromatic",
			settings_variable = "chromatic",
			template_type = "slider"
		},
		{
			descriptor = "settings_distortion",
			settings_variable = "distortion",
			template_type = "tick"
		}
	},
	default_camera = {
		{
			descriptor = "settings_dynamic_camera_zoom",
			settings_variable = "dynamic_camera_zoom",
			template_type = "slider"
		},
		{
			descriptor = "settings_zoom_level",
			settings_variable = "zoom_level",
			template_type = "slider"
		},
		{
			descriptor = "settings_camera_pan_style",
			pool = nil,
			settings_variable = "camera_pan_style",
			template_type = "cycle",
			pool = pool_camera_pan_style
		}
	},
	default_audio = {
		{
			descriptor = "settings_sfx",
			settings_variable = "sfx_volume",
			template_type = "slider"
		},
		{
			descriptor = "settings_music",
			settings_variable = "music_volume",
			template_type = "slider"
		}
	},
	default_gameplay = {
		{
			descriptor = "settings_show_damage_numbers",
			settings_variable = "show_damage_numbers",
			template_type = "tick"
		},
		{
			descriptor = "settings_show_friendly_healthbars",
			settings_variable = "show_friendly_healthbars",
			template_type = "slider"
		},
		{
			descriptor = "settings_show_enemy_healthbars",
			settings_variable = "show_enemy_healthbars",
			template_type = "slider"
		},
		{
			descriptor = "settings_skip_tier_upgrade_animation",
			settings_variable = "skip_tier_upgrade_animation",
			template_type = "tick"
		},
		{
			descriptor = "settings_pause_on_focus_loss",
			settings_variable = "pause_on_focus_loss",
			template_type = "tick"
		},
		{
			descriptor = "settings_toggle_to_see_more_info",
			settings_variable = "toggle_to_see_more_info",
			template_type = "tick"
		},
		{
			descriptor = "settings_show_achievements_during_run",
			settings_variable = "show_achievements_during_run",
			template_type = "tick"
		},
		{
			descriptor = "settings_show_oath_progress",
			settings_variable = "show_oath_progress",
			template_type = "tick"
		},
		{
			descriptor = "settings_highlight_player",
			settings_variable = "highlight_player",
			template_type = "tick"
		}
	},
	default_difficulty = {
		{
			descriptor = "settings_threat_mode",
			pool = nil,
			settings_variable = "threat_mode",
			template_type = "cycle",
			pool = pool_threat_mode
		},
		{
			descriptor = "settings_threat_timer",
			pool = nil,
			settings_variable = "threat_timer",
			template_type = "cycle",
			pool = pool_threat_timer
		},
		{
			descriptor = "settings_difficulty",
			pool = nil,
			settings_variable = "difficulty",
			template_type = "cycle",
			pool = pool_difficulty
		}
	},
	default_input = {
		{
			descriptor = "settings_input_rebinding",
			template_type = "generic_button",
			value = "settings_rebind_here"
		},
		{
			descriptor = "settings_input_style",
			pool = nil,
			settings_variable = "input_style",
			template_type = "cycle",
			pool = pool_input_styles
		}
	},
	switch = {}
}

local function reset_button_loadout(self)
	menu_button_groups.toggle_group("settings", "false")

	for i, button_data in ipairs(buttons) do
		gui.delete_node(button_data.button_nodes.holder)
		menu_button_groups.remove_button_from_group("settings", button_data.ui_button_id)
	end

	buttons = {}
end

local function create_button_node(self, button_data, template_type, descriptor, position, settings_variable)
	local template_data = self.button_templates[template_type]
	local template_node = template_data.node
	local new_node = gui.clone_tree(template_node)

	gui.set_position(new_node[template_data.holder], position)

	if template_data.descriptor then
		gui.set_text(new_node[template_data.descriptor], descriptor)
	end

	local button_nodes, ui_button_id = nil
	local biases = {
		down = nil,
		down = vmath.vector3(0.25, -0.75, 0)
	}

	if template_type == "tick" then
		button_nodes = {
			hit = nil,
			holder = nil,
			scale = nil,
			holder = new_node[hash("tick_holder")],
			hit = new_node[hash("tick_hit")],
			scale = new_node[hash("tick_scale")]
		}
		ui_button_id = ui_buttons.new_button(descriptor, descriptor, "scale", button_nodes)

		menu_button_groups.add_button_to_group("settings", ui_button_id, button_nodes.holder, nil, biases)
	elseif template_type == "cycle" then
		button_nodes = {
			hit = nil,
			holder = nil,
			scale = nil,
			text = nil,
			holder = new_node[hash("cycle_holder")],
			hit = new_node[hash("cycle_hit")],
			scale = new_node[hash("cycle_scale")],
			text = new_node[hash("cycle_value")]
		}
		ui_button_id = ui_buttons.new_button(descriptor, descriptor, "outline_pulse_scale_clone", button_nodes)

		menu_button_groups.add_button_to_group("settings", ui_button_id, button_nodes.holder, nil, biases)
	elseif template_type == "slider" then
		button_nodes = {
			drag = nil,
			hit = nil,
			holder = nil,
			range = nil,
			scale = nil,
			holder = new_node[hash("slider_holder")],
			range = new_node[hash("slider_range")],
			scale = new_node[hash("slider_scale")],
			drag = new_node[hash("slider_drag")],
			hit = new_node[hash("slider_hit")]
		}
		ui_button_id = ui_buttons.new_slider(descriptor, 0.75, descriptor, "tint", button_nodes)

		menu_button_groups.add_button_to_group("settings", ui_button_id, button_nodes.holder, nil, biases)
	elseif template_type == "generic_button" then
		button_nodes = {
			hit = nil,
			holder = nil,
			scale = nil,
			text = nil,
			holder = new_node[hash("generic_button_holder")],
			hit = new_node[hash("generic_button_hit")],
			scale = new_node[hash("generic_button_scale")],
			text = new_node[hash("generic_button_value")]
		}

		gui.set_text(button_nodes.text, button_data.value)

		ui_button_id = ui_buttons.new_button(descriptor, descriptor, "outline_pulse_scale_clone", button_nodes)

		menu_button_groups.add_button_to_group("settings", ui_button_id, button_nodes.holder, nil, biases)
	elseif template_type == "submenu_button" then
		button_nodes = {
			hit = nil,
			holder = nil,
			scale = nil,
			text = nil,
			holder = new_node[hash("submenu_button_holder")],
			hit = new_node[hash("submenu_button_hit")],
			scale = new_node[hash("submenu_button_scale")],
			text = new_node[hash("submenu_button_value")]
		}

		gui.set_text(button_nodes.text, button_data.descriptor)

		ui_button_id = ui_buttons.new_button(descriptor, descriptor, "outline_pulse_scale_clone", button_nodes)

		menu_button_groups.add_button_to_group("settings", ui_button_id, button_nodes.holder, nil, biases)
	end

	table.insert(buttons, {
		button_data = nil,
		button_nodes = nil,
		cloned_nodes = nil,
		descriptor = nil,
		position = nil,
		settings_variable = nil,
		template_type = nil,
		ui_button_id = nil,
		template_type = template_type,
		button_data = button_data,
		descriptor = descriptor,
		button_nodes = button_nodes,
		settings_variable = settings_variable,
		position = position,
		cloned_nodes = new_node,
		ui_button_id = ui_button_id
	})
end

local function generate_button_loadout(self, loadout_id)
	local start_y = 110
	local button_spacing = 25
	local cumulative_spacing = 0
	local data = nil

	for i = 1, #button_loadouts[loadout_id] do
		data = button_loadouts[loadout_id][i]

		if data then
			cumulative_spacing = cumulative_spacing + button_spacing

			create_button_node(self, data, data.template_type, data.descriptor, vmath.vector3(0, start_y - cumulative_spacing, 0), data.settings_variable)
		end
	end
end

local function update_lang(self)
	for i, data in ipairs(buttons) do
		if data.template_type == "submenu_button" then
			lang.set_gui_text(data.cloned_nodes[hash("submenu_button_value")], "body", data.descriptor)
		else
			lang.set_gui_text(data.cloned_nodes[self.button_templates[data.template_type].descriptor], "body", data.descriptor)
			lang.format_gui_text(data.cloned_nodes[self.button_templates[data.template_type].descriptor])

			if data.template_type == "generic_button" then
				lang.set_gui_text(data.cloned_nodes[hash("generic_button_value")], "body", data.button_data.value)
			end
		end
	end

	lang.set_gui_text("settings_text", "heading", "main_menu_settings")
	lang.set_gui_text("back_text", "body", "button_back")
end

local function show_settings_explainer(id)
	local node = gui.get_node("settings_explainer")

	if not id then
		gui.set_text(node, "")

		return
	end

	id = id .. "_explainer"

	if lang.does_text_exist(id) then
		lang.set_gui_text(node, "body", id)
		lang.format_gui_text(node)
	else
		gui.set_text(node, "")
	end
end

local function set_enabled(self, state, notify_enabler, unpause)
	if state == true then
		msg.post(".", "enable")
		menu_button_groups.toggle_group("settings", true, true)
		menu_button_groups.set_focus_to_start("settings")
		pausing.toggle_suppress_pause_menu(true)
		show_settings_explainer()
	else
		msg.post(".", "disable")
		menu_button_groups.toggle_group("settings", false)

		if unpause then
			pausing.toggle_suppress_pause_menu(false)
		end

		if notify_enabler and self.settings_enabler then
			msg.post(self.settings_enabler, "settings_completed")

			self.settings_enabler = nil
		end
	end
end

local function get_button_data_from_button_id(self, button_id)
	for i, data in ipairs(buttons) do
		if button_id == data.descriptor then
			return data
		end
	end
end

local function match_state_to_settings(self)
	local settings_value = nil

	for _, data in ipairs(buttons) do
		settings_value = settings.values[data.settings_variable]

		if data.template_type == "slider" then
			ui_buttons.slider_set_value(data.descriptor, settings_value)
		elseif data.template_type == "tick" then
			if settings_value then
				gui.play_flipbook(data.cloned_nodes[hash("tick_box")], hash("tick_full"))
			else
				gui.play_flipbook(data.cloned_nodes[hash("tick_box")], hash("tick_empty"))
			end
		elseif data.template_type == "cycle" then
			local display = ""
			local font = nil

			for i, pool_data in ipairs(data.button_data.pool) do
				if pool_data.value == settings_value then
					display = lang.txt(pool_data.display)
					font = pool_data.font or lang.get_font("body")

					break
				end
			end

			gui.set_text(data.cloned_nodes[hash("cycle_value")], display)

			if font then
				gui.set_font(data.cloned_nodes[hash("cycle_value")], font)
			end
		end
	end
end

local function is_last_button(button_id)
	return buttons[#buttons].button_data.descriptor == button_id
end

local function handle_input(self, button_id, state)
	local button_data = get_button_data_from_button_id(self, button_id)

	if not button_data then
		return false
	end

	if button_data.template_type == "submenu_button" then
		if button_data.button_data.submenu then
			table.insert(self.submenu_history, button_data.button_data.submenu)
			reset_button_loadout(self)
			generate_button_loadout(self, button_data.button_data.submenu)
			match_state_to_settings(self)
			update_lang(self)
			menu_button_groups.toggle_group("settings", true)
			menu_button_groups.go_to("settings", button_loadouts[button_data.button_data.submenu][1].descriptor)
		end

		return false
	elseif button_data.template_type == "tick" then
		settings.values[button_data.settings_variable] = not settings.values[button_data.settings_variable]

		return true
	elseif button_data.template_type == "slider" then
		settings.values[button_data.settings_variable] = state

		return true
	elseif button_data.template_type == "cycle" then
		local current_value = settings.values[button_data.settings_variable]
		local current_index = 1

		for i, pool_data in ipairs(button_data.button_data.pool) do
			if pool_data.value == current_value then
				current_index = i

				break
			end
		end

		current_index = current_index + 1

		if current_index > #button_data.button_data.pool then
			current_index = 1
		end

		settings.values[button_data.settings_variable] = button_data.button_data.pool[current_index].value

		return true
	end
end

local function process_back(self)
	if #self.submenu_history == 0 then
		set_enabled(self, false, true, true)
	else
		if #self.submenu_history == 1 then
			self.submenu_history = {}

			reset_button_loadout(self)
			generate_button_loadout(self, self.default_loadout)
		else
			local loadout = self.submenu_history[#self.submenu_history - 1]

			util.splice(self.submenu_history, #self.submenu_history, 1)
			reset_button_loadout(self)
			generate_button_loadout(self, loadout)
		end

		match_state_to_settings(self)
		update_lang(self)
		menu_button_groups.toggle_group("settings", true, true)

		if not input.using_mouse then
			menu_button_groups.set_focus_to_start("settings")
		end
	end
end

local function apply_and_store_settings(self)
	settings.store_window_size()
	match_state_to_settings(self)
	settings.apply_settings(true)
	settings.apply_window_size()
	savefile.save_settings()
	update_lang(self)
	sfx.reapply_custom_group_gains()
	music.reapply_custom_group_gains()
end

function _env:init()
	self.submenu_history = {}

	menu_button_groups.new_group("settings")

	self.button_templates = {
		cycle = nil,
		generic_button = nil,
		slider = nil,
		submenu_button = nil,
		tick = nil,
		tick = {
			descriptor = nil,
			holder = nil,
			node = nil,
			node = gui.get_node("tick_holder"),
			holder = hash("tick_holder"),
			descriptor = hash("tick_descriptor")
		},
		slider = {
			descriptor = nil,
			holder = nil,
			node = nil,
			node = gui.get_node("slider_holder"),
			holder = hash("slider_holder"),
			descriptor = hash("slider_descriptor")
		},
		cycle = {
			descriptor = nil,
			holder = nil,
			node = nil,
			node = gui.get_node("cycle_holder"),
			holder = hash("cycle_holder"),
			descriptor = hash("cycle_descriptor")
		},
		generic_button = {
			descriptor = nil,
			holder = nil,
			node = nil,
			node = gui.get_node("generic_button_holder"),
			holder = hash("generic_button_holder"),
			descriptor = hash("generic_button_descriptor")
		},
		submenu_button = {
			holder = nil,
			node = nil,
			node = gui.get_node("submenu_button_holder"),
			holder = hash("submenu_button_holder")
		}
	}
	local button_loadout = "default"

	if is_html5 then
		button_loadout = "html5"
	elseif switch then
		button_loadout = "switch"
	end

	self.default_loadout = button_loadout

	generate_button_loadout(self, self.default_loadout)
	menu_button_groups.add_button_to_group("settings", ui_buttons.new_button("back", "back", "outline_pulse_scale"), gui.get_node("back_hit"), nil, {})
	match_state_to_settings(self)
	update_lang(self)
	gui.set_render_order(11)

	self.container = gui.get_node("container")

	gui.set_position(self.container, vmath.vector3(render_info.project_width * 0.5, render_info.project_height * 0.5, 0))

	local is_debug = ""

	if sys.get_engine_info().is_debug then
		is_debug = "-debug"
	end

	local system_name = sys.get_sys_info().system_name
	local system_version = sys.get_sys_info().system_version

	gui.set_text(gui.get_node("version"), "Version: " .. sys.get_config("project.version") .. " Defold " .. sys.get_engine_info().version .. "-" .. string.sub(sys.get_engine_info().version_sha1, 1, 5) .. is_debug .. "-" .. system_name .. system_version)
	msg.post(".", "acquire_input_focus")
	set_enabled(self, false, false)
end

function _env:final()
	settings.store_window_size()
	savefile.save_settings()
end

function _env:update(dt)
	gui_scaling.set_container_position(self.container)
	gui_scaling.set_container_scale(self.container, render_info.resolution_scale)
end

function _env:on_message(message_id, message, sender)
	if message_id == hash("state_change") then
		if ui_buttons.get_type(message.button_id) ~= ui_buttons.SLIDER then
			sfx.play_sound(sfx.sounds.ui_select)
		end

		local button_data = get_button_data_from_button_id(self, message.button_id)

		if button_data and message.state then
			-- Nothing
		end

		if handle_input(self, message.button_id, message.state) then
			apply_and_store_settings(self)
		elseif message.button_id == "back" then
			process_back(self)
		elseif message.button_id == "settings_input_rebinding" then
			set_enabled(self, false, false, false)
			msg.post("menus:/input_rebinding", "set_enabled", {
				state = true
			})
			msg.post("menus:/input_rebinding", "set_bg", {
				state = nil,
				state = self.bg
			})
		elseif message.button_id == "settings_tutorial" then
			savefile.saved_data.tutorial = {}
		elseif message.button_id == "settings_default_settings" then
			settings.set_settings_to_default()
			apply_and_store_settings(self)
		end
	elseif message_id == hash("focus_change") then
		self.current_button_id = message.button_id

		if message.button_id then
			sfx.play_sound(sfx.sounds.ui_hover)
		end

		show_settings_explainer(message.button_id)
	elseif message_id == hash("set_enabled") then
		set_enabled(self, message.state)

		if message.state and message.enabler then
			self.settings_enabler = sender
		end
	elseif message_id == hash("set_bg") then
		gui.set_enabled(gui.get_node("bg"), message.state)

		self.bg = message.state
	end
end

function _env:on_input(action_id, action)
	local action_name = input.process_action_id(action_id, action, nil, true)

	if action_name == input.BACK and action.released then
		sfx.play_sound(sfx.sounds.ui_select)
		process_back(self)
	end

	menu_button_groups.process_group_input("settings", action_id, action, gui.get_scale(self.container).y)
end
