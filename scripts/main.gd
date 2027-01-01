extends Control


const GC_VERSION := "1.1.4"

var state: GalaxyState
var selected_fleet: Fleet = null
var pending_dest: StringName = &""
var _inspect_id: StringName = &""
var _hover_id: StringName = &""
var _press_pos := Vector2.ZERO
var _press_active := false
var _press_moved := false
var _pan_button_down := false
var _credits_badge: Control
var _credits_value: Label
var _credits_income: Label
var _notice: String = ""

var _topbar: Control
var _topbar_bg: ColorRect
var _bottombar: Control
var _gear_button: Button
var _settings_popup: Control
var _settings_scrim: Control
var _panel_title: Label
var _turn_box: VBoxContainer
var _turn_icon: TextureRect
var _turn_label: Label
var _status_row: HBoxContainer
var _status_me_icon: TextureRect
var _status_me_count: Label
var _status_them_icon: TextureRect
var _status_them_count: Label
var _panel_body: RichTextLabel
var _end_turn_button: Button
var _battle_box: HBoxContainer
var _move_button: Button
var _cancel_button: Button
var _buy_button: Button
var _reinforce_button: Button
var _training_button: Button
var _row_mouse: Control
var _row_battle: Control
var _kyber_setup_button: Button
var _music_toggle_button: Button
var _saves_modal: Control
var _autosave_key: String = ""
var _ai_opening_seed: int = -1
const AI_OPENING_DELAY_S := 1.2
const AI_FIRST_STEP_S := 1.1
const AI_MOVE_PAUSE_S := 0.8
const AI_UPGRADE_STEP_S := 1.3
var _display_toggle_button: Button

var _kyber_modal: Control
const INVITE_POLL_S := 3.0
var _invite_wanted := false
var _invite_sent_key := ""
var _server_details: Dictionary = {}
var _server_line: Label
var _invite_wait_s := 0.0
var _joined_server_id := ""
var _online_code := ""
var _kyber_join: KyberJoin
var _join_status := ""
var _join_wait_s := 0.0
var _join_battle := ""
var _kyber_path_edit: LineEdit
var _kyber_status_label: Label
var _kyber_message: String = ""

var _kyber_link: KyberLink
var _link_wanted := false
var _kyber_log_reader: KyberLogReader
var _kyber_watch := KyberMatchWatch.new()
const DECLARATION_WAIT_S := 45.0
var _kyber_staged: Dictionary = {}
var _kyber_awaiting: Dictionary = {}
var _kyber_match_live := false
var _coop_result_unlock_ms: int = 0
var _coop_result_armed := false
var _last_link_status: int = -1
var _kyber_play_button: Button
var _kyber_connect_button: Button
var _restart_status: Label
const IAO_URL := "https://www.nexusmods.com/starwarsbattlefront22017/mods/13320"
var _next_capture_all := false
var _restarting := false
var _kyber_end_row: HBoxContainer
var _kyber_result_label: Label
var _kyber_apply_button: Button
var _win_buttons: Array[Button] = []
var _more_button: Button
var _more_popup: Control
var _more_scrim: Control
var _more_menu_box: VBoxContainer
var _abandon_button: Button
var _restart_battle_button: Button
var _log_modal: Control
var _log_text: TextEdit
var _grpc_cmd_edit: LineEdit
var _log_shown_count: int = -1
var _difficulty_modal: Control
var _start_screen: Control
var _no_campaign := false
var _victory_modal: Control
var _offline_briefing_modal: Control
var _offline_setup_button: Button
var _victory_modal_shown_for: StringName = &""

var _gc_net: GcNet = null

var _relay: GcRelay = null
var _watching := false
var _watch_battle: Dictionary = {}
var _watch_victor: StringName = Faction.NEUTRAL
var _relay_modal: Control = null
var _relay_status: Label = null
var _gc_net_udp_fallback: GcNet = null
var _gc_net_relay: GcNet = null
const RELAY_PREFIX := "relay:"
var _last_join_ip: String = ""
var _last_join_port: int = 0
var _disconnect_modal: Control = null
var _net_detected_ip: String = ""
var _net_ip_request: HTTPRequest = null

var _galaxy_root: Node3D
var _decoration_stars: Node3D
var _decor_star_nodes: Array[Sprite3D] = []
var _decor_star_texture: Texture2D
var _zoom_starfield: MultiMeshInstance3D
var _zoom_starfield_mat: ShaderMaterial
var _zoom_starfield_alpha := 0.0
var _camera: Camera3D
var _planets_root: Node3D
var _planet_nodes: Dictionary = {}
var _planet_glow_base_modulate: Dictionary = {}
var _planet_body_nodes: Dictionary = {}

var _atmosphere_tint: Dictionary = {}
var _atmosphere_layer: Control
var _atmosphere_glow_nodes: Dictionary = {}

var _insignia_layer: Control
var _insignia_icon_nodes: Dictionary = {}
var _insignia_glow_nodes: Dictionary = {}
var _insignia_glow_texture: GradientTexture2D

var _fleets_root: Node3D
var _fleet_nodes: Dictionary = {}
var _fleet_targets: Dictionary = {}

var _sky_layers: Array = []
var _galaxy_model_mat: ShaderMaterial
var _galaxy_model_disk: MeshInstance3D
var _bg_shader_mat: ShaderMaterial
var _bg_node: MeshInstance3D
var _bg_dist_k := 0.0
var _zoom_t := 0.0
var _zoom_planet_id: StringName = &""
var _zoom_target_pos := Vector3.ZERO
var _zoom_target_pos_raw := Vector3.ZERO
var _zoom_tween: Tween
var _view_zoom_target := 0.0

const BACKGROUND_TEX := "res://ui/art/background.jpg"
const GALAXY_DIR := "res://ui/art/galaxy/"
const GALAXY_LAYER_COUNT := 6
const GALAXY_QUAD := Vector2(70.0, 35.0)
const DEEP_STAR_COUNT := 5200
const DEEP_STAR_SEED := 0x7E3A51
const DEEP_STAR_Z_MIN := -45.0
const DEEP_STAR_Z_MAX := -22.0
const DEEP_STAR_HALF_X := 50.0
const DEEP_STAR_HALF_Y := 32.0
const DEEP_STARS_SHADER := preload("res://ui/deep_stars.gdshader")
const DECOR_STAR_COUNT := 300
const DECOR_STAR_SEED := 0x2B7E51
const GALAXY_UV_CROP := 0.10

const GALAXY_MODEL := "res://3D/galaxy/source/galaxy.fbx"
const GALAXY_MODEL_TEX := "res://3D/galaxy/textures/glaxy.png"
const GALAXY_MODEL_MESH_NAME := "Galaxy"
const GALAXY_SPHERE_MESH_NAME := "Sphere001"
const GALAXY_SPHERE_TEX := "res://3D/galaxy/textures/qj.png"
const GALAXY_MODEL_NATIVE_WIDTH := 1.807268
const GALAXY_SPHERE_NATIVE_DIAM := 8.0
const GALAXY_MODEL_DIAMETER := 56.0
const GALAXY_MODEL_POS := Vector3(0.0, 3.8, -1.8)
const GALAXY_MODEL_TILT_DEG := Vector3(-53.0, 0.0, 5.0)
const GALAXY_MODEL_MIRROR := true
const GALAXY_MODEL_SPIN_DEG_S := 0.3
const GALAXY_MODEL_OPACITY := 0.25
const GALAXY_MODEL_TINT := Color(0.6, 0.67, 0.92)
const GALAXY_MODEL_EDGE_START := 0.44
const GALAXY_SPHERE_RADIUS := 120.0
const GALAXY_SPHERE_OPACITY := 0.4

const GALAXY_LAYOUT := {
	&"kamino": Vector2(-0.92, -0.12),
	&"kamino_naboo_space": Vector2(-0.55, 0.10),
	&"naboo": Vector2(-0.25, 0.56),
	&"naboo_kashyyyk_space": Vector2(0.08, 0.50),
	&"kashyyyk": Vector2(0.35, 0.64),
	&"felucia_kashyyyk_space": Vector2(0.40, 0.22),
	&"naboo_felucia_space": Vector2(-0.15, -0.10),
	&"felucia": Vector2(0.25, -0.20),
	&"geonosis_felucia_space": Vector2(0.74, -0.20),
	&"geonosis": Vector2(1.12, 0.32),
	&"kashyyyk_geonosis_space": Vector2(0.735, 0.48),
}
const MAP_SPREAD := Vector2(13.6, 5.6)
const MAP_Y_OFFSET := 0.4

const PLANET_ART := {
	&"kamino": {"tex": "res://ui/art/Kamino.jpg", "tint": Color(0.16, 0.28, 0.58), "roughness_value": 0.38},
	&"geonosis": {
		"tex": "res://ui/art/planets/geonosis_diffuse.jpg",
		"normal": "res://ui/art/planets/geonosis_normal.png",
	},
	&"naboo": {
		"tex": "res://ui/art/planets/naboo_diffuse.jpg",
		"roughness": "res://ui/art/Naboo/Exotic 01 (Roughness) 4k.png",
		"bump": "res://ui/art/Naboo/Exotic 01 (Bump) 4k.png",
	},
	&"kashyyyk": {
		"tex": "res://ui/art/planets/kashyyyk_diffuse.jpg",
		"normal": "res://ui/art/planets/kashyyyk_normal.png",
		"roughness": "res://ui/art/planets/kashyyyk_rough.png",
	},
	&"felucia": {
		"tex": "res://ui/art/planets/felucia_diffuse.jpg",
		"normal": "res://ui/art/planets/felucia_normal.png",
		"roughness": "res://ui/art/planets/felucia_rough.png",
	},
}
const PLANET_FALLBACK_TINT := Color("cfcabf")
const MODEL_FAKE_LIT_SHADER := preload("res://ui/model_fake_lit.gdshader")
const EDGE_GLOW_SHADER := preload("res://ui/planet_edge_glow.gdshader")
const ATMOSPHERE_TINT_DEFAULT := Color(0.72, 0.86, 1.0)
const EDGE_GLOW_MIN_SCREEN_R := 8.0
const PLANET_MESH_R := .20
const PLANET_GLOW := 2.0
const PLANET_GLOW_ENERGY := 1.7
const STAR_GLOW := 0.44
const PLANET_NORTH_SCALE_MIN := 0.65

const GLOW_NEUTRAL := Color(1.0, 0.92, 0.72)
const GLOW_FRIENDLY := Color(0.35, 0.55, 1.0)
const GLOW_HOSTILE := Color(1.0, 0.28, 0.22)

const FACTION_INSIGNIA := {
	Faction.REPUBLIC: preload("res://ui/art/Insignia_Logos/Republic_Emblem.svg"),
	Faction.SEPARATIST: preload("res://ui/art/Insignia_Logos/CIS_roundel.svg"),
	Faction.EMPIRE: preload("res://ui/art/Insignia_Logos/Imperial_Emblem.svg"),
	Faction.REBELLION: preload("res://ui/art/Insignia_Logos/Alliance_Starbird.svg"),
	Faction.FIRST_ORDER: preload("res://ui/art/Insignia_Logos/First_Order.svg"),
	Faction.RESISTANCE: preload("res://ui/art/Insignia_Logos/Resistance_starbird.svg"),
}
const MINI_MAP := preload("res://ui/mini_map.gd")
const PANEL_SCAN_SHADER := preload("res://ui/panel_scan.gdshader")
const INSIGNIA_RECOLOR_SHADER := preload("res://ui/insignia_recolor.gdshader")
const SPLASH_LOGO := preload("res://images/SWBF2_GC_Logo.png")
const SPLASH_WIPE_SHADER := preload("res://ui/splash_wipe.gdshader")
const SPLASH_WIPE_TIME := 1.45
const SPLASH_HOLD_TIME := 0.6
const SPLASH_WIPE_OUT_TIME := 0.9
const INSIGNIA_SCALE := 1.1
const INSIGNIA_GLOW_SCALE := 1.35
const INSIGNIA_NORTH_GAP := 10.0
const INSIGNIA_OPACITY := 0.97

const FLEET_ART := {
	Faction.REPUBLIC: {
		"model": "res://3D/venator-imperial/VenatorImp.obj",
		"fix": Vector3(0.0, 90.0, 0.0),
		"rot": Vector3(30.0, 15.0, 15.0),
		"hull": {"albedo": Color(0.92, 0.94, 0.97), "roughness": 0.55, "metallic": 0.15, "specular": 0.4},
	},
	Faction.SEPARATIST: {
		"model": "res://3D/star-wars-separatist-dreadnaught/source/Dreadnought.glb",
		"rot": Vector3(-60.0, 0.0, -50.0),
		"tex": "res://3D/star-wars-separatist-dreadnaught/textures/Dreadnaught_diffuse.png",
		"normal": "res://3D/star-wars-separatist-dreadnaught/textures/Dreadnaught_normal.png",
	},
}

const GCW_LAYOUT := {
	&"death_star_ii": Vector2(-0.97, 0.08),
	&"endor": Vector2(-0.67, -0.28),
	&"hoth": Vector2(1.14, -0.70),
	&"bespin": Vector2(1.05, -0.13),
	&"kessel": Vector2(-0.11, 0.20),
	&"scarif": Vector2(0.73, 0.48),
	&"tatooine": Vector2(0.39, -0.59),
	&"yavin_iv": Vector2(0.19, 0.29),
	&"endor_kessel_space": Vector2(-0.51, 0.19),
	&"endor_tatooine_1_space": Vector2(-0.31, -0.43),
	&"endor_tatooine_2_space": Vector2(-0.02, -0.50),
	&"bespin_scarif_space": Vector2(0.87, 0.15),
	&"kessel_scarif_space": Vector2(0.12, 0.58),
	&"kessel_scarif_space_2": Vector2(0.40, 0.6),
	&"bespin_tatooine_space": Vector2(0.70, -0.36),
	&"scarif_tatooine_space": Vector2(0.53, 0.01),
	&"scarif_yavin_space": Vector2(0.48, 0.29),
	&"tatooine_yavin_space": Vector2(0.18, -0.13),
}
const GCW_PLANET_ART := {
	&"hoth": {
		"tex": "res://ui/art/planets/hoth_diffuse.jpg",
		"normal": "res://ui/art/planets/hoth_normal.png",
		"tint": Color(0.92, 0.96, 1.05),
	},
	&"endor": {
		"tex": "res://ui/art/planets/endor_diffuse.jpg",
		"normal": "res://ui/art/planets/endor_normal.png",
	},
	&"tatooine": {
		"tex": "res://ui/art/planets/tatooine_diffuse.jpg",
		"normal": "res://ui/art/planets/tatooine_normal.png",
		"normal_scale": 0.6,
		"roughness": "res://ui/art/planets/tatooine_rough.png",
		"tint": Color(1.5, 1.28, 0.9),
	},
	&"scarif": {
		"tex": "res://ui/art/planets/scarif_diffuse.jpg",
		"normal": "res://ui/art/planets/scarif_normal.png",
		"tint": Color(1.35, 1.5, 1.5),
	},
	&"kessel": {"tex": "res://ui/art/planets/kessel_diffuse.png", "tint": Color(0.8, 0.78, 0.82), "normal": "res://ui/art/planets/geonosis_normal.png", "normal_scale": 0.5},
	&"bespin": {"tex": "res://ui/art/planets/bespin_diffuse.png", "roughness_value": 0.55},
	&"yavin_iv": {"tex": "res://ui/art/planets/yavin_diffuse.png", "normal": "res://ui/art/planets/endor_normal.png", "normal_scale": 0.5},
	&"death_star_ii": {
		"model": "res://ui/art/DeathStarII/source/again.FBX.fbx",
		"dedupe_meshes": true,
		"rot": Vector3(-12.0, 295.0, 0.0),
		"tex": "res://ui/art/DeathStarII/textures/greebsplane_dDo_g.jpg",
		"normal": "res://ui/art/DeathStarII/textures/DeathStarPlane_Normal.tga.png",
		"tint": Color(1.0, 1.0, 1.0),
		"unshaded": true,
		"no_atmosphere": true,
	},
}
const GCW_FLEET_ART := {
	Faction.EMPIRE: {
		"model": "res://3D/imperial_star_destroyer/scene.gltf",
		"rot": Vector3(16.0, 26.0, 0.0),
	},
	Faction.REBELLION: {
		"model": "res://3D/mon_calamari_cruiser/scene.gltf",
		"rot": Vector3(16.0, 40.0, 0.0),
	},
}

const SEQUEL_LAYOUT := {
	&"starkiller_base": Vector2(-0.55, 1.35),
	&"ajankloss_starkiller_space": Vector2(-0.20, 1.51),
	&"ajan_kloss": Vector2(0.23, 1.58),
	&"crait_ajankloss_space_3": Vector2(0.62, 1.250),
	&"crait_ajankloss_space_2": Vector2(0.55, 0.64),
	&"crait_ajankloss_space_2b": Vector2(0.80, 0.41),
	&"crait_ajankloss_space_1": Vector2(0.45, 0.07),
	&"crait": Vector2(0.15, -0.55),
	&"takodana_crait_space": Vector2(-0.325, -0.725),
	&"takodana": Vector2(-0.65, -0.70),
	&"jakku_takodana_space": Vector2(-0.80, -0.325),
	&"crait_jakku_space": Vector2(-0.260, -0.05),
	&"jakku": Vector2(-0.52, 0.15),
	&"starkiller_jakku_space": Vector2(-0.58, 0.75),
	&"starkiller_jakku_outer_space": Vector2(-0.9, 0.72),
}
const SEQUEL_PLANET_ART := {
	&"starkiller_base": {
		"model": "res://ui/art/Starkiller Base/starkiller_base_original_model/StarKillerBaseV2.glb",
		"rot": Vector3(-10.0, 40.0, 0.0),
		"tint": Color(1.0, 1.0, 1.0),
		"unshaded": true,
	},
	&"ajan_kloss": {
		"tex": "res://ui/art/planets/endor_diffuse.jpg",
		"normal": "res://ui/art/planets/endor_normal.png",
		"tint": Color(0.92, 1.0, 0.95),
	},
	&"jakku": {
		"tex": "res://ui/art/planets/jakku_diffuse.jpg",
		"normal": "res://ui/art/planets/jakku_normal.png",
		"normal_scale": 0.6,
		"roughness": "res://ui/art/planets/jakku_rough.png",
		"tint": Color(1.35, 1.05, 0.72),
	},
	&"takodana": {
		"tex": "res://ui/art/planets/takodana_diffuse.jpg",
		"normal": "res://ui/art/planets/takodana_normal.png",
		"roughness": "res://ui/art/planets/takodana_rough.png",
		"tint": Color(1.1, 1.08, 0.95),
	},
	&"crait": {
		"tex": "res://ui/art/planets/hoth_diffuse.jpg",
		"normal": "res://ui/art/planets/hoth_normal.png",
		"tint": Color(0.88, 0.55, 0.45),
	},
}
const SEQUEL_FLEET_ART := {
	Faction.FIRST_ORDER: {
		"model": "res://3D/resurgent-class-star-destroyer-first-order/Resurgent.obj",
		"fix": Vector3(0.0, 180.0, 0.0),
		"rot": Vector3(16.0, 26.0, 0.0),
	},
	Faction.RESISTANCE: {
		"model": "res://3D/raddus-mc85-star-cruiser-foc-alliance/Raddus.obj",
		"rot": Vector3(16.0, 40.0, 0.0),
	},
}

const FLEET_SHIP_LEN := 0.85
const FLEET_DROP_Y := 0.9
const FLEET_ORBIT_R := 0.28
const FLEET_MOVE_TIME := 1.8
const FLEET_SPAWN_TIME := 0.45

const GEAR_SIZE := 40.0
const BOTTOM_BAR_HEIGHT := 104.0
const TOP_BAR_HEIGHT := 148.0

const CAMERA_HOME_POS := Vector3(0.0, 3.4, 34.0)
const CAMERA_HOME_FOV := 40.0
const BATTLE_CAMERA_DIST := 3.0
const BATTLE_CAMERA_Y_LIFT := 0.03
const BATTLE_CAMERA_FOV := 16.0
const BATTLE_ZOOM_TIME := 1.8
const BATTLE_SWOOP_FRACTION := 0.16
const FLEET_ZOOM_SCALE_MIN := 0.55
const FLEET_ZOOM_SCALE_MAX := 1.55
const BATTLE_INTRO_MS := 2600
const COOP_RESULT_HOLD_MS := 3 * 60 * 1000
const VIEW_ZOOM_STEP := 0.12
const VIEW_ZOOM_SMOOTH_RATE := 8.0
const PAD_ZOOM_RATE := 0.85
const BG_MAX_BLUR_LOD := 3.0
const BG_ZOOM_AMOUNT := 0.14
const GALAXY_LAYER_FADE_EXP: Array[float] = [6.0, 4.0, 2.5, 1.3, 1.0, 0.5]
const GALAXY_LAYER_KEEP_FROM := 6
const GALAXY_LAYER_MIN_OPACITY := 0.5
const GALAXY_LAYER_BLUR_LOD := 6.0
const PLANET_GLOW_ZOOM_FADE := 0.16
const GLOW_FRONT_ZOOM_T := 0.5
const PLANET_SPIN_SPEED := 0.05

const GALAXY_CORE_POS := Vector3(0, 6, 0)
const CORE_STAR_GLOW := 6.2
const CORE_STAR_ENERGY := 1.0
const CORE_STAR_ASPECT := Vector2(1.8, 0.55)

var _music: GalaxyMusic
var _cli_fetching := false
var _cli_status: Label
var _ui_sfx: GcUiSfx
var _battle_active := false
var _seen_battle_id: String = ""
var _battle_intro_end_ms: int = 0
var _window_focused := true
var _low_graphics := false
var _slow_s := 0.0
var _env: Environment
var _core_light: OmniLight3D
var _kyber_running_cache := false
var _kyber_running_checked_ms := -100000

var _controller: ControllerDevice
var _map_cursor := MapCursor.new()
var _campaign_def_cache: Dictionary = {}
var _cross_layout_cache: Dictionary = {}
var _cross_layout_cache_id: StringName = &""
var _cross_planet_art_cache: Dictionary = {}
var _pad_cursor_id: StringName = &""
var _pad_last_region := "map"
var _ui_layers: Array[Dictionary] = []
var _pad_repeat_dir := Vector2.ZERO
var _pad_repeat_wait := 0.0
var _pad_axis_armed := true
var _pad_dpad_held := false
var _controls_modal: Control
var _controls_status_label: Label
var _controls_style_button: Button
var _controls_legend_icons: Array[GlyphIcon] = []
var _pad_auto_focused_battle := ""
var _keyboard_map_nav := false

var _pad_bar: HBoxContainer
var _pad_upgrade_bar: HBoxContainer
var _pad_pill_confirm: PadActionPill
var _pad_pill_cancel: PadActionPill
var _pad_pill_west: PadActionPill
var _pad_pill_north: PadActionPill
var _pad_upgrade_a: PadActionPill
var _pad_upgrade_b: PadActionPill
var _pad_menu := "main"
var _pad_upgrade_index := 0

var _mouse_filters: Dictionary = {}
var _mouse_hover_colors: Dictionary = {}
var _theme_button_normal: StyleBoxFlat
var _theme_button_hover: StyleBoxFlat


func _ready() -> void:
	TurnResolver.stepwise = true
	GcLog.enable_file_logging()
	GcLog.note("gc", "Galactic Conquest %s — %s" % [GC_VERSION, OS.get_name()])
	GcLog.note("gc", "user dir: %s" % OS.get_user_data_dir())
	if DisplayServer.get_name() != "headless":
		if FileAccess.file_exists(DisplaySettings.CONFIG_PATH):
			DisplaySettings.apply(DisplaySettings.load_saved())
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	var boot_campaign := CampaignSettings.load_saved()
	state = ContentLoader.new_campaign(boot_campaign, _saved_faction_for(boot_campaign),
		randi(), DifficultySettings.load_saved(), false)
	if DisplayServer.get_name() != "headless":
		_show_bare_galaxy()
	_init_fonts()
	theme = _build_button_theme()
	_atmosphere_layer = Control.new()
	_atmosphere_layer.name = "AtmosphereGlow"
	_atmosphere_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atmosphere_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_atmosphere_layer)
	_insignia_layer = Control.new()
	_insignia_layer.name = "FactionInsignia"
	_insignia_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_insignia_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_insignia_layer)
	_build_galaxy_3d()
	if DisplayServer.get_name() != "headless":
		var adapter := RenderingServer.get_video_adapter_name()
		GcLog.note("gc", "graphics: %s" % adapter)
		if OS.has_feature("web") or Performance3D.is_weak_adapter(adapter):
			_use_low_graphics("browser" if OS.has_feature("web") else adapter)
	_build_panel()
	_controller = ControllerDevice.new()
	_controller.name = "ControllerDevice"
	add_child(_controller)
	_controller.mode_changed.connect(_on_input_mode_changed)
	_controller.family_changed.connect(_on_controller_family_changed)
	_controller.connection_changed.connect(_on_controller_connection_changed)
	_reset_pad_cursor()
	_apply_cursor_visibility()
	GcPrefs.set_offline_mode(false)
	if not GcPrefs.offline_only():
		_kyber_link = KyberLink.new()
		_kyber_link.connect_to()
		_kyber_log_reader = KyberLogReader.new()
	if DisplayServer.get_name() != "headless":
		_music = GalaxyMusic.new()
		add_child(_music)
		_music.start()
		_update_music()
		_ui_sfx = GcUiSfx.new()
		add_child(_ui_sfx)
	get_viewport().size_changed.connect(_layout_topbar)
	_build_credits_badge()
	_refresh()
	if DisplayServer.get_name() != "headless":
		get_tree().node_added.connect(_on_node_added_caps)
		for existing: Button in find_children("*", "Button", true, false):
			if existing.get_class() == "Button":
				_cap_buttons.append(existing)
		var caps_timer := Timer.new()
		caps_timer.wait_time = 0.3
		caps_timer.timeout.connect(_capitalise_all_buttons)
		add_child(caps_timer)
		caps_timer.start()
		_show_start_screen()
		_show_launch_splash()


func _show_bare_galaxy() -> void:
	state = ContentLoader.new_campaign(&"cross_clone_wars", Faction.REPUBLIC, 1, Difficulty.DEFAULT, false)
	state.fleets.clear()
	for p: Planet in state.planets.values():
		p.owner = Faction.NEUTRAL
		p.capital_faction = &""
	_no_campaign = true


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			_window_focused = false
			_reset_pad_state()
			if _controller != null:
				_controller.set_window_focused(false)
			if DisplayServer.get_name() != "headless":
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_update_music()
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN:
			_window_focused = true
			_reset_pad_state()
			if _controller != null:
				_controller.set_window_focused(true)
			_release_input_after_match()
			_apply_cursor_visibility()
			_update_music()
			if _battle_active:
				_exit_battle_view()


func _update_music() -> void:
	if _music != null:
		_music.set_playing(_window_focused and not _battle_active and not GcPrefs.music_muted())


func _sfx_confirm() -> void:
	if _ui_sfx != null:
		_ui_sfx.confirm()
	_rumble(0.40, 0.25, 0.08)

func _sfx_cancel() -> void:
	if _ui_sfx != null:
		_ui_sfx.cancel()

func _sfx_move() -> void:
	if _ui_sfx != null:
		_ui_sfx.move()


func _rumble(weak: float, strong: float, seconds: float) -> void:
	if _controller != null and GcPrefs.vibration():
		_controller.rumble(weak, strong, seconds)


func _music_toggle_label() -> String:
	return "Music: Off" if GcPrefs.music_muted() else "Music: On"


func _on_toggle_music_pressed() -> void:
	GcPrefs.set_music_muted(not GcPrefs.music_muted())
	if is_instance_valid(_music_toggle_button):
		_music_toggle_button.text = _music_toggle_label()
	_update_music()


func _layout_topbar() -> void:
	if _topbar == null:
		return
	var vp := get_viewport_rect().size
	_topbar.offset_bottom = TOP_BAR_HEIGHT
	if _turn_box != null:
		_turn_box.position = Vector2(Tokens.SPACE_4,
			(TOP_BAR_HEIGHT - _turn_box.get_combined_minimum_size().y) * 0.5)
	if _bottombar != null:
		_bottombar.offset_top = -BOTTOM_BAR_HEIGHT
		_bottombar.visible = _bottombar_has_visible_action()
	if _credits_badge != null and is_instance_valid(_bottombar):
		_credits_badge.position = Vector2(Tokens.SPACE_4,
			(BOTTOM_BAR_HEIGHT - _credits_badge.get_combined_minimum_size().y) * 0.5)
	if _gear_button != null:
		_gear_button.size = Vector2(GEAR_SIZE, GEAR_SIZE)
		var mirror := Vector2(Tokens.SPACE_4 + GEAR_SIZE * 0.5, Tokens.SPACE_5)
		if _turn_box != null and _turn_box.get_child_count() > 0:
			mirror = (_turn_box.get_child(0) as Control).get_global_rect().get_center()
		_gear_button.position = Vector2(vp.x - mirror.x, mirror.y) - _gear_button.size * 0.5
		_gear_button.visible = not is_instance_valid(_start_screen)
	_topbar.visible = not _no_campaign
	if _bottombar != null and _no_campaign:
		_bottombar.visible = false
	if is_instance_valid(_settings_popup) and _settings_popup.visible:
		var pop_w := maxf(_settings_popup.size.x, _settings_popup.get_combined_minimum_size().x)
		_settings_popup.position = Vector2(
			vp.x - pop_w - Tokens.SPACE_3,
			_gear_button.position.y + GEAR_SIZE + Tokens.SPACE_1)
	if is_instance_valid(_more_popup) and _more_popup.visible and is_instance_valid(_more_button):
		var mp_w := maxf(_more_popup.size.x, _more_popup.get_combined_minimum_size().x)
		var mp_h := maxf(_more_popup.size.y, _more_popup.get_combined_minimum_size().y)
		var btn_pos := _more_button.global_position
		var btn_center_x := btn_pos.x + _more_button.size.x * 0.5
		_more_popup.position = Vector2(
			clampf(btn_center_x - mp_w * 0.5, 16.0, vp.x - mp_w - 16.0),
			btn_pos.y - mp_h - Tokens.SPACE_2)


func _bottombar_has_visible_action() -> bool:
	for row: Control in [_row_mouse, _row_battle, _pad_bar, _pad_upgrade_bar]:
		if is_instance_valid(row) and row.visible:
			return true
	return false


func _mouse_row_has_action() -> bool:
	for b in [_move_button, _cancel_button, _reinforce_button, _buy_button,
			_training_button, _end_turn_button]:
		if is_instance_valid(b) and (b as Button).visible:
			return true
	return false


func _pace_frames(delta: float) -> void:
	var minimized := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED
	var cap := Performance3D.frame_cap(minimized)
	if Engine.max_fps != cap:
		Engine.max_fps = cap
		_slow_s = 0.0
	if _low_graphics or minimized or not _window_focused:
		return
	_slow_s = _slow_s + delta if Engine.get_frames_per_second() < Performance3D.SLOW_FPS else 0.0
	if _slow_s >= Performance3D.SLOW_AFTER_S:
		_use_low_graphics("frame rate under %d" % int(Performance3D.SLOW_FPS))


func _use_low_graphics(why: String) -> void:
	_low_graphics = true
	Performance3D.apply_low(get_viewport(), _env, _core_light)
	GcLog.note("gc", "light graphics: " + why)


func _process(delta: float) -> void:
	if DisplayServer.get_name() != "headless":
		_pace_frames(delta)
	_caps_sweep()
	for id in _planet_body_nodes:
		var b: Node3D = _planet_body_nodes[id]
		if is_instance_valid(b):
			b.rotate_y(PLANET_SPIN_SPEED * delta)
	_update_atmosphere_glows()
	_update_insignia_icons()

	_layout_topbar()
	if _controller != null:
		_controller.block_pad = _kyber_match_live and _kyber_staged.is_empty()
	_pad_process(delta)
	_poll_relay()
	_ai_pace_process(delta)

	if selected_fleet != null:
		queue_redraw()

	if is_instance_valid(_galaxy_model_disk):
		_galaxy_model_disk.rotate_object_local(Vector3(0, 0, 1), deg_to_rad(GALAXY_MODEL_SPIN_DEG_S) * delta)

	if _battle_intro_end_ms > 0 and Time.get_ticks_msec() >= _battle_intro_end_ms:
		_battle_intro_end_ms = 0
		_notice = ""
		_refresh()

	if _coop_result_unlock_ms > 0 and Time.get_ticks_msec() >= _coop_result_unlock_ms:
		_coop_result_unlock_ms = 0
		if _notice.begins_with("KYBER can't read co-op results — the result buttons unlock"):
			_notice = "KYBER can't read co-op match results — log the match result below."
		_refresh()

	var tween_active := _zoom_tween != null and _zoom_tween.is_valid()
	var pos_settled := _zoom_target_pos.is_equal_approx(_zoom_target_pos_raw)
	var t_settled := is_equal_approx(_zoom_t, _view_zoom_target)
	if _zoom_planet_id == &"" and not tween_active and not (pos_settled and t_settled):
		var rate := 1.0 - exp(-VIEW_ZOOM_SMOOTH_RATE * delta)
		_zoom_target_pos = _zoom_target_pos.lerp(_zoom_target_pos_raw, rate)
		_apply_zoom(lerpf(_zoom_t, _view_zoom_target, rate))

	_update_zoom_starfield(delta)

	if _gc_net != null:
		_gc_net.poll()
	if _gc_net_udp_fallback != null:
		_gc_net_udp_fallback.poll()
	if _gc_net_relay != null:
		_gc_net_relay.poll()
	_invite_tick(delta)
	_join_tick(delta)

	if _kyber_link == null or (_is_offline() and not _link_wanted):
		return
	_kyber_link.poll()
	if _kyber_link.status != _last_link_status:
		_last_link_status = _kyber_link.status
		_refresh()
	for line in _kyber_log_reader.poll():
		GcLog.note("kyber-log", line)
		var log_winner := _kyber_watch.feed(line)
		if log_winner != 0:
			_stage_log_winner(log_winner)
		var boarded := _kyber_watch.take_capital_ship_boarded()
		if boarded != &"":
			GcLog.note("battle", "capital-ship phase: the %s ship is being boarded" % Faction.display_name(boarded))
		if _kyber_watch.take_core_stage():
			GcLog.note("battle", "capital-ship core stage reached (the game's own log)")
			_kyber_link.send_line("corestage")
		var held := _kyber_watch.take_boarding_failed()
		if held != &"":
			var won := 1 if Faction.opponent(held) == _pending_team_one() else 2
			_kyber_link.send_line("shipfailed")
			_stage_ship_failure(won)
		if _kyber_watch.take_load_confirmed() and state.has_pending_battle() and not _battle_active:
			var live_map := String(_kyber_awaiting.get("level", "the battle map"))
			_kyber_battle_is_live(live_map if live_map != "" else "the battle map")
	var ship_failed := _kyber_link.take_ship_failed()
	if ship_failed != 0:
		if not bool(_kyber_staged.get("loser_retreats", false)):
			_stage_ship_failure(ship_failed)
		_say_later(_ship_chat)
		_ship_chat = ""
	var result := _kyber_link.take_result()
	if not result.is_empty():
		if KyberMatchWatch.should_hold_for_declaration(result, _kyber_watch.declares_winners()) \
				and _kyber_staged.is_empty():
			_hold_for_declaration(result)
		else:
			_stage_kyber_result(result)
	_poll_kyber_await()
	if is_instance_valid(_log_modal) and _log_text != null:
		_sync_log_text()


func _build_galaxy_3d() -> void:
	var root := Node3D.new()
	root.name = "Galaxy3D"
	add_child(root)
	_galaxy_root = root

	var env := Environment.new()
	_env = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.34, 0.5)
	env.ambient_light_energy = 0.10
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.tonemap_white = 3.5
	env.glow_enabled = true
	env.glow_intensity = 1.15
	env.glow_strength = 1.2
	env.glow_bloom = 0.45
	env.glow_hdr_threshold = 0.7
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.16
	env.adjustment_saturation = 1.24
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)

	var cam := Camera3D.new()
	cam.fov = CAMERA_HOME_FOV
	cam.current = true
	cam.position = CAMERA_HOME_POS
	root.add_child(cam)
	_camera = cam

	var core_light := OmniLight3D.new()
	_core_light = core_light
	core_light.position = GALAXY_CORE_POS
	core_light.light_energy = 30.0
	core_light.light_color = Color(1.0, 0.88, 0.6)
	core_light.omni_range = 40.0
	core_light.omni_attenuation = 1.0
	core_light.shadow_enabled = true
	core_light.light_cull_mask = 1
	root.add_child(core_light)
	var fleet_light := OmniLight3D.new()
	fleet_light.position = GALAXY_CORE_POS
	fleet_light.light_energy = 19.0
	fleet_light.light_color = FLEET_LIGHT_COLOR
	fleet_light.omni_range = 40.0
	fleet_light.omni_attenuation = 1.0
	fleet_light.shadow_enabled = false
	fleet_light.light_cull_mask = FLEET_LIGHT_LAYER
	root.add_child(fleet_light)
	_build_core_star()

	_build_background_quad()
	_sky_layers.clear()
	for i in range(GALAXY_LAYER_COUNT, 0, -1):
		var mat := _add_sky_quad("%s%d.png" % [GALAXY_DIR, i], GALAXY_QUAD, -4.0,
			-30 + (GALAXY_LAYER_COUNT - i), GALAXY_UV_CROP, Color(0.78, 0.79, 0.88))
		_sky_layers.append(mat)
	_sky_layers.reverse()

	_build_galaxy_model()
	_build_decoration_stars()
	_build_zoom_starfield()

	_fleets_root = Node3D.new()
	_fleets_root.name = "Fleets3D"
	root.add_child(_fleets_root)

	_build_map_3d()


func _build_background_quad() -> void:
	var tex: Texture2D = load(BACKGROUND_TEX)
	var shader: Shader = load("res://ui/background_blur.gdshader")
	if tex == null or shader == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = -40
	mat.set_shader_parameter("tex", tex)
	mat.set_shader_parameter("max_blur_lod", BG_MAX_BLUR_LOD)
	mat.set_shader_parameter("zoom_amount", BG_ZOOM_AMOUNT)
	var q := QuadMesh.new()
	q.size = Vector2(86.0, 48.0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	mi.position = Vector3(0.0, 0.0, -6.0)
	_galaxy_root.add_child(mi)
	_bg_shader_mat = mat
	_bg_node = mi
	_bg_dist_k = (CAMERA_HOME_POS.z - mi.position.z) * tan(deg_to_rad(CAMERA_HOME_FOV * 0.5))


func _add_sky_quad(tex_path: String, size: Vector2, z: float, priority: int,
		crop: float, tint: Color) -> ShaderMaterial:
	var tex: Texture2D = load(tex_path)
	var shader: Shader = load("res://ui/galaxy_layer.gdshader")
	if tex == null or shader == null:
		return null
	var m := ShaderMaterial.new()
	m.shader = shader
	m.render_priority = priority
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("uv_offset", Vector2(0.0, crop))
	m.set_shader_parameter("uv_scale", Vector2(1.0, 1.0 - crop))
	var q := QuadMesh.new()
	q.size = Vector2(size.x, size.y * (1.0 - crop))
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.position = Vector3(0.0, size.y * crop * 0.5, z)
	_galaxy_root.add_child(mi)
	return m


func _build_galaxy_model() -> void:
	if not ResourceLoader.exists(GALAXY_MODEL):
		return
	var packed: PackedScene = load(GALAXY_MODEL)
	var shader: Shader = load("res://ui/galaxy_model.gdshader")
	var tex: Texture2D = load(GALAXY_MODEL_TEX)
	if packed == null or shader == null or tex == null:
		return
	var src := packed.instantiate()
	var disk := src.find_child(GALAXY_MODEL_MESH_NAME, true, false)
	var sphere := src.find_child(GALAXY_SPHERE_MESH_NAME, true, false)
	var disk_mesh: Mesh = (disk as MeshInstance3D).mesh if disk is MeshInstance3D else null
	var sphere_mesh: Mesh = (sphere as MeshInstance3D).mesh if sphere is MeshInstance3D else null
	src.free()

	var sky_shader: Shader = load("res://ui/galaxy_sky.gdshader")
	var sky_tex: Texture2D = load(GALAXY_SPHERE_TEX)
	if sphere_mesh != null and sky_shader != null and sky_tex != null:
		var sky_mat := ShaderMaterial.new()
		sky_mat.shader = sky_shader
		sky_mat.render_priority = -38
		sky_mat.set_shader_parameter("tex", sky_tex)
		sky_mat.set_shader_parameter("opacity", GALAXY_SPHERE_OPACITY)
		var sky := MeshInstance3D.new()
		sky.name = "GalaxyStarSphere"
		sky.mesh = sphere_mesh
		sky.material_override = sky_mat
		sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ss := (GALAXY_SPHERE_RADIUS * 2.0) / GALAXY_SPHERE_NATIVE_DIAM
		sky.scale = Vector3(ss, ss, ss)
		sky.position = Vector3(0.0, CAMERA_HOME_POS.y, 0.0)
		_galaxy_root.add_child(sky)

	if disk_mesh == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = -24
	mat.set_shader_parameter("tex", tex)
	mat.set_shader_parameter("tint", GALAXY_MODEL_TINT)
	mat.set_shader_parameter("opacity", GALAXY_MODEL_OPACITY)
	mat.set_shader_parameter("edge_start", GALAXY_MODEL_EDGE_START)
	mat.set_shader_parameter("fade", 1.0)

	var holder := Node3D.new()
	holder.name = "GalaxyModel"
	holder.rotation_degrees = GALAXY_MODEL_TILT_DEG
	holder.position = GALAXY_MODEL_POS
	_galaxy_root.add_child(holder)

	var mi := MeshInstance3D.new()
	mi.name = "GalaxyModelDisk"
	mi.mesh = disk_mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := GALAXY_MODEL_DIAMETER / GALAXY_MODEL_NATIVE_WIDTH
	mi.scale = Vector3(-s if GALAXY_MODEL_MIRROR else s, s, s)
	holder.add_child(mi)

	_galaxy_model_mat = mat
	_galaxy_model_disk = mi


func _build_decoration_stars() -> void:
	if _galaxy_root == null:
		return
	var root := Node3D.new()
	root.name = "DecorationStars"
	_galaxy_root.add_child(root)
	_decoration_stars = root
	_decor_star_nodes.clear()
	var tex := _decor_star_texture_cached()
	var rng := RandomNumberGenerator.new()
	rng.seed = DECOR_STAR_SEED
	for i in DECOR_STAR_COUNT:
		var layer_roll := rng.randf()
		var z: float
		var depth_size: float
		var no_depth := false
		if layer_roll < 0.42:
			z = rng.randf_range(1.2, 15.0)
			depth_size = rng.randf_range(0.045, 0.11)
			no_depth = true
		elif layer_roll < 0.78:
			z = rng.randf_range(-9.5, 0.15)
			depth_size = rng.randf_range(0.07, 0.17)
		else:
			z = rng.randf_range(-27.0, -10.0)
			depth_size = rng.randf_range(0.14, 0.34)
		var depth := maxf(CAMERA_HOME_POS.z - z, 1.0)
		var half_h := depth * tan(deg_to_rad(CAMERA_HOME_FOV * 0.5)) * 1.12
		var half_w := half_h * 1.78 * 1.08
		var star := Sprite3D.new()
		star.texture = tex
		star.shaded = false
		star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		star.no_depth_test = no_depth
		star.pixel_size = depth_size / 64.0
		star.position = Vector3(rng.randf_range(-half_w, half_w), rng.randf_range(-half_h, half_h), z)
		var warm := rng.randf()
		var tint := Color(0.80, 0.90, 1.0).lerp(Color(1.0, 0.93, 0.80), warm * 0.45)
		var alpha := rng.randf_range(0.45, 1.0)
		star.modulate = Color(tint, alpha)
		star.set_meta("base_alpha", alpha)
		star.render_priority = 12 if no_depth else 0
		root.add_child(star)
		_decor_star_nodes.append(star)


func _decor_star_texture_cached() -> Texture2D:
	if _decor_star_texture != null:
		return _decor_star_texture
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	grad.add_point(0.10, Color(1.0, 1.0, 1.0, 0.95))
	grad.add_point(0.28, Color(1.0, 1.0, 1.0, 0.55))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	_decor_star_texture = tex
	return tex


func _build_zoom_starfield() -> void:
	if _galaxy_root == null:
		return
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = DEEP_STARS_SHADER
	mat.set_shader_parameter("star_texture", _decor_star_texture_cached())
	mat.set_shader_parameter("fade", 0.0)
	mat.render_priority = -18

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = DEEP_STAR_COUNT
	var rng := RandomNumberGenerator.new()
	rng.seed = DEEP_STAR_SEED
	for i in DEEP_STAR_COUNT:
		var pos := Vector3(
			rng.randf_range(-DEEP_STAR_HALF_X, DEEP_STAR_HALF_X),
			rng.randf_range(-DEEP_STAR_HALF_Y, DEEP_STAR_HALF_Y),
			rng.randf_range(DEEP_STAR_Z_MIN, DEEP_STAR_Z_MAX))
		var size := rng.randf_range(0.06, 0.14)
		mm.set_instance_transform(i, Transform3D(
			Basis.IDENTITY.scaled(Vector3.ONE * size), pos))
		var warm := rng.randf()
		var tint := Color(0.78, 0.88, 1.0).lerp(Color(1.0, 0.92, 0.78), warm * 0.4)
		var brightness := rng.randf_range(0.35, 1.0)
		mm.set_instance_color(i, Color(tint.r * brightness, tint.g * brightness,
			tint.b * brightness, 1.0))

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "DeepZoomStars"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visible = false
	_galaxy_root.add_child(mmi)
	_zoom_starfield = mmi
	_zoom_starfield_mat = mat


func _build_map_3d() -> void:
	if state == null or _galaxy_root == null:
		return
	_planets_root = Node3D.new()
	_planets_root.name = "Map3D"
	_galaxy_root.add_child(_planets_root)

	for p: Planet in state.planets.values():
		var node: Node3D
		if p.capturable:
			node = _planet_body(p)
			if node.get_child_count() > 0:
				_planet_body_nodes[p.id] = node.get_child(0)
			node.scale = Vector3.ONE * _planet_depth_scale(p)
		else:
			node = _star_sprite()
		node.position = _planet_world_pos(p)
		_planets_root.add_child(node)
		_planet_nodes[p.id] = node
		if node is Sprite3D:
			_planet_glow_base_modulate[p.id] = (node as Sprite3D).modulate
		if _atmosphere_tint.has(p.id):
			_atmosphere_glow_nodes[p.id] = _make_atmosphere_glow_node(_atmosphere_tint[p.id])
		if p.capital_faction != &"" and FACTION_INSIGNIA.has(p.capital_faction):
			var nodes := _make_insignia_nodes(p.capital_faction)
			_insignia_glow_nodes[p.id] = nodes["glow"]
			_insignia_icon_nodes[p.id] = nodes["icon"]
	_sync_planet_glow_colors()


func _make_atmosphere_glow_node(tint: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color.WHITE
	var mat := ShaderMaterial.new()
	mat.shader = EDGE_GLOW_SHADER
	mat.set_shader_parameter("glow_color", tint)
	rect.material = mat
	rect.visible = false
	_atmosphere_layer.add_child(rect)
	return rect


func _screen_body_radius(planet: Planet) -> float:
	if _camera == null or not _planet_nodes.has(planet.id):
		return 12.0
	var node: Node3D = _planet_nodes[planet.id]
	var span := PLANET_MESH_R * node.scale.x
	var edge := node.global_position + _camera.global_transform.basis.x * span
	return _screen_position(planet).distance_to(_camera.unproject_position(edge))


func _update_atmosphere_glows() -> void:
	if _camera == null or state == null:
		return
	var core_screen := _camera.unproject_position(GALAXY_CORE_POS)
	var capsules := _fleet_screen_capsules()
	for id in _atmosphere_glow_nodes:
		var rect: ColorRect = _atmosphere_glow_nodes[id]
		var planet := state.get_planet(id)
		if planet == null:
			rect.visible = false
			continue
		var r := _screen_body_radius(planet)
		if r < EDGE_GLOW_MIN_SCREEN_R:
			rect.visible = false
			continue
		var center := _screen_position(planet)
		rect.position = center - Vector2(r, r)
		rect.size = Vector2(r, r) * 2.0
		rect.visible = true
		var dir := (core_screen - center)
		var mat: ShaderMaterial = rect.material
		mat.set_shader_parameter("light_dir", dir.normalized() if dir.length() > 0.001 else Vector2.UP)
		_set_glow_occluders(mat, center, r, capsules)


func _fleet_screen_capsules() -> Array:
	var out: Array = []
	if _camera == null:
		return out
	for id in _fleet_nodes:
		var n: Node3D = _fleet_nodes[id]
		if not is_instance_valid(n):
			continue
		var body: Node3D = n.get_meta("body", n) as Node3D
		if not is_instance_valid(body) or body.scale.x < 0.05:
			continue
		if not body.has_meta("occ"):
			var box := _aggregate_aabb(body, Transform3D.IDENTITY)
			var sz := box.size
			var axis := Vector3.RIGHT
			var len_h := sz.x * 0.5
			var wid := maxf(sz.y, sz.z) * 0.5
			if sz.y >= sz.x and sz.y >= sz.z:
				axis = Vector3.UP; len_h = sz.y * 0.5; wid = maxf(sz.x, sz.z) * 0.5
			elif sz.z >= sz.x and sz.z >= sz.y:
				axis = Vector3.BACK; len_h = sz.z * 0.5; wid = maxf(sz.x, sz.y) * 0.5
			var c := box.get_center()
			var half := maxf(len_h - wid * 0.6, 0.0)
			body.set_meta("occ", [c - axis * half, c + axis * half, wid * 0.55])
		var occ: Array = body.get_meta("occ")
		var a_w: Vector3 = body.global_transform * (occ[0] as Vector3)
		var b_w: Vector3 = body.global_transform * (occ[1] as Vector3)
		var a_s := _camera.unproject_position(a_w)
		var b_s := _camera.unproject_position(b_w)
		var rad_world: float = float(occ[2]) * body.global_transform.basis.get_scale().x
		var edge := _camera.unproject_position(a_w + _camera.global_transform.basis.x * rad_world)
		out.append([a_s, b_s, a_s.distance_to(edge)])
	return out


func _set_glow_occluders(mat: ShaderMaterial, centre: Vector2, r: float, capsules: Array) -> void:
	var a := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	var b := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	var rr := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var count := 0
	for cap in capsules:
		if count >= 4:
			break
		var pa: Vector2 = (cap[0] - centre) / r
		var pb: Vector2 = (cap[1] - centre) / r
		var rad: float = float(cap[2]) / r
		var ba := pb - pa
		var h := clampf(-pa.dot(ba) / maxf(ba.dot(ba), 0.000001), 0.0, 1.0)
		if (pa + ba * h).length() - rad > 1.1:
			continue
		a[count] = pa
		b[count] = pb
		rr[count] = rad
		count += 1
	mat.set_shader_parameter("occluder_count", count)
	mat.set_shader_parameter("occ_a", a)
	mat.set_shader_parameter("occ_b", b)
	mat.set_shader_parameter("occ_r", rr)


func _make_insignia_nodes(faction: StringName) -> Dictionary:
	var glow := TextureRect.new()
	glow.texture = _insignia_glow_tex()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.visible = false
	_insignia_layer.add_child(glow)

	var icon := TextureRect.new()
	icon.texture = FACTION_INSIGNIA[faction]
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var mat := ShaderMaterial.new()
	mat.shader = INSIGNIA_RECOLOR_SHADER
	mat.set_shader_parameter("use_luminance_mask", true)
	icon.material = mat
	icon.visible = false
	_insignia_layer.add_child(icon)

	return {"glow": glow, "icon": icon}


func _insignia_glow_tex() -> GradientTexture2D:
	if _insignia_glow_texture == null:
		var tex := GradientTexture2D.new()
		tex.width = 64
		tex.height = 64
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		grad.colors = PackedColorArray(
			[Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.0)])
		tex.gradient = grad
		_insignia_glow_texture = tex
	return _insignia_glow_texture


func _update_insignia_icons() -> void:
	if _camera == null or state == null:
		return
	var fade := _overlay_fade()
	for id in _insignia_icon_nodes:
		var icon: TextureRect = _insignia_icon_nodes[id]
		var glow: TextureRect = _insignia_glow_nodes[id]
		var planet := state.get_planet(id)
		if planet == null:
			icon.visible = false
			glow.visible = false
			continue
		var r := _screen_radius(planet)
		if r < EDGE_GLOW_MIN_SCREEN_R:
			icon.visible = false
			glow.visible = false
			continue

		var icon_d := r * INSIGNIA_SCALE
		var center := _screen_position(planet) - Vector2(0.0, r + INSIGNIA_NORTH_GAP + icon_d * 0.5)
		var col := _faded(_owner_color(planet.owner), fade)

		icon.size = Vector2.ONE * icon_d
		icon.position = center - icon.size * 0.5
		icon.visible = true
		var mat: ShaderMaterial = icon.material
		mat.set_shader_parameter("tint", col)
		mat.set_shader_parameter("opacity", INSIGNIA_OPACITY)

		var glow_d := icon_d * INSIGNIA_GLOW_SCALE
		glow.size = Vector2.ONE * glow_d
		glow.position = center - glow.size * 0.5
		glow.modulate = col
		glow.visible = true


func _planet_depth_scale(p: Planet) -> float:
	var y: float = _campaign_layout().get(p.id, Vector2.ZERO).y
	return lerpf(1.0, PLANET_NORTH_SCALE_MIN, clampf(y, 0.0, 1.0))


func _sync_planet_glow_colors() -> void:
	if state == null:
		return
	var glow_factor := lerpf(1.0, PLANET_GLOW_ZOOM_FADE, _zoom_t)
	for p: Planet in state.planets.values():
		if not p.capturable:
			continue
		var node: Node3D = _planet_nodes.get(p.id)
		if node == null or not (node is Sprite3D):
			continue
		var c := _campaign_glow(p.owner)
		var base := Color(c.r * PLANET_GLOW_ENERGY, c.g * PLANET_GLOW_ENERGY, c.b * PLANET_GLOW_ENERGY)
		_planet_glow_base_modulate[p.id] = base
		(node as Sprite3D).modulate = base * glow_factor


func _glow_sprite(span: float, tint: Color, energy: float, stops: Array) -> Sprite3D:
	var tex := GradientTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var grad := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for st in stops:
		offs.append(st[0])
		cols.append(st[1])
	grad.offsets = offs
	grad.colors = cols
	tex.gradient = grad
	var s := Sprite3D.new()
	s.texture = tex
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.no_depth_test = true
	s.pixel_size = span / 128.0
	s.modulate = Color(tint.r * energy, tint.g * energy, tint.b * energy)
	return s


func _star_sprite(span: float = STAR_GLOW, energy: float = 2.2) -> Sprite3D:
	return _glow_sprite(span, Color.WHITE, energy, [
		[0.0, Color(1, 1, 1, 1.0)], [0.28, Color(1, 1, 1, 0.7)],
		[0.6, Color(0.8, 0.9, 1.0, 0.18)], [1.0, Color(0.7, 0.85, 1.0, 0.0)]])


func _build_core_star() -> void:
	var star := _star_sprite(CORE_STAR_GLOW, CORE_STAR_ENERGY)
	star.position = GALAXY_CORE_POS
	star.scale = Vector3(CORE_STAR_ASPECT.x, CORE_STAR_ASPECT.y, 1.0)
	_galaxy_root.add_child(star)


func _planet_body(p: Planet) -> Node3D:
	var holder := _glow_sprite(PLANET_GLOW, GLOW_NEUTRAL, PLANET_GLOW_ENERGY, [
		[0.0, Color(1, 1, 1, 0.95)],
		[0.20, Color(1, 1, 1, 0.6)],
		[0.46, Color(1, 1, 1, 0.16)],
		[1.0, Color(1, 1, 1, 0.0)]])
	var art: Dictionary = _campaign_planet_art().get(p.id, {})

	var body: Node3D = null
	if art.has("model"):
		body = _load_scaled_model(String(art["model"]), PLANET_MESH_R * 2.0)
		if body != null:
			if bool(art.get("dedupe_meshes", false)):
				_dedupe_coincident_meshes(body)
			if art.has("rot"):
				body.rotation_degrees = art["rot"]
			else:
				body.rotate_y(randf() * TAU)
			_apply_model_textures(body, art)
			if art.has("tint"):
				_tint_planet_model(body, art["tint"])
	if body == null:
		var mesh := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = PLANET_MESH_R
		sm.height = PLANET_MESH_R * 2.0
		sm.radial_segments = 32
		sm.rings = 16
		mesh.mesh = sm
		mesh.rotation_degrees = Vector3(0.0, randf() * 360.0, 12.0)
		var mat := StandardMaterial3D.new()
		if art.has("tex") or art.has("roughness") or art.has("bump") or art.has("normal"):
			mat.roughness = float(art.get("roughness_value", 0.75))
			if art.has("tex"):
				mat.albedo_texture = load(String(art["tex"]))
			if art.has("tint"):
				mat.albedo_color = art["tint"]
			if art.has("roughness"):
				mat.roughness = 1.0
				mat.roughness_texture = load(String(art["roughness"]))
			if art.has("normal"):
				mat.normal_enabled = true
				mat.normal_scale = float(art.get("normal_scale", 1.0))
				mat.normal_texture = load(String(art["normal"]))
			elif art.has("bump"):
				mat.heightmap_enabled = true
				mat.heightmap_texture = load(String(art["bump"]))
				mat.heightmap_scale = 6.0
		else:
			mat.roughness = 0.75
			var tint: Color = art.get("tint", PLANET_FALLBACK_TINT)
			mat.albedo_color = tint
			mat.emission_enabled = true
			mat.emission = tint
			mat.emission_energy_multiplier = 0.4
		mesh.material_override = mat
		body = mesh
	body.position = Vector3(0.0, 0.0, 0.04)
	holder.add_child(body)
	if not bool(art.get("no_atmosphere", false)):
		_atmosphere_tint[p.id] = art.get("atmosphere_tint", ATMOSPHERE_TINT_DEFAULT)
	return holder


func _load_scaled_model(path: String, diameter: float) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var loaded: Resource = load(path)
	var inst: Node = null
	if loaded is PackedScene:
		inst = (loaded as PackedScene).instantiate()
	elif loaded is Mesh:
		var mi := MeshInstance3D.new()
		mi.mesh = loaded as Mesh
		inst = mi
	if inst == null:
		return null
	var holder := Node3D.new()
	holder.add_child(inst)
	var box := _aggregate_aabb(inst, inst.transform)
	var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
	if longest > 0.0:
		var s := diameter / longest
		inst.scale = Vector3(s, s, s)
		inst.position = -box.get_center() * s
	_prep_model_surfaces(inst)
	return holder


func _dedupe_coincident_meshes(node: Node) -> void:
	var meshes: Array[MeshInstance3D] = []
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			meshes.append(n)
		for c in n.get_children():
			stack.append(c)

	var shells: Array[MeshInstance3D] = []
	for mi in meshes:
		var ab := mi.mesh.get_aabb()
		var longest := maxf(ab.size.x, maxf(ab.size.y, ab.size.z))
		var shortest := minf(ab.size.x, minf(ab.size.y, ab.size.z))
		if longest <= 0.0 or shortest / longest < 0.02:
			mi.get_parent().remove_child(mi)
			mi.queue_free()
			continue
		var centred := ab.get_center().length() < longest * 0.15
		var spherical := shortest / longest > 0.8
		if centred and spherical:
			shells.append(mi)

	shells.sort_custom(func(a, b):
		return a.mesh.get_aabb().size.length() > b.mesh.get_aabb().size.length())
	for i in shells.size():
		if i == 0:
			continue
		var mi := shells[i]
		var f := 1.0 - i * 0.03
		var off := mi.transform.basis * mi.mesh.get_aabb().get_center()
		mi.scale *= f
		mi.position += (1.0 - f) * off


func _prep_model_surfaces(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(i)
				if mat is BaseMaterial3D:
					var m: BaseMaterial3D = (mat as BaseMaterial3D).duplicate()
					m.cull_mode = BaseMaterial3D.CULL_BACK
					m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
					m.emission_enabled = false
					m.vertex_color_use_as_albedo = false
					m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					mi.set_surface_override_material(i, m)
	for child in node.get_children():
		_prep_model_surfaces(child)


func _tint_planet_model(node: Node, tint: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(i)
				if mat is BaseMaterial3D:
					var bm := mat as BaseMaterial3D
					bm.albedo_color = bm.albedo_color * tint
	for child in node.get_children():
		_tint_planet_model(child, tint)


func _apply_model_textures(node: Node, art: Dictionary) -> void:
	if not (art.has("tex") or art.has("normal") or art.has("roughness") or art.has("metallic") or art.has("ao") or art.has("unshaded")):
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				if bool(art.get("unshaded", false)):
					var albedo_tex: Texture2D = null
					if art.has("tex"):
						albedo_tex = load(String(art["tex"]))
					else:
						var current := mi.get_active_material(i)
						if current is BaseMaterial3D:
							albedo_tex = (current as BaseMaterial3D).albedo_texture
					var sm := ShaderMaterial.new()
					sm.shader = MODEL_FAKE_LIT_SHADER
					if albedo_tex != null:
						sm.set_shader_parameter("albedo_tex", albedo_tex)
					sm.set_shader_parameter("tint", Color(art.get("tint", Color.WHITE)))
					sm.set_shader_parameter("light_world_pos", GALAXY_CORE_POS)
					mi.set_surface_override_material(i, sm)
					continue
				var mat := mi.get_active_material(i)
				if mat is BaseMaterial3D:
					var m := mat as BaseMaterial3D
					if art.has("tex"):
						m.albedo_texture = load(String(art["tex"]))
						m.albedo_color = Color.WHITE
					if art.has("normal"):
						m.normal_enabled = true
						m.normal_texture = load(String(art["normal"]))
					if art.has("roughness"):
						m.roughness_texture = load(String(art["roughness"]))
					if art.has("metallic"):
						m.metallic = 1.0
						m.metallic_texture = load(String(art["metallic"]))
					if art.has("ao"):
						m.ao_enabled = true
						m.ao_texture = load(String(art["ao"]))
	for child in node.get_children():
		_apply_model_textures(child, art)


func _aggregate_aabb(node: Node, xform: Transform3D) -> AABB:
	var out := AABB()
	var seeded := false
	if node is VisualInstance3D:
		var local: AABB = (node as VisualInstance3D).get_aabb()
		out = xform * local
		seeded = true
	for child in node.get_children():
		if child is Node3D:
			var child_box := _aggregate_aabb(child, xform * (child as Node3D).transform)
			if child_box.size != Vector3.ZERO:
				out = out.merge(child_box) if seeded else child_box
				seeded = true
	return out


func _is_gcw() -> bool:
	return state != null and state.campaign_id == &"galactic_civil_war"

func _campaign_def_cached(campaign_id: StringName) -> CampaignDef:
	if not _campaign_def_cache.has(campaign_id):
		_campaign_def_cache[campaign_id] = ContentLoader.campaign_def(campaign_id)
	return _campaign_def_cache[campaign_id]

func _is_cross() -> bool:
	return state != null and _campaign_def_cached(state.campaign_id).cross_era

func _is_offline() -> bool:
	if _gc_net != null:
		return false
	if GcPrefs.offline_mode():
		return true
	return state != null and _campaign_def_cached(state.campaign_id).offline_only

func _is_sequel() -> bool:
	return state != null and state.campaign_id == &"sequel_era"

func _campaign_has_capital_ship_phase() -> bool:
	return state != null and state.campaign_id in [&"clone_wars", &"sequel_era"]


func _current_seat_faction() -> StringName:
	if state == null:
		return Faction.REPUBLIC
	if _gc_net != null:
		return _gc_net.my_faction
	if state.two_player:
		return state.active_faction
	return state.player_faction


func _campaign_layout() -> Dictionary:
	if _is_cross():
		return _cross_layout()
	if _is_gcw():
		return GCW_LAYOUT
	if _is_sequel():
		return SEQUEL_LAYOUT
	return GALAXY_LAYOUT

func _cross_layout() -> Dictionary:
	if _cross_layout_cache_id != state.campaign_id:
		_cross_layout_cache.clear()
		for p: Planet in state.planets.values():
			_cross_layout_cache[p.id] = CampaignDef.layout_from_position(p.position)
		_cross_layout_cache_id = state.campaign_id
	return _cross_layout_cache

func _cross_planet_art() -> Dictionary:
	if _cross_planet_art_cache.is_empty():
		_cross_planet_art_cache.merge(PLANET_ART)
		_cross_planet_art_cache.merge(GCW_PLANET_ART)
		_cross_planet_art_cache.merge(SEQUEL_PLANET_ART)
	return _cross_planet_art_cache

func _campaign_planet_art() -> Dictionary:
	if _is_cross():
		return _cross_planet_art()
	if _is_gcw():
		return GCW_PLANET_ART
	if _is_sequel():
		return SEQUEL_PLANET_ART
	return PLANET_ART

func _campaign_glow(owner: StringName) -> Color:
	if state != null and owner == _current_seat_faction():
		return GLOW_FRIENDLY
	if state != null and owner == Faction.opponent(_current_seat_faction()):
		return GLOW_HOSTILE
	return GLOW_NEUTRAL

func _owner_color(owner: StringName) -> Color:
	if state != null and owner == _current_seat_faction():
		return Tokens.FRIENDLY
	if state != null and owner == Faction.opponent(_current_seat_faction()):
		return Tokens.HOSTILE
	return Tokens.NEUTRAL

func _campaign_fleet_art(owner: StringName) -> Dictionary:
	if _is_cross():
		return FLEET_ART.get(owner, GCW_FLEET_ART.get(owner, SEQUEL_FLEET_ART.get(owner, {})))
	if _is_gcw():
		return GCW_FLEET_ART.get(owner, {})
	if _is_sequel():
		return SEQUEL_FLEET_ART.get(owner, {})
	return FLEET_ART.get(owner, {})

func _campaign_fleet_tint(owner: StringName) -> Color:
	return _owner_color(owner)


func _planet_world_pos(p: Planet) -> Vector3:
	return _layout_world_pos(_campaign_layout().get(p.id, Vector2.ZERO))


func _layout_world_pos(n: Vector2) -> Vector3:
	return Vector3(n.x * MAP_SPREAD.x, n.y * MAP_SPREAD.y + MAP_Y_OFFSET, 0.4)


func _sync_fleet_nodes() -> void:
	if state == null or _fleets_root == null:
		return

	var by_planet: Dictionary = {}
	for f: Fleet in state.fleets.values():
		var loc := _fleet_display_location(f)
		if not by_planet.has(loc):
			by_planet[loc] = []
		(by_planet[loc] as Array).append(f)

	var live_ids: Dictionary = {}
	for planet_id in by_planet:
		var group: Array = by_planet[planet_id]
		group.sort_custom(func(a: Fleet, b: Fleet) -> bool: return String(a.id) < String(b.id))
		for i in group.size():
			var f: Fleet = group[i]
			live_ids[f.id] = true
			var target := _fleet_world_pos(planet_id, i, group.size())
			if not _fleet_nodes.has(f.id):
				_spawn_fleet_node(f, target)
			else:
				var prev_target: Vector3 = _fleet_targets.get(f.id, target)
				if not prev_target.is_equal_approx(target):
					_move_fleet_node(_fleet_nodes[f.id], target)
			_fleet_targets[f.id] = target

	for id in _fleet_nodes.keys().duplicate():
		if not live_ids.has(id):
			_despawn_fleet_node(id)


func _fleet_display_location(f: Fleet) -> StringName:
	if state.has_pending_battle():
		var req := Battle.Request.from_dict(state.pending_battle)
		if f.id == req.attacker_fleet_id:
			return req.planet_id
	elif _watching and not _watch_battle.is_empty():
		if String(f.id) == String(_watch_battle.get("attacker_fleet_id", "")):
			return StringName(_watch_battle.get("planet_id", f.location))
	return f.location


func _fleet_world_pos(planet_id: StringName, index: int, count: int) -> Vector3:
	var planet := state.get_planet(planet_id)
	var centre := _planet_world_pos(planet) if planet != null else Vector3.ZERO
	var angle := (TAU / maxf(float(count), 1.0)) * index
	var offset := Vector3(cos(angle), sin(angle) * 0.4, 0.0) * FLEET_ORBIT_R
	return centre + offset + Vector3(0.0, 0.0, 0.55)


func _spawn_fleet_node(f: Fleet, target: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "Fleet_%s" % f.id
	holder.position = target
	var fleet_scale := _fleet_zoom_scale(_zoom_t)
	holder.scale = Vector3.ONE * fleet_scale
	var body := _build_fleet_model(f.owner)
	body.position = Vector3(0.0, -_fleet_vertical_drop(_zoom_t) / fleet_scale, 0.0)
	body.scale = Vector3.ZERO
	holder.add_child(body)
	holder.set_meta("body", body)
	_fleets_root.add_child(holder)
	_fleet_nodes[f.id] = holder
	var tw := create_tween()
	tw.tween_property(body, "scale", Vector3.ONE, FLEET_SPAWN_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _move_fleet_node(node: Node3D, target: Vector3) -> void:
	var tw := create_tween()
	tw.tween_property(node, "position", target, FLEET_MOVE_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _despawn_fleet_node(id: StringName) -> void:
	var node: Node3D = _fleet_nodes.get(id)
	_fleet_nodes.erase(id)
	_fleet_targets.erase(id)
	if node == null or not is_instance_valid(node):
		return
	var body: Node3D = node.get_meta("body", null) as Node3D
	if body == null or not is_instance_valid(body):
		node.queue_free()
		return
	var tw := create_tween()
	tw.tween_property(body, "scale", Vector3.ZERO, FLEET_SPAWN_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(node.queue_free)


func _build_fleet_model(owner: StringName) -> Node3D:
	var art: Dictionary = _campaign_fleet_art(owner)
	var body: Node3D = null
	if art.has("model"):
		body = _load_scaled_model(String(art["model"]), FLEET_SHIP_LEN)
		if body != null:
			if art.has("fix") and body.get_child_count() > 0:
				var inst := body.get_child(0)
				var pivot := Node3D.new()
				body.remove_child(inst)
				pivot.add_child(inst)
				body.add_child(pivot)
				pivot.rotation_degrees = art["fix"]
			if art.has("rot"):
				body.rotation_degrees = art["rot"]
			_apply_model_textures(body, art)
			if art.has("hull"):
				_apply_hull_finish(body, art["hull"])
			_disable_shadow_casting(body)
	if body == null:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(FLEET_SHIP_LEN, FLEET_SHIP_LEN * 0.22, FLEET_SHIP_LEN * 0.42)
		mesh.mesh = box
		var tint: Color = _campaign_fleet_tint(owner)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.roughness = 0.6
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = 1.4
		mesh.material_override = mat
		body = mesh
	_set_fleet_layer(body)
	return body


const FLEET_LIGHT_LAYER := 2
const FLEET_LIGHT_COLOR := Color(0.94, 0.96, 1.0)


func _set_fleet_layer(node: Node) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = FLEET_LIGHT_LAYER
	for c in node.get_children():
		_set_fleet_layer(c)


func _disable_shadow_casting(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_disable_shadow_casting(c)


func _apply_hull_finish(node: Node, spec: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var mat := mi.get_surface_override_material(i)
				if mat == null:
					mat = mi.get_active_material(i)
				if mat is BaseMaterial3D:
					var m: BaseMaterial3D = (mat as BaseMaterial3D).duplicate()
					m.albedo_color = m.albedo_color * Color(spec.get("albedo", Color.WHITE))
					m.roughness = float(spec.get("roughness", m.roughness))
					m.metallic = float(spec.get("metallic", m.metallic))
					m.metallic_specular = float(spec.get("specular", m.metallic_specular))
					mi.set_surface_override_material(i, m)
	for c in node.get_children():
		_apply_hull_finish(c, spec)


func _check_battle_intro() -> void:
	var battling := state.has_pending_battle()
	var id := String(state.pending_battle.get("id", "")) if battling else ""
	if id == _seen_battle_id:
		return
	_seen_battle_id = id
	_battle_intro_end_ms = 0
	if not battling:
		return
	if StringName(state.pending_battle.get("attacker", &"")) == _current_seat_faction():
		return
	var attacker := StringName(state.pending_battle.get("attacker", &""))
	var planet := state.get_planet(StringName(state.pending_battle.get("planet_id", &"")))
	_battle_intro_end_ms = Time.get_ticks_msec() + BATTLE_INTRO_MS
	_notice = "The %s attacks %s — a fleet has moved in." % [
		Faction.sentence_name(attacker),
		planet.display_name if planet != null else "your world"]


func _battle_intro_playing() -> bool:
	return _battle_intro_end_ms > 0 and Time.get_ticks_msec() < _battle_intro_end_ms


func _update_battle_zoom() -> void:
	if state == null:
		return
	if state.has_pending_battle() and not _battle_intro_playing():
		var planet_id := StringName(state.pending_battle.get("planet_id", &""))
		if planet_id != _zoom_planet_id:
			_zoom_planet_id = planet_id
			var planet := state.get_planet(planet_id)
			if planet != null:
				_zoom_target_pos = _planet_world_pos(planet)
				_zoom_target_pos_raw = _zoom_target_pos
			_start_zoom(1.0)
	elif _zoom_planet_id != &"":
		_zoom_planet_id = &""
		_start_zoom(0.0)


func _start_zoom(target_t: float, duration: float = BATTLE_ZOOM_TIME) -> void:
	_view_zoom_target = target_t
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_zoom_tween = create_tween()
	_zoom_tween.tween_method(_apply_battle_zoom, _zoom_t, target_t, duration) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _handle_scroll_zoom(event: InputEventMouseButton) -> void:
	if state == null or _camera == null or state.has_pending_battle():
		return
	var delta := VIEW_ZOOM_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else -VIEW_ZOOM_STEP
	var new_target := clampf(_view_zoom_target + delta, 0.0, 1.0)
	if is_equal_approx(new_target, _view_zoom_target):
		return
	if new_target > _view_zoom_target:
		var depth := maxf(_camera.position.z - 0.4, 0.1)
		_zoom_target_pos_raw = _camera.project_position(event.position, depth)
	_view_zoom_target = new_target
	_zoom_planet_id = &""
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()


func _apply_zoom(t: float) -> void:
	_zoom_t = t
	if _camera != null:
		var battle_pos := Vector3(
			_zoom_target_pos.x, _zoom_target_pos.y + BATTLE_CAMERA_Y_LIFT,
			_zoom_target_pos.z + BATTLE_CAMERA_DIST)
		_camera.position = CAMERA_HOME_POS.lerp(battle_pos, t)
		_camera.fov = lerpf(CAMERA_HOME_FOV, BATTLE_CAMERA_FOV, t)
		if _bg_node != null:
			var half_fov := deg_to_rad(_camera.fov * 0.5)
			var dist := _bg_dist_k / maxf(tan(half_fov), 0.001)
			_bg_node.position = Vector3(_camera.position.x, _camera.position.y, _camera.position.z - dist)
	if _bg_shader_mat != null:
		_bg_shader_mat.set_shader_parameter("zoom_t", t)
	for i in _sky_layers.size():
		var mat: ShaderMaterial = _sky_layers[i]
		if mat == null:
			continue
		var a: float
		if i >= GALAXY_LAYER_KEEP_FROM:
			a = lerpf(1.0, GALAXY_LAYER_MIN_OPACITY, t)
		else:
			var exponent: float = GALAXY_LAYER_FADE_EXP[i] if i < GALAXY_LAYER_FADE_EXP.size() else 6.0
			a = pow(clampf(1.0 - t, 0.0, 1.0), exponent)
		mat.set_shader_parameter("alpha_mult", a)
		mat.set_shader_parameter("blur_lod", t * GALAXY_LAYER_BLUR_LOD)
	if _galaxy_model_mat != null:
		_galaxy_model_mat.set_shader_parameter("fade", pow(clampf(1.0 - t, 0.0, 1.0), 2.0))
	var glow_factor := lerpf(1.0, PLANET_GLOW_ZOOM_FADE, t)
	var glow_in_front := t < GLOW_FRONT_ZOOM_T
	for id in _planet_nodes:
		var n: Node3D = _planet_nodes[id]
		if not (n is Sprite3D):
			continue
		(n as Sprite3D).no_depth_test = glow_in_front
		if not _planet_glow_base_modulate.has(id):
			continue
		var p := state.get_planet(id) if state != null else null
		if p != null and not p.capturable:
			continue
		(n as Sprite3D).modulate = (_planet_glow_base_modulate[id] as Color) * glow_factor
	var fleet_scale := _fleet_zoom_scale(t)
	var fleet_drop := _fleet_vertical_drop(t)
	for id in _fleet_nodes:
		var fn: Node3D = _fleet_nodes[id]
		if not is_instance_valid(fn):
			continue
		fn.scale = Vector3.ONE * fleet_scale
		var body: Node3D = fn.get_meta("body", null) as Node3D
		if is_instance_valid(body):
			body.position.y = -fleet_drop / maxf(fleet_scale, 0.001)
	_update_decor_star_fade(t)
	queue_redraw()


func _update_decor_star_fade(t: float) -> void:
	var fade := 1.0 - smoothstep(0.55, 0.90, t)
	for star in _decor_star_nodes:
		if not is_instance_valid(star):
			continue
		star.visible = fade > 0.01
		var base: float = float(star.get_meta("base_alpha", 1.0))
		star.modulate.a = base * fade


func _zoom_starfield_target(t: float) -> float:
	if t <= 0.78:
		return 0.0
	if t <= 0.84:
		return lerpf(0.0, 0.25, (t - 0.78) / 0.06)
	if t <= 0.96:
		return lerpf(0.25, 0.50, (t - 0.84) / 0.12)
	return lerpf(0.50, 1.0, (t - 0.96) / 0.04)


func _update_zoom_starfield(delta: float) -> void:
	if _zoom_starfield == null or _zoom_starfield_mat == null:
		return
	var target := _zoom_starfield_target(_zoom_t)
	var rate := 0.50 if target > _zoom_starfield_alpha else 1.25
	_zoom_starfield_alpha = move_toward(_zoom_starfield_alpha, target, rate * delta)
	_zoom_starfield_mat.set_shader_parameter("fade", _zoom_starfield_alpha)
	_zoom_starfield.visible = _zoom_starfield_alpha > 0.002


func _fleet_zoom_scale(t: float) -> float:
	return lerpf(FLEET_ZOOM_SCALE_MIN, FLEET_ZOOM_SCALE_MAX,
		pow(clampf(1.0 - t, 0.0, 1.0), 1.35))


func _fleet_vertical_drop(t: float) -> float:
	return FLEET_DROP_Y * (1.0 - smoothstep(0.15, 0.80, t))


func _apply_battle_zoom(t: float) -> void:
	_apply_zoom(t)
	if _camera == null:
		return
	var home := CAMERA_HOME_POS
	var battle_pos := Vector3(
		_zoom_target_pos.x, _zoom_target_pos.y + BATTLE_CAMERA_Y_LIFT,
		_zoom_target_pos.z + BATTLE_CAMERA_DIST)
	var path := battle_pos - home
	var side := path.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.0001 else Vector3.RIGHT
	var control := (home + battle_pos) * 0.5 + side * (BATTLE_SWOOP_FRACTION * path.length())
	var tt := clampf(t, 0.0, 1.0)
	var u := 1.0 - tt
	_camera.position = home * (u * u) + control * (2.0 * u * tt) + battle_pos * (tt * tt)
	if _bg_node != null:
		var half_fov := deg_to_rad(_camera.fov * 0.5)
		var dist := _bg_dist_k / maxf(tan(half_fov), 0.001)
		_bg_node.position = Vector3(_camera.position.x, _camera.position.y, _camera.position.z - dist)


func _init_fonts() -> void:
	var fb: Array[Font] = [Tokens.FONT_SYMBOLS, ThemeDB.fallback_font]
	for f: FontFile in [Tokens.FONT_HEAVY, Tokens.FONT_BOLD, Tokens.FONT_MEDIUM,
			Tokens.FONT_BOOK, Tokens.FONT_LIGHT]:
		f.fallbacks = fb


func _build_button_theme() -> Theme:
	var theme_res := Theme.new()
	theme_res.set_default_font(Tokens.FONT_BOOK)
	theme_res.set_default_font_size(Tokens.FONT_SIZE_BASE)
	theme_res.set_font("font", "Button", Tokens.FONT_BOLD)
	theme_res.set_font_size("font_size", "Button", Tokens.FONT_SIZE_BASE)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Tokens.SURFACE_EDGE
	normal.set_corner_radius_all(40)
	normal.set_content_margin(SIDE_LEFT, Tokens.SPACE_4)
	normal.set_content_margin(SIDE_RIGHT, Tokens.SPACE_4)
	normal.set_content_margin(SIDE_TOP, Tokens.SPACE_2)
	normal.set_content_margin(SIDE_BOTTOM, Tokens.SPACE_2)
	theme_res.set_stylebox("normal", "Button", normal)
	_theme_button_normal = normal

	var hover := normal.duplicate()
	hover.bg_color = Tokens.SURFACE_EDGE.lightened(0.18)
	theme_res.set_stylebox("hover", "Button", hover)
	_theme_button_hover = hover

	var pressed := normal.duplicate()
	pressed.bg_color = Tokens.SURFACE_EDGE.lightened(0.32)
	theme_res.set_stylebox("pressed", "Button", pressed)

	var disabled := normal.duplicate()
	disabled.bg_color = Tokens.SURFACE
	theme_res.set_stylebox("disabled", "Button", disabled)

	var focus := normal.duplicate()
	focus.bg_color = Tokens.SURFACE_EDGE
	focus.border_color = Tokens.TEXT
	focus.set_border_width_all(2)
	theme_res.set_stylebox("focus", "Button", focus)

	return theme_res


func _bar_glass(bar: Control, edge_at_bottom: bool) -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.color = Color(Tokens.SURFACE, 0.72)
	var shader := load("res://ui/frosted_bar.gdshader")
	if shader != null and not _low_graphics:
		var smat := ShaderMaterial.new()
		smat.shader = shader
		bg.material = smat
		bg.color = Color.WHITE
	bar.add_child(bg)
	if bar == _topbar:
		_topbar_bg = bg
	var edge := ColorRect.new()
	edge.set_anchors_preset(Control.PRESET_BOTTOM_WIDE if edge_at_bottom else Control.PRESET_TOP_WIDE)
	edge.offset_top = -1.0 if edge_at_bottom else 0.0
	edge.offset_bottom = 0.0 if edge_at_bottom else 1.0
	edge.color = Tokens.SURFACE_EDGE
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(edge)


func _make_status_icon(size: float = 18.0) -> TextureRect:
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(size, size)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = INSIGNIA_RECOLOR_SHADER
	mat.set_shader_parameter("use_luminance_mask", true)
	icon.material = mat
	return icon


func _make_status_count(size: int = Tokens.FONT_SIZE_SMALL) -> Label:
	var l := Label.new()
	l.add_theme_color_override("font_color", Tokens.TEXT)
	l.add_theme_font_override("font", Tokens.FONT_HEAVY)
	l.add_theme_font_size_override("font_size", size)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _checkbox_icon(checked: bool) -> ImageTexture:
	var s := 22
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	if not checked:
		img.fill_rect(Rect2i(1, 1, s - 2, s - 2), Color(0.86, 0.87, 0.90))
		img.fill_rect(Rect2i(3, 3, s - 6, s - 6), Color(0, 0, 0, 0))
		return ImageTexture.create_from_image(img)
	img.fill_rect(Rect2i(1, 1, s - 2, s - 2), Tokens.WARNING)
	var ink := Color(0.05, 0.05, 0.06)
	for i in 5:
		img.fill_rect(Rect2i(5 + i, 10 + i, 2, 3), ink)
	for i in 8:
		img.fill_rect(Rect2i(9 + i, 14 - i, 2, 3), ink)
	return ImageTexture.create_from_image(img)


func _highlight_when_checked(cb: CheckBox) -> void:
	for state_name: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		var on := state_name.ends_with("pressed")
		box.bg_color = Color(Tokens.WARNING, 0.12) if on else Color(0, 0, 0, 0)
		box.border_color = Tokens.WARNING if on else Color(0, 0, 0, 0)
		box.set_border_width_all(2)
		box.set_corner_radius_all(6)
		box.set_content_margin_all(8)
		cb.add_theme_stylebox_override(state_name, box)


func _stabilize_checkbox(cb: CheckBox) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		cb.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Tokens.TEXT
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(4)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		focus.set_content_margin(side, 0)
	cb.add_theme_stylebox_override("focus", focus)


func _update_status_row() -> void:
	if _status_row == null or state == null:
		return
	var me := _current_seat_faction()
	var them := Faction.opponent(me)
	_status_me_icon.texture = FACTION_INSIGNIA.get(me, null)
	_status_them_icon.texture = FACTION_INSIGNIA.get(them, null)
	for pair in [[_status_me_icon, me], [_status_them_icon, them]]:
		var icon: TextureRect = pair[0]
		var mat := icon.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("tint", _owner_color(pair[1]))
	_status_me_count.text = str(state.planets_owned_by(me).size())
	_status_them_count.text = str(state.planets_owned_by(them).size())
	_status_row.tooltip_text = "Worlds held — %s %d, %s %d" % [
		Faction.display_name(me), state.planets_owned_by(me).size(),
		Faction.display_name(them), state.planets_owned_by(them).size()]


func _build_panel() -> void:
	_topbar = Control.new()
	_topbar.name = "TopBar"
	_topbar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_topbar.mouse_filter = Control.MOUSE_FILTER_STOP
	_topbar.clip_contents = true
	add_child(_topbar)
	_bar_glass(_topbar, true)

	var top_center := CenterContainer.new()
	top_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_topbar.add_child(top_center)
	var top_v := VBoxContainer.new()
	top_v.alignment = BoxContainer.ALIGNMENT_CENTER
	top_v.add_theme_constant_override("separation", int(Tokens.SPACE_1))
	top_center.add_child(top_v)

	_turn_box = VBoxContainer.new()
	_turn_box.add_theme_constant_override("separation", 2)
	_turn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_topbar.add_child(_turn_box)
	_turn_icon = _make_status_icon(36.0)
	_turn_box.add_child(_turn_icon)
	_turn_label = Label.new()
	_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_turn_label.add_theme_color_override("font_color", Tokens.TEXT_DIM)
	_turn_label.add_theme_font_override("font", Tokens.FONT_LIGHT)
	_turn_label.add_theme_font_size_override("font_size", Tokens.FONT_SIZE_SMALL)
	_turn_box.add_child(_turn_label)

	_panel_title = Label.new()
	_panel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_title.add_theme_color_override("font_color", Tokens.TEXT)
	_panel_title.add_theme_font_override("font", Tokens.FONT_HEAVY)
	_panel_title.add_theme_font_size_override("font_size", Tokens.FONT_SIZE_TITLE)
	top_v.add_child(_panel_title)

	_status_row = HBoxContainer.new()
	_status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_status_row.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	top_v.add_child(_status_row)
	_status_me_icon = _make_status_icon(30.0)
	_status_me_count = _make_status_count(22)
	_status_row.add_child(_status_me_icon)
	_status_row.add_child(_status_me_count)
	var versus := Label.new()
	versus.text = "vs"
	versus.add_theme_font_override("font", Tokens.FONT_LIGHT)
	versus.add_theme_font_size_override("font_size", Tokens.FONT_SIZE_SMALL)
	versus.add_theme_color_override("font_color", Tokens.TEXT_DIM)
	_status_row.add_child(versus)
	_status_them_icon = _make_status_icon(30.0)
	_status_them_count = _make_status_count(22)
	_status_row.add_child(_status_them_icon)
	_status_row.add_child(_status_them_count)

	_panel_body = RichTextLabel.new()
	_panel_body.bbcode_enabled = true
	_panel_body.scroll_active = false
	_panel_body.fit_content = true
	_panel_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_body.custom_minimum_size = Vector2(720.0, 0.0)
	_panel_body.add_theme_color_override("default_color", Tokens.TEXT_DIM)
	_panel_body.add_theme_font_override("normal_font", Tokens.FONT_BOOK)
	_panel_body.add_theme_font_override("bold_font", Tokens.FONT_BOLD)
	_panel_body.add_theme_font_size_override("normal_font_size", Tokens.FONT_SIZE_BASE)
	_panel_body.add_theme_font_size_override("bold_font_size", Tokens.FONT_SIZE_BASE)
	_panel_body.meta_clicked.connect(_on_panel_body_meta_clicked)
	top_v.add_child(_panel_body)

	_build_settings_menu()

	_bottombar = Control.new()
	_bottombar.name = "BottomBar"
	_bottombar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottombar.mouse_filter = Control.MOUSE_FILTER_STOP
	_bottombar.clip_contents = true
	add_child(_bottombar)
	_bar_glass(_bottombar, false)

	var rows := VBoxContainer.new()
	rows.set_anchors_preset(Control.PRESET_FULL_RECT)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override("separation", int(Tokens.SPACE_1))
	_bottombar.add_child(rows)

	_end_turn_button = Button.new()
	_end_turn_button.text = "End turn"
	_end_turn_button.pressed.connect(_on_end_turn_pressed)
	_move_button = Button.new()
	_move_button.text = "Move"
	_move_button.pressed.connect(_on_move_pressed)
	_cancel_button = Button.new()
	_cancel_button.text = "Back"
	_cancel_button.pressed.connect(_on_cancel_pressed)
	_buy_button = CostButton.new()
	_buy_button.text = "Buy fleet"
	_buy_button.pressed.connect(_on_buy_pressed)
	_reinforce_button = CostButton.new()
	_reinforce_button.pressed.connect(_on_reinforce_pressed)
	_training_button = CostButton.new()
	_training_button.pressed.connect(_on_training_pressed)

	_row_mouse = HBoxContainer.new()
	_row_mouse.alignment = BoxContainer.ALIGNMENT_CENTER
	_row_mouse.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	_row_mouse.add_child(_move_button)
	_row_mouse.add_child(_cancel_button)
	_row_mouse.add_child(_reinforce_button)
	_row_mouse.add_child(_buy_button)
	_row_mouse.add_child(_training_button)
	_row_mouse.add_child(_end_turn_button)
	rows.add_child(_row_mouse)

	_battle_box = HBoxContainer.new()
	_battle_box.add_theme_constant_override("separation", int(Tokens.SPACE_1))
	_row_battle = CenterContainer.new()
	_row_battle.add_child(_battle_box)
	rows.add_child(_row_battle)

	_pad_bar = HBoxContainer.new()
	_pad_bar.name = "PadBar"
	_pad_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_pad_bar.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	_pad_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad_bar.visible = false
	rows.add_child(_pad_bar)
	_pad_pill_confirm = PadActionPill.new()
	_pad_bar.add_child(_pad_pill_confirm)
	_pad_pill_cancel = PadActionPill.new()
	_pad_bar.add_child(_pad_pill_cancel)
	_pad_pill_west = PadActionPill.new()
	_pad_bar.add_child(_pad_pill_west)
	_pad_pill_north = PadActionPill.new()
	_pad_bar.add_child(_pad_pill_north)

	_pad_upgrade_bar = HBoxContainer.new()
	_pad_upgrade_bar.name = "PadUpgradeBar"
	_pad_upgrade_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_pad_upgrade_bar.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	_pad_upgrade_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad_upgrade_bar.visible = false
	rows.add_child(_pad_upgrade_bar)
	_pad_upgrade_a = PadActionPill.new()
	_pad_upgrade_bar.add_child(_pad_upgrade_a)
	_pad_upgrade_b = PadActionPill.new()
	_pad_upgrade_bar.add_child(_pad_upgrade_b)

	_kyber_play_button = Button.new()
	_kyber_play_button.text = "Play in KYBER"
	_kyber_play_button.pressed.connect(_on_kyber_play_pressed)
	_battle_box.add_child(_kyber_play_button)

	_kyber_connect_button = Button.new()
	_kyber_connect_button.text = "Start KYBER"
	_kyber_connect_button.pressed.connect(_on_kyber_connect_pressed)
	_battle_box.add_child(_kyber_connect_button)

	_restart_status = Label.new()
	_restart_status.custom_minimum_size.x = 360.0
	_restart_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_restart_status.add_theme_color_override("font_color", Tokens.WARNING)
	_restart_status.visible = false
	_battle_box.add_child(_restart_status)

	_kyber_end_row = HBoxContainer.new()
	_kyber_end_row.add_theme_constant_override("separation", int(Tokens.SPACE_1))
	var end_now := Button.new()
	end_now.text = "End match"
	end_now.tooltip_text = "Tell KYBER to end the round now (the score/kill-based winner still decides it, same as a natural end) — for when the round already finished in SWBF2 but the plugin's confirmation didn't reach GC."
	var end_armed := {"until": 0}
	end_now.pressed.connect(func():
		var now_ms := Time.get_ticks_msec()
		if now_ms <= int(end_armed["until"]):
			end_armed["until"] = 0
			end_now.text = "End match"
			_end_kyber_match(0)
			return
		end_armed["until"] = now_ms + 4000
		end_now.text = "Click again to end"
		get_tree().create_timer(4.2).timeout.connect(func():
			if int(end_armed["until"]) != 0 and Time.get_ticks_msec() > int(end_armed["until"]):
				end_armed["until"] = 0
				end_now.text = "End match"))
	_kyber_end_row.add_child(end_now)
	_battle_box.add_child(_kyber_end_row)

	_kyber_result_label = Label.new()
	_kyber_result_label.add_theme_color_override("font_color", Tokens.WARNING)
	_kyber_result_label.clip_text = true
	_battle_box.add_child(_kyber_result_label)
	_kyber_apply_button = Button.new()
	_kyber_apply_button.text = "Apply result"
	_kyber_apply_button.pressed.connect(_on_kyber_apply_pressed)
	_battle_box.add_child(_kyber_apply_button)

	_offline_setup_button = Button.new()
	_offline_setup_button.text = "Match settings"
	_offline_setup_button.add_theme_font_override("font", Tokens.FONT_BOLD)
	_offline_setup_button.tooltip_text = ("Show the Arcade / Instant Action settings for this offline "
		+ "battle.")
	_offline_setup_button.pressed.connect(func():
		_sfx_confirm()
		_show_offline_briefing_modal())
	_battle_box.add_child(_offline_setup_button)
	var yellow := _primary_button("")
	for state_name in ["normal", "hover", "pressed", "focus"]:
		_offline_setup_button.add_theme_stylebox_override(state_name, yellow.get_theme_stylebox(state_name))
	for colour_name in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color",
			"font_hover_pressed_color"]:
		_offline_setup_button.add_theme_color_override(colour_name, Tokens.VOID)
	for yb in [_kyber_connect_button, _kyber_apply_button]:
		yb.add_theme_font_override("font", Tokens.FONT_BOLD)
		for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
			yb.add_theme_stylebox_override(state_name, yellow.get_theme_stylebox(state_name))
		for colour_name in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color",
				"font_hover_pressed_color", "font_disabled_color"]:
			yb.add_theme_color_override(colour_name, Tokens.VOID)
	_kyber_play_button.add_theme_font_override("font", Tokens.FONT_BOLD)
	for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		_kyber_play_button.add_theme_stylebox_override(state_name, yellow.get_theme_stylebox(state_name))
	for colour_name in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color",
			"font_hover_pressed_color", "font_disabled_color"]:
		_kyber_play_button.add_theme_color_override(colour_name, Tokens.VOID)
	yellow.free()

	_more_button = Button.new()
	_more_button.text = "More…"
	_more_button.tooltip_text = "Manual winner report, for when there's no automatic KYBER result"
	_more_button.pressed.connect(func():
		if _more_popup.visible:
			_sfx_cancel()
			_close_more_menu()
		else:
			_sfx_move()
			_open_more_menu())
	_battle_box.add_child(_more_button)
	_build_more_menu()

	_layout_topbar()


func _build_more_menu() -> void:
	_more_scrim = Control.new()
	_more_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_more_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_more_scrim.visible = false
	_more_scrim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			_sfx_cancel()
			_close_more_menu())
	add_child(_more_scrim)

	_more_popup = PanelContainer.new()
	var pop_style := StyleBoxFlat.new()
	pop_style.bg_color = Tokens.SURFACE
	pop_style.border_color = Tokens.SURFACE_EDGE
	pop_style.set_border_width_all(1)
	pop_style.set_corner_radius_all(8)
	pop_style.set_content_margin_all(int(Tokens.SPACE_2))
	_more_popup.add_theme_stylebox_override("panel", pop_style)
	_more_popup.visible = false
	add_child(_more_popup)

	_more_menu_box = VBoxContainer.new()
	_more_menu_box.add_theme_constant_override("separation", int(Tokens.SPACE_1))
	_more_popup.add_child(_more_menu_box)

	_win_buttons.clear()
	for i in 2:
		var win_button := Button.new()
		win_button.pressed.connect(func():
			_close_more_menu()
			_on_victor_reported(_campaign_factions()[i]))
		_win_buttons.append(win_button)
		_more_menu_box.add_child(win_button)
	_abandon_button = Button.new()
	_abandon_button.text = "Abandoned"
	_abandon_button.pressed.connect(func():
		_close_more_menu()
		_on_abandoned())
	_more_menu_box.add_child(_abandon_button)
	_restart_battle_button = Button.new()
	_restart_battle_button.text = "Restart battle"
	_restart_battle_button.tooltip_text = ("Clears GC's own stuck/misfired match state and "
		+ "tells KYBER to restart the current round from scratch — for when a match didn't "
		+ "play out (or GC reported \"no winner\" with nothing actually decided) and there's "
		+ "no other way back to a fresh \"Play in KYBER\".")
	_restart_battle_button.pressed.connect(func():
		_close_more_menu()
		_on_restart_battle_pressed())
	_more_menu_box.add_child(_restart_battle_button)
	_style_result_buttons_for_popup()


func _style_result_button_popup(b: Button) -> void:
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(160.0, 0.0)


func _style_result_button_inline(b: Button) -> void:
	b.flat = false
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2.ZERO


func _style_result_buttons_for_popup() -> void:
	for b in _win_buttons:
		_style_result_button_popup(b)
	if is_instance_valid(_restart_battle_button):
		_style_result_button_popup(_restart_battle_button)


func _style_abandon_inline() -> void:
	if is_instance_valid(_abandon_button):
		_style_result_button_inline(_abandon_button)


func _place_result_buttons(inline: bool, restart_inline := false) -> void:
	if not is_instance_valid(_more_menu_box) or not is_instance_valid(_battle_box):
		return
	if is_instance_valid(_abandon_button) and _abandon_button.get_parent() != _battle_box:
		_abandon_button.get_parent().remove_child(_abandon_button)
		_battle_box.add_child(_abandon_button)
	_style_abandon_inline()
	var target: Node = _battle_box if inline else _more_menu_box
	for n: Button in _win_buttons:
		if n.get_parent() != target:
			n.get_parent().remove_child(n)
			target.add_child(n)
		if inline:
			_style_result_button_inline(n)
		else:
			_style_result_button_popup(n)
	if is_instance_valid(_restart_battle_button):
		var rtarget: Node = _battle_box if restart_inline else _more_menu_box
		if _restart_battle_button.get_parent() != rtarget:
			_restart_battle_button.get_parent().remove_child(_restart_battle_button)
			rtarget.add_child(_restart_battle_button)
		if restart_inline:
			_style_result_button_inline(_restart_battle_button)
		else:
			_style_result_button_popup(_restart_battle_button)


func _battle_is_space() -> bool:
	return state != null and state.has_pending_battle() and bool(state.pending_battle.get("space_battle", false))


func _battle_is_coop() -> bool:
	if state == null or not state.has_pending_battle():
		return false
	var req := Battle.Request.from_dict(state.pending_battle)
	var planet := state.get_planet(req.planet_id)
	if planet == null:
		return false
	var r := KyberBridge.resolve_map(req, planet, ContentLoader.load_map_catalog(state.campaign_id), _current_seat_faction(), _is_offline())
	return String((r["entry"] as Dictionary).get("mode", "")) == "coop"


func _coop_result_hold_active() -> bool:
	return _coop_result_unlock_ms > Time.get_ticks_msec() and _battle_is_coop()


func _open_more_menu() -> void:
	if not _layer_is_open(_more_popup):
		_push_ui_layer(_more_popup, _close_more_menu)
	_more_scrim.visible = true
	_more_popup.visible = true
	_layout_topbar()


func _close_more_menu() -> void:
	_pop_ui_layer(_more_popup)
	if is_instance_valid(_more_scrim):
		_more_scrim.visible = false
	if is_instance_valid(_more_popup):
		_more_popup.visible = false


func _build_settings_menu() -> void:
	_settings_scrim = Control.new()
	_settings_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_scrim.visible = false
	_settings_scrim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			_sfx_cancel()
			_close_settings())
	add_child(_settings_scrim)

	_settings_popup = PanelContainer.new()
	var pop_style := StyleBoxFlat.new()
	pop_style.bg_color = Tokens.SURFACE
	pop_style.border_color = Tokens.SURFACE_EDGE
	pop_style.set_border_width_all(1)
	pop_style.set_corner_radius_all(8)
	pop_style.set_content_margin_all(int(Tokens.SPACE_2))
	_settings_popup.add_theme_stylebox_override("panel", pop_style)
	_settings_popup.visible = false
	add_child(_settings_popup)

	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", int(Tokens.SPACE_1))
	_settings_popup.add_child(menu)

	menu.add_child(_settings_item("New Campaign", _on_difficulty_pressed))
	menu.add_child(_settings_item("Save / Load Game", _on_saves_pressed))
	menu.add_child(_settings_item("Spectators…", _on_spectators_pressed))
	if not GcPrefs.offline_only():
		_kyber_setup_button = _settings_item("KYBER Setup…", _on_kyber_setup_pressed)
		menu.add_child(_kyber_setup_button)
	menu.add_child(_settings_item("Options…", _on_options_pressed))
	if not OS.has_feature("web"):
		menu.add_child(_settings_item("Exit", func(): get_tree().quit()))

	_gear_button = Button.new()
	_gear_button.draw.connect(func(): _draw_gear(_gear_button))
	for sig: Signal in [_gear_button.mouse_entered, _gear_button.mouse_exited,
			_gear_button.focus_entered, _gear_button.focus_exited]:
		sig.connect(_gear_button.queue_redraw)
	_gear_button.tooltip_text = "Settings"
	_gear_button.flat = true
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		_gear_button.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_gear_button.custom_minimum_size = Vector2(GEAR_SIZE, GEAR_SIZE)
	_gear_button.size = Vector2(GEAR_SIZE, GEAR_SIZE)
	_gear_button.pressed.connect(func():
		if _settings_popup.visible:
			_sfx_cancel()
			_close_settings()
		else:
			_sfx_move()
			_open_settings())
	add_child(_gear_button)


func _settings_item(label: String, handler: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(180.0, 0.0)
	b.add_theme_font_override("font", Tokens.FONT_MEDIUM)
	b.add_theme_color_override("font_color", Tokens.TEXT_DIM)
	b.add_theme_color_override("font_hover_color", Tokens.TEXT)
	b.pressed.connect(func():
		_sfx_move()
		_close_settings()
		handler.call())
	return b


func _open_settings() -> void:
	if not _layer_is_open(_settings_popup):
		_push_ui_layer(_settings_popup, _close_settings)
	move_child(_settings_scrim, get_child_count() - 1)
	move_child(_settings_popup, get_child_count() - 1)
	_settings_scrim.visible = true
	_settings_popup.visible = true
	_layout_topbar()


func _close_settings() -> void:
	_pop_ui_layer(_settings_popup)
	if is_instance_valid(_settings_scrim):
		_settings_scrim.visible = false
	if is_instance_valid(_settings_popup):
		_settings_popup.visible = false


const PAN_DRAG_THRESHOLD_PX := 6.0
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_on_mouse_motion(event as InputEventMouseMotion)
		return
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		if mb.pressed and _ui_layers.is_empty():
			_handle_scroll_zoom(mb)
		return
	if mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_RIGHT:
		_pan_button_down = mb.pressed
		return
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_press_pos = mb.position
		_press_active = true
		_press_moved = false
		return
	var was_drag := _press_moved
	_press_active = false
	_press_moved = false
	if was_drag:
		return
	_handle_map_click(mb.position)


func _on_mouse_motion(mm: InputEventMouseMotion) -> void:
	_keyboard_map_nav = false
	var fo := get_viewport().gui_get_focus_owner()
	if fo is Button and fo.is_visible_in_tree():
		fo.release_focus()
	var left_held := _press_active and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	if left_held and not _press_moved:
		if mm.position.distance_to(_press_pos) < PAN_DRAG_THRESHOLD_PX:
			return
		_press_moved = true
	if _pan_button_down or (left_held and _press_moved):
		_pan_view(mm.relative)
		return
	if state == null:
		return
	var h := _planet_at(mm.position)
	var hid: StringName = h.id if h != null else &""
	if hid != _hover_id:
		_hover_id = hid
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hover_is_actionable(hid) else Control.CURSOR_ARROW
		queue_redraw()


func _hover_is_actionable(hid: StringName) -> bool:
	if hid == &"":
		return false
	if selected_fleet == null:
		return true
	return _reachable_ids().has(hid)


func _pan_view(rel: Vector2) -> void:
	if _camera == null or state == null or state.has_pending_battle() or _zoom_t < 0.02:
		return
	var vp_h := maxf(get_viewport_rect().size.y, 1.0)
	var world_per_px := 2.0 * absf(_camera.position.z) * tan(deg_to_rad(_camera.fov * 0.5)) / vp_h
	var d := Vector3(-rel.x, rel.y, 0.0) * world_per_px / maxf(_zoom_t, 0.05)
	_zoom_planet_id = &""
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_zoom_target_pos_raw = _clamp_pan(_zoom_target_pos_raw + d)
	_zoom_target_pos = _clamp_pan(_zoom_target_pos + d)
	_apply_zoom(_zoom_t)


func _clamp_pan(v: Vector3) -> Vector3:
	var t := maxf(_zoom_t, 0.05)
	var cam_x := clampf(t * v.x, -MAP_SPREAD.x * 1.1, MAP_SPREAD.x * 1.1)
	var cam_y_min := -MAP_SPREAD.y * 1.1 + MAP_Y_OFFSET
	var cam_y_max := MAP_SPREAD.y * 1.1 + MAP_Y_OFFSET
	var cam_y := clampf(CAMERA_HOME_POS.y * (1.0 - t) + t * (v.y + BATTLE_CAMERA_Y_LIFT), cam_y_min, cam_y_max)
	return Vector3(cam_x / t, (cam_y - CAMERA_HOME_POS.y * (1.0 - t)) / t - BATTLE_CAMERA_Y_LIFT, v.z)


func _handle_map_click(pos: Vector2) -> void:
	var hit := _planet_at(pos)
	_activate_world(hit)


func _activate_world(hit: Planet) -> void:
	_notice = ""

	if _watching:
		_inspect_id = hit.id if hit != null else &""
		_refresh()
		return

	if state.has_pending_battle() or state.is_over() or _ai_opening_seed >= 0:
		return

	if selected_fleet != null:
		if hit == null or not _reachable_ids().has(hit.id):
			return
		_sfx_confirm()
		_inspect_id = hit.id
		pending_dest = hit.id
		_refresh()
		return

	if hit == null:
		_clear_selection()
		_refresh()
		return
	_sfx_confirm()
	_inspect_id = hit.id

	for f in state.fleets_at(hit.id):
		if f.owner == _current_seat_faction() and f.owner == state.active_faction and not f.has_moved:
			selected_fleet = f
			pending_dest = &""
			_refresh()
			return

	_refresh()


func _is_net_client() -> bool:
	return _gc_net != null and _gc_net.role == GcNet.Role.CLIENT


func _is_my_turn_to_act() -> bool:
	if _watching:
		return false
	if _gc_net == null:
		return state == null or state.two_player or state.active_faction == state.player_faction
	return _gc_net.role == GcNet.Role.HOST and state.active_faction == _gc_net.my_faction


func _gc_net_broadcast() -> void:
	if _gc_net != null and _gc_net.role == GcNet.Role.HOST and _gc_net.is_peer_connected():
		_gc_net.send_state(state.to_dict())


func _on_move_pressed() -> void:
	if selected_fleet == null or pending_dest == &"":
		return
	_sfx_confirm()
	if _is_net_client():
		_gc_net.send_intent({"type": "move", "fleet_id": String(selected_fleet.id), "dest": String(pending_dest)})
		_clear_selection()
		_notice = ""
		_refresh()
		return
	if not _is_my_turn_to_act():
		_clear_selection()
		return
	_notice = ""
	var outcome := TurnResolver.move_fleet(state, selected_fleet.id, pending_dest)
	if outcome.status == TurnResolver.MoveStatus.INVALID:
		_notice = outcome.reason
		pending_dest = &""
	else:
		_clear_selection()
	_gc_net_broadcast()
	_refresh()


func _on_cancel_pressed() -> void:
	_sfx_cancel()
	_notice = ""
	_clear_selection()
	_refresh()


func _on_buy_pressed() -> void:
	_sfx_confirm()
	if _is_net_client():
		_gc_net.send_intent({"type": "buy"})
		_clear_selection()
		_notice = ""
		_refresh()
		return
	if not _is_my_turn_to_act():
		return
	_notice = ""
	var outcome := TurnResolver.buy_fleet(state, _current_seat_faction())
	if not outcome.ok:
		_notice = outcome.reason
	_clear_selection()
	_gc_net_broadcast()
	_refresh()


func _on_reinforce_pressed() -> void:
	_sfx_confirm()
	if selected_fleet == null:
		return
	if _is_net_client():
		_gc_net.send_intent({"type": "reinforce", "fleet_id": String(selected_fleet.id)})
		_notice = ""
		_refresh()
		return
	if not _is_my_turn_to_act():
		return
	_notice = ""
	var outcome := TurnResolver.reinforce_fleet(state, selected_fleet.id)
	if not outcome.ok:
		_notice = outcome.reason
	else:
		GcLog.note("gc", "%s fleet at %s reinforced → tier %d" % [
			Faction.display_name(selected_fleet.owner),
			_planet_name(selected_fleet.location), selected_fleet.reinforcement_tier,
		])
	_gc_net_broadcast()
	_refresh()


func _on_training_pressed() -> void:
	_sfx_confirm()
	if selected_fleet == null:
		return
	if _is_net_client():
		_gc_net.send_intent({"type": "train", "fleet_id": String(selected_fleet.id)})
		_notice = ""
		_refresh()
		return
	if not _is_my_turn_to_act():
		return
	_notice = ""
	var outcome := TurnResolver.buy_combat_training(state, selected_fleet.id)
	if not outcome.ok:
		_notice = outcome.reason
	else:
		GcLog.note("gc", "%s fleet at %s reached Combat Training %s" % [
			Faction.display_name(selected_fleet.owner), _planet_name(selected_fleet.location),
			_roman(selected_fleet.combat_training_level),
		])
	_gc_net_broadcast()
	_refresh()


func _clear_selection() -> void:
	selected_fleet = null
	pending_dest = &""
	_inspect_id = &""


func _ai_phase_running() -> bool:
	return state != null and not state.two_player and _gc_net == null and not _watching \
			and not state.is_over() and state.active_faction != state.player_faction


var _ai_wait_s := AI_FIRST_STEP_S

func _ai_pace_process(delta: float) -> void:
	if state == null or _no_campaign or state.two_player or _watching or _is_net_client():
		return
	if state.is_over() or state.has_pending_battle() or state.active_faction == state.player_faction:
		_ai_wait_s = AI_FIRST_STEP_S
		return
	_ai_wait_s -= delta
	if _ai_wait_s > 0.0:
		return
	var r := TurnResolver.step_ai_phase(state)
	var who := Faction.display_name(Faction.opponent(state.player_faction))
	if bool(r.get("done", false)):
		_ai_wait_s = AI_FIRST_STEP_S
		_notice = "Your turn." if not state.ai_opened or state.turn > 1 else "The enemy moved first."
	elif bool(r.get("ran", false)):
		match String(r.get("type", "")):
			"buy":
				_notice = "%s musters a new fleet." % who
				_ai_wait_s = AI_UPGRADE_STEP_S
			"reinforce":
				_notice = "%s reinforces a fleet." % who
				_ai_wait_s = AI_UPGRADE_STEP_S
			"train":
				_notice = "%s drills a fleet." % who
				_ai_wait_s = AI_UPGRADE_STEP_S
			"move":
				var dest := StringName(String(r.get("dest", "")))
				_notice = "%s moves a fleet to %s." % [who, _planet_name(dest)]
				_ai_wait_s = FLEET_MOVE_TIME + AI_MOVE_PAUSE_S
			_:
				_ai_wait_s = AI_UPGRADE_STEP_S
	_gc_net_broadcast()
	_refresh()


func _on_end_turn_pressed() -> void:
	_sfx_cancel()
	if _is_net_client():
		_gc_net.send_intent({"type": "end_turn"})
		_clear_selection()
		_notice = ""
		_refresh()
		return
	if not _is_my_turn_to_act():
		return
	_notice = ""
	if TurnResolver.end_turn(state):
		_clear_selection()
		_gc_net_broadcast()
		_refresh()


func _reset_kyber_battle_state() -> void:
	_kyber_staged = {}
	_kyber_awaiting = {}
	_kyber_match_live = false
	_coop_result_unlock_ms = 0
	_coop_result_armed = false
	_kyber_watch.disarm()


func _on_victor_reported(victor: StringName) -> void:
	if not state.has_pending_battle():
		return
	_sfx_confirm()
	_notice = ""
	_reset_kyber_battle_state()
	var request := Battle.Request.from_dict(state.pending_battle)
	if _battle_active:
		_exit_battle_view()
	if _is_net_client():
		_gc_net.send_intent({"type": "battle_result", "victor": String(victor)})
		_clear_selection()
		_notice = ""
		_refresh()
		return
	TurnResolver.resolve_player_battle(state, TurnResolver.manual_result(request, victor))
	_clear_selection()
	_gc_net_broadcast()
	_refresh()


func _on_restart_battle_pressed() -> void:
	if not state.has_pending_battle():
		return
	_sfx_confirm()
	_notice = ""
	_reset_kyber_battle_state()
	if _kyber_link != null and _kyber_link.is_online():
		_kyber_link.restart_match()
		_notice = "Told KYBER to restart the match — click \"Play in KYBER\" again once it's back at the front end, if it doesn't just reload."
	else:
		_notice = "Cleared the stuck match state — KYBER isn't connected, so click \"Play in KYBER\" again once it is."
	_refresh()


func _on_abandoned() -> void:
	if not state.has_pending_battle():
		return
	_sfx_cancel()
	_notice = ""
	_reset_kyber_battle_state()
	var request := Battle.Request.from_dict(state.pending_battle)
	if _battle_active:
		_exit_battle_view()
	if _is_net_client():
		_gc_net.send_intent({"type": "battle_result", "abandoned": true,
			"abandoned_by": String(_current_seat_faction())})
		_clear_selection()
		_notice = ""
		_refresh()
		return
	TurnResolver.resolve_player_battle(state,
		TurnResolver.abandoned_result(request, _current_seat_faction()))
	_clear_selection()
	_gc_net_broadcast()
	_refresh()


func _on_options_pressed() -> void:
	var shell := _modal_overlay("Options", Vector2(420, 360), false, false, true)
	var overlay: Control = shell["overlay"]
	var col: VBoxContainer = shell["body"]
	var controls := Button.new()
	controls.text = "Controls…"
	controls.pressed.connect(func():
		_sfx_move()
		_on_controls_pressed())
	col.add_child(controls)
	_display_toggle_button = Button.new()
	_display_toggle_button.text = _fullscreen_toggle_label()
	_display_toggle_button.pressed.connect(func():
		_sfx_move()
		_on_display_pressed())
	col.add_child(_display_toggle_button)
	_music_toggle_button = Button.new()
	_music_toggle_button.text = _music_toggle_label()
	_music_toggle_button.pressed.connect(func():
		_sfx_move()
		_on_toggle_music_pressed())
	col.add_child(_music_toggle_button)
	var more_toggle := CheckBox.new()
	more_toggle.text = "Show the More… KYBER debug menu"
	more_toggle.tooltip_text = ("Off by default. The menu contains only Restart Battle; the normal winner "
		+ "buttons stay in the battle row when needed.")
	more_toggle.button_pressed = GcPrefs.show_online_more_menu()
	more_toggle.toggled.connect(func(on: bool):
		GcPrefs.set_show_online_more_menu(on)
		_refresh())
	if not GcPrefs.offline_only():
		col.add_child(more_toggle)
	var close := Button.new()
	close.text = "Close"
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func():
		_sfx_cancel()
		overlay.queue_free())
	col.add_child(close)


func _on_kyber_setup_pressed() -> void:
	if is_instance_valid(_kyber_modal):
		return
	_kyber_message = ""
	_build_kyber_modal()
	_kyber_refresh()


func _modal_overlay(title_text: String, want := Vector2(560, 620), center_content: bool = false, fill_height: bool = false, auto_height: bool = false) -> Dictionary:
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP

	var scrim := ColorRect.new()
	scrim.color = Color(0, 0, 0, 0.6)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scrim_shader := load("res://ui/frosted_bar.gdshader")
	if scrim_shader != null:
		var scrim_mat := ShaderMaterial.new()
		scrim_mat.shader = scrim_shader
		scrim_mat.set_shader_parameter("tint", Color(0.02, 0.02, 0.04, 0.72))
		scrim.material = scrim_mat
		scrim.color = Color.WHITE
	overlay.add_child(scrim)

	var panel := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Tokens.SURFACE
	style.border_color = Tokens.SURFACE_EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(16)
	panel.add_theme_stylebox_override("panel", style)
	panel.clip_contents = true
	var group := CanvasGroup.new()
	var scan_mat := ShaderMaterial.new()
	scan_mat.shader = PANEL_SCAN_SHADER
	group.material = scan_mat
	panel.theme = theme
	group.add_child(panel)
	overlay.add_child(group)
	var anim := {"tween": null, "ready": false, "smooth_until": 0, "scan": null, "reclamp": null}
	var scan := func():
		if DisplayServer.get_name() == "headless" or not overlay.is_inside_tree() or not bool(anim["ready"]):
			return
		var content := panel.get_child(0) as Control if panel.get_child_count() > 0 else null
		if content != null:
			if anim["scan"] != null:
				(anim["scan"] as Tween).kill()
			content.modulate.a = 0.0
			var tw := overlay.create_tween()
			tw.tween_property(content, "modulate:a", 1.0, 0.22).set_ease(Tween.EASE_OUT)
			anim["scan"] = tw
		anim["smooth_until"] = Time.get_ticks_msec() + 250
	overlay.set_meta("scan", scan)
	var headless := DisplayServer.get_name() == "headless"
	if not headless:
		scan_mat.set_shader_parameter("open", 0.0)
	overlay.tree_entered.connect(func():
		if headless:
			return
		await get_tree().process_frame
		await get_tree().process_frame
		if not is_instance_valid(overlay) or not overlay.is_inside_tree():
			return
		var waited := 0.0
		while has_node("LaunchSplash") and waited < 8.0:
			await get_tree().process_frame
			waited += get_process_delta_time()
			if not is_instance_valid(overlay) or not overlay.is_inside_tree():
				return
		(anim["reclamp"] as Callable).call()
		anim["ready"] = true
		var content := panel.get_child(0) as Control if panel.get_child_count() > 0 else null
		if content != null:
			content.modulate.a = 0.0
		await get_tree().process_frame
		var t := 0.0
		const OPEN_S := 0.5
		while t < OPEN_S:
			if not is_instance_valid(overlay) or not overlay.is_inside_tree():
				return
			await get_tree().process_frame
			t += minf(get_process_delta_time(), 1.0 / 30.0)
			var k := clampf(t / OPEN_S, 0.0, 1.0)
			scan_mat.set_shader_parameter("open", lerpf(0.012, 1.0, 1.0 - pow(1.0 - k, 3.0)))
			if content != null:
				content.modulate.a = clampf((k - 0.35) / 0.5, 0.0, 1.0)
		scan_mat.set_shader_parameter("open", 1.0)
		if content != null:
			content.modulate.a = 1.0, CONNECT_ONE_SHOT)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, int(Tokens.SPACE_4))

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", int(Tokens.SPACE_3))
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if center_content:
		body.custom_minimum_size.x = want.x - Tokens.SPACE_4 * 2.0
		if fill_height:
			body.custom_minimum_size.y = want.y - Tokens.SPACE_4 * 2.0
		var clip := Control.new()
		clip.clip_contents = true
		clip.set_anchors_preset(Control.PRESET_FULL_RECT)
		var center := CenterContainer.new()
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		center.add_child(body)
		clip.add_child(center)
		margin.add_child(clip)
	else:
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		scroll.clip_contents = true
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(body)
		margin.add_child(scroll)
	panel.add_child(margin)

	var title := Label.new()
	title.text = title_text.to_upper()
	title.add_theme_color_override("font_color", Tokens.TEXT)
	title.add_theme_font_override("font", Tokens.FONT_BOLD)
	title.add_theme_font_size_override("font_size", Tokens.FONT_SIZE_TITLE)
	body.add_child(title)

	var reclamp := func():
		var vp := get_viewport_rect().size
		var w := minf(float(body.get_meta("width", want.x)), vp.x - 32.0)
		var h := want.y
		if auto_height:
			h = body.get_combined_minimum_size().y + Tokens.SPACE_4 * 2.0
			h = clampf(h, 180.0, vp.y - 32.0)
		var s := Vector2(w, minf(h, vp.y - 32.0))
		var at := ((vp - s) * 0.5).clamp(Vector2(16, 16), (vp - s - Vector2(16, 16)).max(Vector2(16, 16)))
		if bool(anim["ready"]) and Time.get_ticks_msec() < int(anim["smooth_until"]):
			if anim["tween"] != null:
				(anim["tween"] as Tween).kill()
			var from_size := panel.size
			var from_top := panel.position.y
			var tw := panel.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_method(func(t: float):
				var cur := Vector2(s.x, lerpf(from_size.y, s.y, t))
				panel.size = cur
				panel.position = Vector2(roundf((vp.x - cur.x) * 0.5), lerpf(from_top, at.y, t)), 0.0, 1.0, 0.35)
			anim["tween"] = tw
		else:
			panel.size = s
			panel.position = at
	reclamp.call()
	anim["reclamp"] = reclamp
	anim["ready"] = headless
	get_viewport().size_changed.connect(reclamp)
	if auto_height:
		body.minimum_size_changed.connect(reclamp)
	overlay.tree_exiting.connect(func():
		if get_viewport().size_changed.is_connected(reclamp):
			get_viewport().size_changed.disconnect(reclamp)
		if auto_height and body.minimum_size_changed.is_connected(reclamp):
			body.minimum_size_changed.disconnect(reclamp))

	overlay.set_meta("controller_layer", true)
	add_child(overlay)
	overlay.tree_exiting.connect(func(): _pop_ui_layer(overlay))
	_push_ui_layer(overlay, func(): overlay.queue_free())
	return {"overlay": overlay, "body": body}


func _build_kyber_modal() -> void:
	var shell := _modal_overlay("KYBER Setup", Vector2(600, 700), false, false, true)
	var overlay: Control = shell["overlay"]
	var col: VBoxContainer = shell["body"]

	var blurb := Label.new()
	blurb.text = ("Galactic Conquest injects a custom plugin into the KYBER Launcher to "
		+ "enable connectivity. Select your kyber_launcher.exe file in your installation "
		+ "directory below:")
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.add_theme_color_override("font_color", Tokens.TEXT_DIM)
	col.add_child(blurb)

	var path_row := HBoxContainer.new()
	path_row.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	_kyber_path_edit = LineEdit.new()
	_kyber_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kyber_path_edit.placeholder_text = "C:\\path\\to\\kyber_launcher.exe"
	var configured := KyberPluginInstaller.configured_launcher_path()
	_kyber_path_edit.text = configured if not configured.is_empty() else KyberPluginInstaller.detect_launcher()
	_kyber_path_edit.focus_exited.connect(_kyber_refresh)
	path_row.add_child(_kyber_path_edit)
	var detect_button := Button.new()
	detect_button.text = "Detect"
	detect_button.pressed.connect(_on_kyber_detect_pressed)
	path_row.add_child(detect_button)
	var browse_button := Button.new()
	browse_button.text = "Browse…"
	browse_button.tooltip_text = "Pick kyber_launcher.exe yourself if Detect can't find it."
	browse_button.pressed.connect(func():
		_sfx_move()
		var dlg := FileDialog.new()
		dlg.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		dlg.access = FileDialog.ACCESS_FILESYSTEM
		dlg.filters = PackedStringArray(["*.exe ; Executables"])
		dlg.title = "Select kyber_launcher.exe"
		dlg.current_file = "kyber_launcher.exe"
		dlg.size = Vector2i(760, 520)
		dlg.file_selected.connect(func(path: String):
			_kyber_path_edit.text = path.replace("\\", "/")
			_kyber_message = ""
			_kyber_refresh())
		overlay.add_child(dlg)
		dlg.popup_centered())
	path_row.add_child(browse_button)
	col.add_child(path_row)

	_kyber_status_label = Label.new()
	_kyber_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_kyber_status_label.add_theme_color_override("font_color", Tokens.WARNING)
	col.add_child(_kyber_status_label)

	col.add_child(HSeparator.new())
	var cli := _host_cli()
	var host_status := Label.new()
	host_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host_status.add_theme_color_override("font_color", Tokens.WARNING)
	if cli.is_empty():
		var missing := Label.new()
		missing.text = "KYBER's command-line tool (kyber_cli.exe) wasn't found. Install KYBER from its Launcher, then reopen this window."
		missing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		missing.add_theme_color_override("font_color", Tokens.TEXT_DIM)
		col.add_child(missing)
	else:
		var pick := {"after_kyber": func():
			_on_kyber_close_pressed()
			_refresh()}
		_add_wizard_host(col, host_status, cli, pick)
		col.add_child(host_status)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	var uninstall_button := Button.new()
	uninstall_button.text = "Uninstall Plugin"
	uninstall_button.pressed.connect(_on_kyber_uninstall_pressed)
	bottom.add_child(uninstall_button)
	var close_button := Button.new()
	close_button.text = "Close"
	close_button.pressed.connect(_on_kyber_close_pressed)
	bottom.add_child(close_button)
	col.add_child(bottom)

	_kyber_modal = overlay
	overlay.set_meta("controller_cancel", _on_kyber_close_pressed)


func _kyber_refresh() -> void:
	if _kyber_status_label == null:
		return
	var launcher_found := bool(KyberPluginInstaller.status(_kyber_path_edit.text.strip_edges())["launcher_found"])
	var lines: Array[String] = []
	if not launcher_found:
		lines.append("Launcher not found - set the path above, or press Detect.")
	if _kyber_message != "":
		lines.append(_kyber_message)
	_kyber_status_label.text = "\n".join(PackedStringArray(lines))
	_kyber_status_label.visible = not lines.is_empty()


func _on_kyber_detect_pressed() -> void:
	var found := KyberPluginInstaller.detect_launcher()
	if found.is_empty():
		_kyber_message = "Couldn't find kyber_launcher.exe automatically — paste the full path."
	else:
		_kyber_path_edit.text = found
		_kyber_message = ""
	_kyber_refresh()


func _on_kyber_uninstall_pressed() -> void:
	var res := KyberPluginInstaller.uninstall(_kyber_path_edit.text.strip_edges())
	_kyber_message = String(res.get("reason", "Removed."))
	_kyber_refresh()


func _on_kyber_close_pressed() -> void:
	if is_instance_valid(_kyber_modal):
		_kyber_modal.queue_free()
	_kyber_modal = null
	_kyber_path_edit = null
	_kyber_status_label = null


func _on_log_pressed() -> void:
	if is_instance_valid(_log_modal):
		return
	_build_log_modal()


func _build_log_modal() -> void:
	var shell := _modal_overlay("Debug", Vector2(860, 720))
	var overlay: Control = shell["overlay"]
	var col: VBoxContainer = shell["body"]

	var hotseat_toggle := CheckBox.new()
	hotseat_toggle.text = "Enable 2 Player (hotseat) [experimental]"
	hotseat_toggle.tooltip_text = "Adds \"2 Players (hotseat)\" back to the New Game wizard's player-count step."
	hotseat_toggle.button_pressed = GcPrefs.hotseat_enabled()
	hotseat_toggle.toggled.connect(func(on: bool): GcPrefs.set_hotseat_enabled(on))
	col.add_child(hotseat_toggle)

	var more_toggle := CheckBox.new()
	more_toggle.text = "Show the More… KYBER debug menu [debug]"
	more_toggle.tooltip_text = ("Off by default in every mode. The menu contains only "
		+ "Restart Battle; the normal winner buttons stay in the battle row when needed.")
	more_toggle.button_pressed = GcPrefs.show_online_more_menu()
	more_toggle.toggled.connect(func(on: bool):
		GcPrefs.set_show_online_more_menu(on)
		_refresh())
	if not GcPrefs.offline_only():
		col.add_child(more_toggle)

	var autoapply_toggle := CheckBox.new()
	autoapply_toggle.text = "Auto-apply a clear KYBER result [debug]"
	autoapply_toggle.tooltip_text = "Skip the Apply click when KYBER reports a clear winner."
	autoapply_toggle.button_pressed = GcPrefs.auto_apply_results()
	autoapply_toggle.toggled.connect(func(on: bool): GcPrefs.set_auto_apply_results(on))
	col.add_child(autoapply_toggle)

	var verbose_toggle := CheckBox.new()
	verbose_toggle.text = "Verbose KYBER message log [diagnostic]"
	verbose_toggle.tooltip_text = ("Sets KYBER_MESSAGE_DEBUG — logs the name of every engine "
		+ "message KYBER sees, not just the ones it acts on. Takes effect on the next launch; "
		+ "makes the KYBER log much larger.")
	verbose_toggle.button_pressed = GcPrefs.kyber_message_debug()
	verbose_toggle.toggled.connect(func(on: bool): GcPrefs.set_kyber_message_debug(on))
	col.add_child(verbose_toggle)

	_log_text = TextEdit.new()
	_log_text.editable = false
	_log_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_log_text.custom_minimum_size = Vector2(0, 300)
	_log_text.add_theme_font_size_override("font_size", 12)
	col.add_child(_log_text)

	if _kyber_link != null:
		var grpc_head := Label.new()
		grpc_head.text = "gRPC (experimental — bypasses the gc_result plugin entirely)"
		grpc_head.add_theme_color_override("font_color", Tokens.TEXT)
		col.add_child(grpc_head)

		var grpc_blurb := Label.new()
		grpc_blurb.text = ("Calls KYBER's own local interface directly (bridge/kyber_grpc.gd,"
			+ " its README has the findings) instead of going through gc_result's Lua plugin"
			+ " — works even if the socket above shows unlinked, needs only a live game with"
			+ " Kyber injected. Needs grpcurl.exe at tools/grpcurl.exe (download it yourself,"
			+ " https://github.com/fullstorydev/grpcurl/releases) — every call fails with a"
			+ " clear message if it's missing.")
		grpc_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grpc_blurb.add_theme_color_override("font_color", Tokens.TEXT_DIM)
		col.add_child(grpc_blurb)

		var grpc_info_button := Button.new()
		grpc_info_button.text = "gRPC: Get info"
		grpc_info_button.tooltip_text = ("Common.GetInfo — current server state: id, level/"
			+ "mode, and a player list (id/name/teamId only — no kills/deaths/score, that "
			+ "field doesn't exist on this interface at all). Dumps the raw response to the "
			+ "log below.")
		grpc_info_button.pressed.connect(func():
			grpc_info_button.disabled = true
			grpc_info_button.text = "gRPC: Get info (waiting...)"
			KyberGrpc.get_info_async(func(res: Dictionary):
				grpc_info_button.disabled = false
				grpc_info_button.text = "gRPC: Get info"
				if res.get("ok", false):
					GcLog.note("grpc", "GetInfo -> %s" % JSON.stringify(res.get("data", {})))
				else:
					GcLog.note("grpc", "GetInfo failed: %s" % String(res.get("reason", "")))
				_sync_log_text(true)))
		col.add_child(grpc_info_button)

		var grpc_cmd_row := HBoxContainer.new()
		grpc_cmd_row.add_theme_constant_override("separation", int(Tokens.SPACE_2))
		_grpc_cmd_edit = LineEdit.new()
		_grpc_cmd_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_grpc_cmd_edit.placeholder_text = "e.g. AutoPlayers.ForceFillGameplayBotsTeam1 20"
		_grpc_cmd_edit.tooltip_text = ("Any console command — Common.RunCommand is the same "
			+ "power as Console.Execute() in the Lua plugin, just issued from outside the "
			+ "game entirely.")
		grpc_cmd_row.add_child(_grpc_cmd_edit)
		var grpc_cmd_button := Button.new()
		grpc_cmd_button.text = "gRPC: Run command"
		grpc_cmd_button.pressed.connect(func():
			var cmd := _grpc_cmd_edit.text.strip_edges()
			if cmd.is_empty():
				GcLog.note("grpc", "enter a console command first")
				_sync_log_text(true)
				return
			grpc_cmd_button.disabled = true
			grpc_cmd_button.text = "gRPC: Run command (waiting...)"
			KyberGrpc.run_command_async(cmd, func(res: Dictionary):
				grpc_cmd_button.disabled = false
				grpc_cmd_button.text = "gRPC: Run command"
				if res.get("ok", false):
					GcLog.note("grpc", "RunCommand(%s) -> ok" % cmd)
				else:
					GcLog.note("grpc", "RunCommand(%s) failed: %s" % [cmd, String(res.get("reason", ""))])
				_sync_log_text(true)))
		grpc_cmd_row.add_child(grpc_cmd_button)
		col.add_child(grpc_cmd_row)

	var support_row := HBoxContainer.new()
	support_row.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	var logs_button := Button.new()
	logs_button.text = "Open log folder"
	logs_button.tooltip_text = "Opens the folder that holds gc.log and Godot's own log."
	logs_button.pressed.connect(func():
		_sfx_confirm()
		DirAccess.make_dir_recursive_absolute(GcLog.LOG_DIR)
		OS.shell_open(ProjectSettings.globalize_path(GcLog.LOG_DIR)))
	support_row.add_child(logs_button)
	var diag_button := Button.new()
	diag_button.text = "Copy diagnostics"
	diag_button.tooltip_text = "Version, paths, and plugin status — paste this into a bug report."
	diag_button.pressed.connect(func():
		_sfx_confirm()
		if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
			DisplayServer.clipboard_set(_diagnostics_text())
		GcLog.note("gc", "diagnostics copied to the clipboard")
		_sync_log_text(true))
	support_row.add_child(diag_button)
	col.add_child(support_row)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	var clear_button := Button.new()
	clear_button.text = "Clear"
	clear_button.pressed.connect(func():
		GcLog.clear()
		_sync_log_text(true))
	row.add_child(clear_button)
	var close_button := Button.new()
	close_button.text = "Close"
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(_on_log_close_pressed)
	row.add_child(close_button)
	col.add_child(row)

	_log_modal = overlay
	overlay.set_meta("controller_cancel", _on_log_close_pressed)
	_sync_log_text(true)


func _sync_log_text(force := false) -> void:
	if _log_text == null:
		return
	var count := GcLog.entries().size()
	if not force and count == _log_shown_count:
		return
	_log_shown_count = count
	_log_text.text = GcLog.as_text()
	_log_text.scroll_vertical = _log_text.get_line_count()


func _diagnostics_text() -> String:
	var s := KyberPluginInstaller.status()
	var build := "not connected"
	if _kyber_link != null and _kyber_link.plugin_build != "":
		build = _kyber_link.plugin_build
	var lines := PackedStringArray([
		"Galactic Conquest %s" % GC_VERSION,
		"%s %s" % [OS.get_name(), OS.get_version()],
		"user dir: %s" % OS.get_user_data_dir(),
		"launcher: %s (%s)" % [String(s["launcher_path"]),
			"found" if bool(s["launcher_found"]) else "NOT found"],
		"KYBER running: %s" % ("yes" if bool(s["kyber_running"]) else "no"),
		"plugin packaged: %s" % ("yes" if bool(s["kbplugin_present"]) else "no"),
		"GC link: %s" % ("online" if (_kyber_link != null and _kyber_link.is_online()) else "offline"),
		"plugin build: %s (GC expects %s)" % [build, KyberLink.EXPECTED_PLUGIN_BUILD],
		"gc log: %s" % GcLog.log_path(),
		"godot log: user://logs/godot.log",
	])
	return "\n".join(lines)


func _on_log_close_pressed() -> void:
	if is_instance_valid(_log_modal):
		_log_modal.queue_free()
	_log_modal = null
	_log_text = null
	_log_shown_count = -1
	_grpc_cmd_edit = null


func _fullscreen_toggle_label() -> String:
	return "Fullscreen: On" if bool(DisplaySettings.load_saved()["fullscreen"]) else "Fullscreen: Off"


func _on_display_pressed() -> void:
	var saved := DisplaySettings.load_saved()
	var now_fullscreen := not bool(saved["fullscreen"])
	var size: Vector2i = saved["size"]
	if now_fullscreen and DisplayServer.get_name() != "headless" 			and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
		size = DisplayServer.window_get_size()
	DisplaySettings.save(size, now_fullscreen)
	if DisplayServer.get_name() != "headless":
		DisplaySettings.apply({"size": size, "fullscreen": now_fullscreen})
	if is_instance_valid(_display_toggle_button):
		_display_toggle_button.text = _fullscreen_toggle_label()


func _saved_faction_for(campaign_id: StringName) -> StringName:
	var factions := ContentLoader.campaign_def(campaign_id).factions
	var f := FactionSettings.load_saved()
	if f in factions:
		return f
	return factions[0] if not factions.is_empty() else Faction.REPUBLIC


func _campaign_factions() -> Array:
	var f := ContentLoader.campaign_def(state.campaign_id).factions
	return f if f.size() == 2 else [Faction.REPUBLIC, Faction.SEPARATIST]


func _build_campaign_wizard(col: VBoxContainer, allow_close: bool, on_close: Callable, on_start: Callable,
		on_host_online: Callable = Callable(), on_join_online: Callable = Callable()) -> void:
	if GcPrefs.offline_only():
		on_host_online = Callable()
		if not GcPrefs.relay_only():
			on_join_online = Callable()
	var pick := {"campaign": CampaignSettings.load_saved(), "faction": &"",
		"after_kyber": Callable(), "kyber_back": Callable()}
	var layer := _layer_ancestor(col)

	var add_spacer := func():
		var sp := Control.new()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(sp)

	var clear := func():
		_set_modal_width(col, 560.0)
		var window: Node = col
		while window != null and not window.has_meta("scan"):
			window = window.get_parent()
		if window != null:
			(window.get_meta("scan") as Callable).call()
		for c in col.get_children():
			c.queue_free()
		add_spacer.call()
		_focus_first_in.call_deferred(layer)

	var add_heading := func(text: String):
		var l := Label.new()
		l.text = text
		l.add_theme_color_override("font_color", Tokens.TEXT_DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)

	var add_faction_row := func(factions: Array, on_pick: Callable):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", int(Tokens.SPACE_3))
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		for f in factions:
			var slot := VBoxContainer.new()
			slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slot.alignment = BoxContainer.ALIGNMENT_CENTER
			if FACTION_INSIGNIA.has(f):
				slot.add_child(_insignia_rect(FACTION_INSIGNIA[f], 88.0))
			var b := Button.new()
			b.text = Faction.display_name(f)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(func(): on_pick.call(f))
			slot.add_child(b)
			row.add_child(slot)
		col.add_child(row)

	var add_nav := func(back: Callable, show_close := true):
		add_spacer.call()
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", int(Tokens.SPACE_2))
		if back.is_valid():
			var b := Button.new()
			b.text = "← Back"
			b.pressed.connect(func():
				_sfx_cancel()
				back.call())
			row.add_child(b)
		if allow_close and show_close:
			var x := Button.new()
			x.text = "Close"
			x.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			x.pressed.connect(func():
				_sfx_cancel()
				on_close.call())
			row.add_child(x)
		if row.get_child_count() > 0:
			col.add_child(row)
		if is_instance_valid(layer):
			if back.is_valid():
				layer.set_meta("controller_cancel", func():
					_sfx_cancel()
					back.call())
			elif allow_close:
				layer.set_meta("controller_cancel", func():
					_sfx_cancel()
					on_close.call())
			else:
				layer.set_meta("controller_cancel", Callable())

	var step := {}

	step["menu"] = func():
		clear.call()
		var t := Label.new()
		t.text = "GALACTIC CONQUEST"
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.add_theme_color_override("font_color", Tokens.TEXT)
		t.add_theme_font_override("font", Tokens.FONT_TRAJAN)
		t.add_theme_font_size_override("font_size", Tokens.FONT_SIZE_TITLE)
		col.add_child(t)
		var new_b := Button.new()
		new_b.text = "New Game"
		new_b.pressed.connect(func():
			_sfx_confirm()
			step["campaign"].call())
		col.add_child(new_b)
		var load_b := Button.new()
		load_b.text = "Load Game"
		load_b.pressed.connect(func():
			_sfx_confirm()
			_on_saves_pressed())
		col.add_child(load_b)
		var online := HBoxContainer.new()
		online.add_theme_constant_override("separation", int(Tokens.SPACE_2))
		if on_join_online.is_valid():
			var join_b := Button.new()
			join_b.text = "Join Online Game"
			join_b.tooltip_text = "Enter a code someone hosting a game gave you — they've already picked the campaign."
			join_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			join_b.pressed.connect(func():
				_sfx_confirm()
				step["join_code"].call())
			online.add_child(join_b)
		var watch_b := Button.new()
		watch_b.text = "Watch a Game"
		watch_b.tooltip_text = "Follow someone else's war with their spectator code."
		watch_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		watch_b.pressed.connect(func():
			_sfx_confirm()
			_open_watch_modal())
		online.add_child(watch_b)
		col.add_child(online)
		var settings_b := Button.new()
		settings_b.text = "Settings"
		settings_b.pressed.connect(func():
			_sfx_confirm()
			_open_settings())
		col.add_child(settings_b)
		var version_label := Label.new()
		version_label.text = ("v%s · Offline edition" if GcPrefs.offline_only() else "v%s") % GC_VERSION
		version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		version_label.add_theme_color_override("font_color", Tokens.TEXT_DIM)
		version_label.add_theme_font_size_override("font_size", Tokens.FONT_SIZE_SMALL)
		col.add_child(version_label)
		add_nav.call(Callable())

	step["kyber"] = func():
		if _kyber_link != null and _kyber_link.is_online():
			pick["after_kyber"].call()
			return
		clear.call()
		_set_modal_width(col, 760.0)
		var cli := _host_cli()
		var want_cli := OS.get_name() == "Windows" and (cli.is_empty()
			or (cli == KyberHost.managed_cli() and KyberHost.cli_outdated(cli)))
		var can_host := not cli.is_empty()
		col.add_child(_wizard_header("KYBER SETUP"))
		var inset := MarginContainer.new()
		inset.add_theme_constant_override("margin_left", 80)
		inset.add_theme_constant_override("margin_right", 80)
		inset.add_child(_wizard_text(
			"GALACTIC CONQUEST takes control of your KYBER server to launch matches, read results, and "
			+ "modify AI behavior based on your campaign. Once a KYBER server is started, GALACTIC "
			+ "CONQUEST will take care of the rest. Please use either Battlefront+ or Instant Online "
			+ "Improvements to improve AI bot behavior in matches."))
		col.add_child(inset)
		var downloads := HBoxContainer.new()
		downloads.alignment = BoxContainer.ALIGNMENT_CENTER
		downloads.add_theme_constant_override("separation", int(Tokens.SPACE_2))
		var download_label := Label.new()
		download_label.text = "Download:"
		download_label.add_theme_color_override("font_color", Tokens.TEXT_DIM)
		downloads.add_child(download_label)
		for link in [["KYBER.gg", "https://kyber.gg"],
				["Battlefront+", "https://www.nexusmods.com/starwarsbattlefront22017/mods/7592"],
				["IOI mod", KyberModCheck.IOI_NEXUS_URL]]:
			var download := Button.new()
			download.text = String(link[0])
			download.pressed.connect(func():
				_sfx_move()
				OS.shell_open(String(link[1])))
			downloads.add_child(download)
		col.add_child(downloads)
		col.add_child(HSeparator.new())
		var status := Label.new()
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status.add_theme_color_override("font_color", Tokens.WARNING)
		if can_host:
			_add_wizard_host(col, status, cli, pick)
		else:
			var launch_only := _primary_button("LAUNCH KYBER WITH GC PLUGIN")
			launch_only.pressed.connect(func():
				_wizard_launch_kyber(status, launch_only, pick["after_kyber"]))
			col.add_child(launch_only)
			_focus_if_valid.call_deferred(launch_only)
		col.add_child(status)
		if want_cli:
			status.text = "Downloading KYBER's server tool (13 MB)…"
			_cli_status = status
			var fetch := func():
				_cli_fetching = true
				var got: Dictionary = await KyberHost.fetch_cli(self)
				_cli_fetching = false
				GcLog.note("kyber", "server tool download: %s" % ("ok" if got["ok"] else got["reason"]))
				if is_instance_valid(_cli_status) and _cli_status.is_inside_tree() \
						and not _cli_status.is_queued_for_deletion():
					if bool(got["ok"]):
						step["kyber"].call()
					else:
						_cli_status.text = "%s Check your connection, then go Back and try again." % got["reason"]
			if not _cli_fetching:
				fetch.call()
		var nav := HBoxContainer.new()
		nav.alignment = BoxContainer.ALIGNMENT_CENTER
		nav.add_theme_constant_override("separation", int(Tokens.SPACE_2))
		var back_b := Button.new()
		back_b.text = "← Back"
		back_b.pressed.connect(func():
			_sfx_cancel()
			pick["kyber_back"].call())
		nav.add_child(back_b)
		var close_b := Button.new()
		close_b.text = "Close"
		close_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		close_b.pressed.connect(func():
			_sfx_cancel()
			if allow_close:
				on_close.call()
			else:
				step["menu"].call())
		nav.add_child(close_b)
		var more_b := Button.new()
		more_b.text = "More…"
		more_b.pressed.connect(func():
			_sfx_move()
			_show_kyber_more(status, more_b, can_host, pick["after_kyber"]))
		nav.add_child(more_b)
		col.add_child(nav)
		add_spacer.call()

	step["campaign"] = func():
		clear.call()
		_set_modal_width(col, 800.0)
		_drop_focus_unless_gamepad.call_deferred()
		col.add_child(_wizard_header("CHOOSE A CAMPAIGN"))
		var eras := HBoxContainer.new()
		eras.add_theme_constant_override("separation", int(Tokens.SPACE_3))
		for cd in ContentLoader.load_campaigns():
			if cd.cross_era:
				continue
			var slot := _wizard_card(eras)
			slot.add_child(_insignia_rect(_split_insignia(cd.factions[0], cd.factions[1]), 150.0))
			var b := Button.new()
			b.text = cd.display_name
			b.tooltip_text = "%s vs %s" % [
				Faction.display_name(cd.factions[0]), Faction.display_name(cd.factions[1])]
			b.pressed.connect(func():
				_sfx_confirm()
				pick["campaign"] = cd.id
				step["players"].call())
			slot.add_child(b)
		col.add_child(eras)
		_equalise_cards.call_deferred(eras, col)
		if allow_close:
			col.add_child(HSeparator.new())
			var others := HBoxContainer.new()
			others.add_theme_constant_override("separation", int(Tokens.SPACE_3))
			var load_btn := Button.new()
			load_btn.text = "Load Saved Game"
			load_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			load_btn.pressed.connect(func():
				_sfx_confirm()
				_on_saves_pressed())
			others.add_child(load_btn)
			if on_join_online.is_valid():
				var join_btn := Button.new()
				join_btn.text = "Join Online Game"
				join_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				join_btn.tooltip_text = "Enter a code someone hosting a game gave you — they've already picked the campaign."
				join_btn.pressed.connect(func():
					_sfx_confirm()
					step["join_code"].call())
				others.add_child(join_btn)
			col.add_child(others)
		add_nav.call(step["menu"] if not allow_close else Callable())

	step["join_code"] = func():
		clear.call()
		add_heading.call("Enter the join code (or host IP):")
		var code_row := HBoxContainer.new()
		code_row.alignment = BoxContainer.ALIGNMENT_CENTER
		code_row.add_theme_constant_override("separation", int(Tokens.SPACE_2))
		var code_edit := LineEdit.new()
		code_edit.placeholder_text = "Join code or IP"
		code_edit.max_length = 25
		code_edit.custom_minimum_size = Vector2(210.0, 0.0)
		code_edit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		code_row.add_child(code_edit)
		var paste_btn := Button.new()
		paste_btn.text = "Paste"
		paste_btn.tooltip_text = "Paste the code or IP from your clipboard"
		paste_btn.pressed.connect(func():
			_sfx_move()
			code_edit.text = DisplayServer.clipboard_get()
			code_edit.grab_focus())
		code_row.add_child(paste_btn)
		col.add_child(code_row)
		var status := Label.new()
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status.add_theme_color_override("font_color", Tokens.TEXT_DIM)
		col.add_child(status)
		var connect_btn := Button.new()
		connect_btn.text = "Connect"
		connect_btn.pressed.connect(func():
			var room := GcRelay.normalise_code(code_edit.text)
			if room != "":
				_sfx_confirm()
				on_join_online.call(RELAY_PREFIX + room, 0)
				return
			if GcPrefs.relay_only():
				_sfx_cancel()
				status.text = "Enter the 8-letter online code."
				return
			var decoded := JoinCode.decode(code_edit.text)
			if not bool(decoded.get("ok", false)):
				decoded = JoinCode.parse_ip_port(code_edit.text, GcNet.DEFAULT_PORT)
			if not bool(decoded.get("ok", false)):
				_sfx_cancel()
				status.text = "That code or IP doesn't look right — check it and try again."
				return
			_sfx_confirm()
			on_join_online.call(String(decoded["ip"]), int(decoded["port"])))
		col.add_child(connect_btn)
		add_nav.call(step["menu"] if not allow_close else step["campaign"])

	step["players"] = func():
		clear.call()
		_next_capture_all = false
		var cd := ContentLoader.campaign_def(pick["campaign"])
		col.add_child(_wizard_header(cd.display_name.to_upper()))
		_set_modal_width(col, 800.0)
		var modes := HBoxContainer.new()
		modes.add_theme_constant_override("separation", int(Tokens.SPACE_3))
		var add_mode := func(blurb_text: String, label: String, tip: String, on_press: Callable):
			var slot := _wizard_card(modes)
			var blurb := Label.new()
			blurb.text = blurb_text
			blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			blurb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			blurb.custom_minimum_size = Vector2(200.0, 60.0)
			blurb.add_theme_color_override("font_color", Tokens.TEXT_DIM)
			slot.add_child(blurb)
			var btn := Button.new()
			btn.text = label
			btn.tooltip_text = tip
			btn.pressed.connect(func():
				_sfx_confirm()
				on_press.call())
			slot.add_child(btn)
		add_mode.call("1 Player or online co-op with one commander against AI", "1 Player", "",
			func(): step["faction"].call())
		if GcPrefs.hotseat_enabled():
			add_mode.call("Both sides played by hand, one at a time.", "2 Players (hotseat)",
				"Both sides are played by hand, one at a time — hand the mouse and keyboard back and forth each turn. Perfectly even: no AI, no starting bonus.",
				func():
					if GcPrefs.offline_mode():
						pick["faction"] = cd.factions[0]
						pick["level"] = Difficulty.DEFAULT
						pick["two_player"] = true
						step["map"].call()
					else:
						on_start.call(cd.id, cd.factions[0], Difficulty.DEFAULT, true))
		if on_host_online.is_valid() and not cd.offline_only:
			add_mode.call("Multiplayer campaign against another human commander.", "Online Versus",
				"Play with someone over the internet — you'll get a code to send them. Perfectly even: no AI, no starting bonus.",
				func(): step["host_faction"].call())
		col.add_child(modes)
		_equalise_cards.call_deferred(modes)
		add_nav.call(step["campaign"])

	step["host_faction"] = func():
		clear.call()
		var cd := ContentLoader.campaign_def(pick["campaign"])
		col.add_child(_wizard_header(cd.display_name.to_upper()))
		add_heading.call("Choose your Faction (your opponent joins as the other side):")
		add_faction_row.call(cd.factions, func(f: StringName):
			_sfx_confirm()
			pick["after_kyber"] = func(): on_host_online.call(cd.id, f)
			pick["kyber_back"] = func(): step["host_faction"].call()
			step["kyber"].call())
		add_nav.call(step["players"], false)

	step["faction"] = func():
		clear.call()
		var cd := ContentLoader.campaign_def(pick["campaign"])
		col.add_child(_wizard_header(cd.display_name.to_upper()))
		add_heading.call("Choose your Faction:")
		add_faction_row.call(cd.factions, func(f: StringName):
			_sfx_confirm()
			pick["faction"] = f
			step["difficulty"].call())
		add_nav.call(step["players"])

	step["difficulty"] = func():
		clear.call()
		var diff_title := Label.new()
		diff_title.text = "DIFFICULTY"
		diff_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		diff_title.add_theme_color_override("font_color", Tokens.TEXT)
		diff_title.add_theme_font_override("font", Tokens.FONT_BOLD)
		diff_title.add_theme_font_size_override("font_size", Tokens.FONT_SIZE_TITLE)
		col.add_child(diff_title)
		_set_modal_width(col, 800.0)
		var levels := HBoxContainer.new()
		levels.add_theme_constant_override("separation", int(Tokens.SPACE_3))
		var normal_button: Array[Button] = []
		for level in Difficulty.ALL:
			var slot := _wizard_card(levels)
			var blurb := Label.new()
			blurb.text = Difficulty.blurb(level)
			blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			blurb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			blurb.custom_minimum_size = Vector2(200.0, 60.0)
			blurb.add_theme_color_override("font_color", Tokens.TEXT_DIM)
			slot.add_child(blurb)
			var b := Button.new()
			b.text = Difficulty.display_name(level)
			if level == Difficulty.NORMAL:
				normal_button.append(b)
			b.pressed.connect(func():
				_sfx_confirm()
				if GcPrefs.offline_only() or bool(pick.get("offline", false)):
					pick["level"] = level
					pick["two_player"] = false
					step["map"].call()
					return
				pick["after_kyber"] = func():
					GcPrefs.set_offline_mode(false)
					on_start.call(pick["campaign"], pick["faction"], level, false)
				pick["kyber_back"] = func(): step["difficulty"].call()
				step["kyber"].call())
			slot.add_child(b)
		col.add_child(levels)
		_equalise_cards.call_deferred(levels)
		(func():
			if not normal_button.is_empty() and is_instance_valid(normal_button[0]):
				normal_button[0].grab_focus()).call_deferred()
		var options := HBoxContainer.new()
		options.add_theme_constant_override("separation", int(Tokens.SPACE_3))
		var add_option := func(text: String, tip: String, on: bool, on_toggled: Callable):
			var slot := _wizard_card(options)
			slot.alignment = BoxContainer.ALIGNMENT_CENTER
			var check := CheckBox.new()
			check.text = text
			check.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			check.add_theme_color_override("font_color", Tokens.TEXT_DIM)
			check.add_theme_color_override("font_hover_color", Tokens.TEXT)
			check.add_theme_color_override("font_focus_color", Tokens.TEXT)
			check.add_theme_color_override("font_pressed_color", Tokens.WARNING)
			check.add_theme_color_override("font_hover_pressed_color", Tokens.WARNING)
			check.add_theme_icon_override("unchecked", _checkbox_icon(false))
			check.add_theme_icon_override("unchecked_disabled", _checkbox_icon(false))
			check.add_theme_icon_override("checked", _checkbox_icon(true))
			check.add_theme_icon_override("checked_disabled", _checkbox_icon(true))
			check.add_theme_constant_override("h_separation", 8)
			_stabilize_checkbox(check)
			_highlight_when_checked(check)
			check.tooltip_text = tip
			check.button_pressed = on
			check.toggled.connect(on_toggled)
			slot.add_child(check)
		if not GcPrefs.offline_only():
			add_option.call("Offline mode — Use Instant Action Overhaul mod",
				"Each battle shows the settings to recreate in Arcade / Instant Action; you report the winner by hand.",
				bool(pick.get("offline", false)), func(on: bool): pick["offline"] = on)
		var win_slot := _wizard_card(options)
		win_slot.alignment = BoxContainer.ALIGNMENT_CENTER
		var win_label := Label.new()
		win_label.text = "Win condition"
		win_label.add_theme_color_override("font_color", Tokens.TEXT_DIM)
		win_slot.add_child(win_label)
		var win_pick := OptionButton.new()
		win_pick.add_item("Capture home planet")
		win_pick.add_item("Capture every planet")
		win_pick.selected = 1 if _next_capture_all else 0
		win_pick.tooltip_text = "Win the campaign by capturing every planet on the map. Otherwise, win by capturing the enemy home planet."
		win_pick.item_selected.connect(func(i: int):
			_sfx_move()
			_next_capture_all = i == 1)
		win_slot.add_child(win_pick)
		col.add_child(options)
		_equalise_cards.call_deferred(options)
		add_nav.call(step["faction"])

	step["map"] = func():
		clear.call()
		_set_modal_width(col, 800.0)
		_drop_focus_unless_gamepad.call_deferred()
		col.add_child(_wizard_header("WHICH CAMPAIGN MAP?"))
		var cd := ContentLoader.campaign_def(pick["campaign"])
		var maps := HBoxContainer.new()
		maps.add_theme_constant_override("separation", int(Tokens.SPACE_3))
		for choice in [["Standard", "Only faction specific maps", cd.id],
				["Galactic War", "Cross-era maps", StringName("cross_" + String(cd.id))]]:
			var slot := _wizard_card(maps)
			slot.add_child(_mini_map(choice[2]))
			var b := Button.new()
			b.text = choice[0]
			var chosen: StringName = choice[2]
			b.pressed.connect(func():
				_sfx_confirm()
				GcPrefs.set_offline_mode(true)
				on_start.call(chosen, pick["faction"], pick["level"], pick["two_player"]))
			slot.add_child(b)
			var blurb := Label.new()
			blurb.text = choice[1]
			blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			blurb.add_theme_color_override("font_color", Tokens.TEXT_DIM)
			slot.add_child(blurb)
		col.add_child(maps)
		_equalise_cards.call_deferred(maps)
		var iao := RichTextLabel.new()
		iao.bbcode_enabled = true
		iao.fit_content = true
		iao.scroll_active = false
		iao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		iao.add_theme_color_override("default_color", Tokens.TEXT_DIM)
		iao.text = "[center]Offline mode requires Instant Action Overhaul V2 mod. [url=%s]Download here.[/url][/center]" % IAO_URL
		iao.meta_clicked.connect(func(meta: Variant): OS.shell_open(String(meta)))
		col.add_child(iao)
		add_nav.call(step["players"] if pick["two_player"] else step["difficulty"])

	(step["campaign"] if allow_close else step["menu"]).call()


func _show_launch_splash() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var overlay := Control.new()
	overlay.name = "LaunchSplash"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var logo := TextureRect.new()
	logo.texture = SPLASH_LOGO
	logo.set_anchors_preset(Control.PRESET_FULL_RECT)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_SCALE
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SPLASH_WIPE_SHADER
	mat.set_shader_parameter("logo_texture", SPLASH_LOGO)
	mat.set_shader_parameter("logo_size", SPLASH_LOGO.get_size())
	mat.set_shader_parameter("wipe", -0.2)
	mat.set_shader_parameter("exit", -0.2)
	logo.material = mat
	overlay.add_child(logo)

	var fit_viewport := func():
		mat.set_shader_parameter("screen_size", get_viewport_rect().size)
	fit_viewport.call()
	get_viewport().size_changed.connect(fit_viewport)
	overlay.tree_exiting.connect(func():
		if get_viewport().size_changed.is_connected(fit_viewport):
			get_viewport().size_changed.disconnect(fit_viewport))

	overlay.set_meta("controller_cancel", Callable())
	overlay.tree_exiting.connect(func(): _pop_ui_layer(overlay))
	_push_ui_layer(overlay, Callable())

	var tw := create_tween()
	tw.tween_method(_splash_set_wipe.bind(mat), -0.2, 1.2, SPLASH_WIPE_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(SPLASH_HOLD_TIME)
	tw.tween_method(_splash_set_exit.bind(mat), -0.2, 1.2, SPLASH_WIPE_OUT_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(overlay.queue_free)


func _splash_set_wipe(value: float, mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("wipe", value)


func _splash_set_exit(value: float, mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("exit", value)


func _add_wizard_host(col: VBoxContainer, status: Label, cli: String, pick: Dictionary) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	col.add_child(box)
	box.add_child(_wizard_header("HOST A SERVER"))
	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	form.custom_minimum_size.x = 380.0
	form.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", int(Tokens.SPACE_3))
	for text in ["Galactic Conquest:", "Server type:", "Password:"]:
		var label := Label.new()
		label.text = text
		label.add_theme_color_override("font_color", Tokens.TEXT_DIM)
		grid.add_child(label)
	var server_name := LineEdit.new()
	server_name.custom_minimum_size.x = 220.0
	server_name.max_length = KyberHost.SERVER_NAME_MAX - KyberHost.SERVER_PREFIX.length()
	server_name.placeholder_text = "Required"
	server_name.tooltip_text = "Your server's name. It always starts with Galactic Conquest:"
	server_name.text = GcPrefs.host_name()
	grid.add_child(server_name)
	var preset := OptionButton.new()
	preset.add_item("Battlefront+")
	preset.add_item("IOI")
	preset.selected = 1 if KyberHost.usable_preset(GcPrefs.host_preset(),
		KyberHost.mods_dir()) == KyberHost.PRESET_IOI else 0
	preset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(preset)
	var password := LineEdit.new()
	password.custom_minimum_size.x = 180.0
	password.max_length = KyberHost.PASSWORD_MAX
	password.text = KyberHost.session_password()
	password.placeholder_text = "No password"
	password.tooltip_text = "Server password. Leave blank and your friend joins in one click. With a password, they join from KYBER's server browser."
	grid.add_child(password)
	form.add_child(grid)
	var boxes := _add_mod_boxes(form)
	box.add_child(form)
	var gap := Control.new()
	gap.custom_minimum_size.y = Tokens.SPACE_2
	box.add_child(gap)
	var host_b := _primary_button("START GALACTIC CONQUEST SERVER")
	host_b.pressed.connect(func():
		_sfx_confirm()
		var which := KyberHost.PRESET_IOI if preset.selected == 1 else KyberHost.PRESET_BF_PLUS
		GcPrefs.set_host_preset(which)
		GcPrefs.set_host_name(server_name.text)
		KyberHost.set_session_password(password.text)
		var extras := _chosen_mods(boxes)
		GcPrefs.set_host_extra_mods(extras)
		var res := KyberHost.start(cli, which, extras, password.text, server_name.text)
		GcLog.note("kyber", "host from GC: %s" % res.get("reason", ""))
		status.text = String(res.get("reason", "Couldn't start the server."))
		if not bool(res.get("ok", false)):
			return
		GcPrefs.set_server_hosted(true)
		host_b.disabled = true
		var mid_campaign := bool(pick.get("mid_campaign", false))
		var up: bool = await _await_server(status, res, mid_campaign)
		if up:
			status.text = "Server started. Launching Galactic Conquest Campaign."
			await get_tree().create_timer(2.5).timeout
			KyberPluginInstaller.open_launcher(mid_campaign)
			if is_instance_valid(status) and not status.is_queued_for_deletion():
				pick["after_kyber"].call()
		elif is_instance_valid(host_b):
			host_b.disabled = false)
	box.add_child(host_b)
	_focus_if_valid.call_deferred(host_b)


func _show_kyber_more(status: Label, more_b: Button, can_host: bool, after: Callable) -> void:
	var shell := _modal_overlay("More", Vector2(440, 320), false, false, true)
	var overlay: Control = shell["overlay"]
	var col: VBoxContainer = shell["body"]
	if can_host:
		var launcher := Button.new()
		launcher.text = "Use the KYBER Launcher instead"
		launcher.pressed.connect(func():
			overlay.queue_free()
			_wizard_launch_kyber(status, more_b, after))
		col.add_child(launcher)
	var skip := Button.new()
	skip.text = "Continue without launching"
	skip.pressed.connect(func():
		_sfx_confirm()
		GcPrefs.set_server_hosted(false)
		overlay.queue_free()
		after.call())
	col.add_child(skip)
	var close := Button.new()
	close.text = "Close"
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func():
		_sfx_cancel()
		overlay.queue_free())
	col.add_child(close)
	_focus_first_in.call_deferred(overlay)


func _host_cli() -> String:
	var cli := GcPrefs.kyber_cli_path()
	return cli if FileAccess.file_exists(cli) else KyberHost.detect_cli()


func _reset_invite() -> void:
	_invite_wanted = true
	_invite_sent_key = ""
	_invite_wait_s = INVITE_POLL_S


func _invite_tick(delta: float) -> void:
	_update_server_line()
	_invite_wait_s -= delta
	if _invite_wait_s > 0.0:
		return
	_invite_wait_s = INVITE_POLL_S
	var invite := KyberHost.poll_invite()
	if invite.is_empty() or (_gc_net != null and _gc_net.role == GcNet.Role.CLIENT):
		return
	_server_details = invite
	if not _invite_wanted or _gc_net == null:
		return
	var key := "%s|%s|%s" % [invite["id"], invite["password"], invite["name"]]
	if key != _invite_sent_key and _gc_net.host_send_invite(invite):
		_invite_sent_key = key
		GcLog.note("net", "sent the joiner the KYBER server's details")


func _update_server_line() -> void:
	var failed := KyberHost.registration_failed()
	var alone := _gc_net != null and not _gc_net.peer_connected and not _online_code.is_empty()
	var show := failed or alone or (_gc_net != null and not _server_details.is_empty())
	if _server_line == null:
		if not show:
			return
		_server_line = Label.new()
		_server_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_server_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(_server_line)
	_server_line.visible = show
	if not show:
		return
	var lines := PackedStringArray()
	if alone:
		lines.append("The other player left.   Join code: %s" % _online_code)
	if failed:
		lines.append("KYBER hasn't listed your server. Restart it; if this repeats, try another name (profanity is refused).")
	elif not _server_details.is_empty():
		var secret := String(_server_details.get("password", ""))
		lines.append("KYBER server: %s   %s" % [_server_details.get("name", ""),
			"No password" if secret.is_empty() else "Password: %s" % secret])
	if not failed and not _join_status.is_empty():
		lines.append(_join_status)
	_server_line.add_theme_color_override("font_color", Tokens.WARNING if failed or alone else Tokens.TEXT_DIM)
	_server_line.text = "\n".join(lines)
	_server_line.position = Vector2(0.0, TOP_BAR_HEIGHT + Tokens.SPACE_2)
	_server_line.size = Vector2(get_viewport_rect().size.x, 0.0)


func _on_gc_net_server_invite(raw: Dictionary) -> void:
	var invite := KyberHost.clean_invite(raw)
	if invite.is_empty():
		return
	_server_details = invite
	if String(invite["id"]).is_empty() or String(invite["id"]) == _joined_server_id \
			or OS.get_name() != "Windows":
		return
	_joined_server_id = String(invite["id"])
	_start_join()


func _start_join() -> void:
	var res := KyberHost.join(_server_details)
	_kyber_join = res.get("join")
	_join_wait_s = 0.0
	_join_status = String(res["reason"])
	GcLog.note("kyber", "join the host's server: %s" % _join_status.get_slice(" Find ", 0))
	_notice = _join_status
	_refresh()


func _join_tick(delta: float) -> void:
	if _kyber_join == null:
		return
	_join_wait_s -= delta
	if _join_wait_s > 0.0:
		return
	_join_wait_s = 3.0
	var action := _kyber_join.tick(Time.get_ticks_msec() / 1000.0)
	match action:
		"open":
			_join_status = "Opening KYBER. Sign in if it asks; GC joins once it has loaded."
		"send":
			_join_status = "Asking KYBER to join (try %d of %d)." % [_kyber_join.sends, KyberJoin.MAX_SENDS]
		"resend":
			_join_status = "KYBER didn't start the game. Asking again (try %d of %d)." % [_kyber_join.sends, KyberJoin.MAX_SENDS]
		"heard":
			_join_status = "KYBER got the request. Finish any sign-in, update or download it asks for."
		"stuck":
			_join_status = "Couldn't close KYBER. End kyber_launcher.exe in Task Manager; GC will try again."
		"failed":
			_join_status = "Windows refused to open KYBER. Open it yourself. " + KyberHost.by_hand(_server_details)
		"done":
			_join_status = "KYBER is starting Battlefront II."
		"give_up":
			_join_status = "KYBER didn't start the game. " + KyberHost.by_hand(_server_details)
	if action != "wait":
		GcLog.note("kyber", "join: %s, send %d" % [action, _kyber_join.sends])


func _restart_server() -> void:
	var cli := _host_cli()
	if cli.is_empty():
		return
	var shell := _modal_overlay("", Vector2(560, 640), false, false, true)
	var overlay: Control = shell["overlay"]
	var col: VBoxContainer = shell["body"]
	var status := Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_color_override("font_color", Tokens.WARNING)
	var pick := {"mid_campaign": true, "after_kyber": func():
		if is_instance_valid(overlay):
			overlay.queue_free()
		_refresh()
		if state != null and state.has_pending_battle():
			_send_battle()}
	_add_wizard_host(col, status, cli, pick)
	col.add_child(status)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cancel.pressed.connect(func():
		_sfx_cancel()
		overlay.queue_free())
	col.add_child(cancel)


func _restart_headline(line: String) -> String:
	if _restarting and _restart_status != null and _restart_status.text != "":
		return "[color=#%s]%s[/color]" % [Tokens.WARNING.to_html(false), _restart_status.text]
	return line


func _wizard_header(text: String) -> Label:
	var head := Label.new()
	head.text = text
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_color_override("font_color", Tokens.TEXT)
	head.add_theme_font_override("font", Tokens.FONT_BOLD)
	head.add_theme_font_size_override("font_size", Tokens.FONT_SIZE_TITLE)
	return head


func _primary_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(380, 60)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_override("font", Tokens.FONT_BOLD)
	button.add_theme_font_size_override("font_size", 18)
	for state_name in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color",
			"font_hover_pressed_color"]:
		button.add_theme_color_override(state_name, Tokens.VOID)
	for look in [["normal", Tokens.WARNING], ["hover", Tokens.WARNING.lightened(0.15)],
			["pressed", Tokens.WARNING.darkened(0.15)], ["disabled", Tokens.WARNING.darkened(0.45)],
			["focus", Color.TRANSPARENT]]:
		var box := StyleBoxFlat.new()
		box.bg_color = look[1]
		box.set_corner_radius_all(30)
		box.content_margin_left = Tokens.SPACE_4
		box.content_margin_right = Tokens.SPACE_4
		if look[0] == "focus":
			box.draw_center = false
			box.border_color = Tokens.TEXT
			box.set_border_width_all(2)
		button.add_theme_stylebox_override(String(look[0]), box)
	return button


func _equalise_cards(row: HBoxContainer, window_col: VBoxContainer = null) -> void:
	if not is_instance_valid(row):
		return
	var widest := 0.0
	for c: Control in row.get_children():
		c.custom_minimum_size.x = 0.0
		widest = maxf(widest, c.get_combined_minimum_size().x)
	for c: Control in row.get_children():
		c.custom_minimum_size.x = widest
		c.size_flags_stretch_ratio = 1.0
	if window_col != null and is_instance_valid(window_col):
		var gaps := float(row.get_theme_constant("separation")) * float(maxi(row.get_child_count() - 1, 0))
		_set_modal_width(window_col, maxf(800.0, widest * float(row.get_child_count()) + gaps + Tokens.SPACE_4 * 2.0 + 24.0))


func _wizard_card(row: HBoxContainer) -> VBoxContainer:
	var frame := StyleBoxFlat.new()
	frame.draw_center = false
	frame.border_color = Tokens.SURFACE_EDGE
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(10)
	frame.set_content_margin_all(Tokens.SPACE_3)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", frame)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var slot := VBoxContainer.new()
	slot.add_theme_constant_override("separation", int(Tokens.SPACE_3))
	panel.add_child(slot)
	row.add_child(panel)
	return slot


func _mini_map(campaign_id: StringName) -> Control:
	var map := ContentLoader.new_campaign(campaign_id, Faction.REPUBLIC, 1, Difficulty.DEFAULT, false)
	var layouts := {&"clone_wars": GALAXY_LAYOUT, &"galactic_civil_war": GCW_LAYOUT, &"sequel_era": SEQUEL_LAYOUT}
	var view := MINI_MAP.new()
	for p: Planet in map.planets.values():
		var at: Vector2 = layouts[campaign_id].get(p.id, Vector2.ZERO) if layouts.has(campaign_id) \
			else CampaignDef.layout_from_position(p.position)
		view.points[p.id] = at * MAP_SPREAD
		if p.capturable:
			view.worlds[p.id] = true
		for other in p.connections:
			view.links.append([p.id, other])
	view.custom_minimum_size = Vector2(300.0, 170.0)
	return view


func _insignia_rect(texture: Texture2D, side: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = Vector2(side, side)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var mat := ShaderMaterial.new()
	mat.shader = INSIGNIA_RECOLOR_SHADER
	mat.set_shader_parameter("tint", Color(1.0, 1.0, 1.0, 1.0))
	mat.set_shader_parameter("use_luminance_mask", true)
	icon.material = mat
	return icon


func _split_insignia(left: StringName, right: StringName) -> Texture2D:
	const SIDE := 256
	const GAP := 3
	var out := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for half in 2:
		var art: Image = (FACTION_INSIGNIA[left if half == 0 else right] as Texture2D).get_image()
		if art.is_compressed():
			art.decompress()
		art.convert(Image.FORMAT_RGBA8)
		var faction := left if half == 0 else right
		if faction == Faction.REBELLION or faction == Faction.RESISTANCE:
			for y in art.get_height():
				for x in art.get_width():
					art.set_pixel(x, y, Color(0.0, 0.0, 0.0, art.get_pixel(x, y).a))
		var fit := float(SIDE) / maxi(art.get_width(), art.get_height())
		art.resize(int(art.get_width() * fit), int(art.get_height() * fit), Image.INTERPOLATE_LANCZOS)
		var canvas := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
		canvas.blit_rect(art, Rect2i(Vector2i.ZERO, art.get_size()), (Vector2i(SIDE, SIDE) - art.get_size()) / 2)
		var from := 0 if half == 0 else SIDE / 2 + GAP
		out.blit_rect(canvas, Rect2i(from, 0, SIDE / 2 - GAP, SIDE), Vector2i(from, 0))
	return ImageTexture.create_from_image(out)


func _wizard_text(bbcode: String) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("default_color", Tokens.TEXT_DIM)
	label.add_theme_font_override("normal_font", Tokens.FONT_BOOK)
	label.add_theme_font_override("bold_font", Tokens.FONT_BOLD)
	label.add_theme_font_size_override("normal_font_size", Tokens.FONT_SIZE_BASE)
	label.add_theme_font_size_override("bold_font_size", Tokens.FONT_SIZE_BASE)
	label.text = "[center]%s[/center]" % bbcode
	return label


func _set_modal_width(body: VBoxContainer, width: float) -> void:
	body.set_meta("width", width)
	body.custom_minimum_size.x = width - Tokens.SPACE_4 * 2.0


func _add_mod_boxes(col: VBoxContainer) -> Array[CheckBox]:
	var boxes: Array[CheckBox] = []
	var choices := KyberHost.extra_choices(KyberHost.mods_dir())
	if choices.is_empty():
		return boxes
	var head := Button.new()
	col.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var full_height := minf(choices.size(), 5.0) * 40.0
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	col.add_child(scroll)
	scroll.visible = false
	var chosen := GcPrefs.host_extra_mods()
	for mod_name in choices:
		var box := CheckBox.new()
		box.text = mod_name.trim_suffix(".fbmod")
		box.set_meta("mod", mod_name)
		box.button_pressed = chosen.has(mod_name)
		box.clip_text = true
		box.tooltip_text = box.text
		list.add_child(box)
		boxes.append(box)
	var open := {"on": false, "tween": null}
	var relabel := func():
		var ticked := _chosen_mods(boxes).size()
		head.text = "Additional mods%s  %s" % [" (%d selected)" % ticked if ticked > 0 else "",
			"▴" if open["on"] else "▾"]
	for box in boxes:
		box.toggled.connect(func(_on: bool): relabel.call())
	head.pressed.connect(func():
		_sfx_move()
		open["on"] = not open["on"]
		relabel.call()
		if open["tween"] != null:
			(open["tween"] as Tween).kill()
		if open["on"] and not scroll.visible:
			scroll.custom_minimum_size.y = 0.0
			scroll.visible = true
		var tween := scroll.create_tween()
		tween.tween_property(scroll, "custom_minimum_size:y", full_height if open["on"] else 0.0, 0.25) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if not open["on"]:
			tween.tween_callback(scroll.hide)
		open["tween"] = tween)
	relabel.call()
	return boxes


func _chosen_mods(boxes: Array[CheckBox]) -> PackedStringArray:
	var out := PackedStringArray()
	for box in boxes:
		if box.button_pressed:
			out.append(String(box.get_meta("mod")))
	return out


func _bring_gc_to_front() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED:
		return
	DisplayServer.window_move_to_foreground()


func _await_server(status: Label, started: Dictionary, let_game_focus: bool = false) -> bool:
	_link_wanted = true
	var keeper_stop := "" if let_game_focus else WindowKeeper.start()
	var up := await _await_server_inner(status, started, let_game_focus)
	WindowKeeper.stop(keeper_stop)
	_link_wanted = up
	return up


func _await_server_inner(status: Label, started: Dictionary, let_game_focus: bool = false) -> bool:
	var pid := int(started.get("pid", 0))
	var begun := Time.get_ticks_msec()
	var game_seen := false
	var seconds := 0
	var why := ""
	while why == "":
		await get_tree().create_timer(1.0).timeout
		if not is_instance_valid(status):
			return false
		if not let_game_focus:
			_bring_gc_to_front()
		if _kyber_link != null and _kyber_link.is_online():
			status.text = "Server running."
			GcLog.note("kyber", "host from GC: server running")
			return true
		seconds = int((Time.get_ticks_msec() - begun) / 1000.0)
		if seconds % 3 == 0:
			var game := KyberHost.running_images().contains(KyberHost.GAME_EXE)
			if game_seen and not game:
				why = "Battlefront II closed before the server came up."
			game_seen = game_seen or game
		if why == "" and not OS.is_process_running(pid):
			why = "kyber_cli stopped before the server came up."
		elif why == "" and seconds > 90 and not game_seen:
			why = "Battlefront II never started."
		elif why == "" and seconds > 240:
			why = "No answer from the server. Check the game window for an error."
		status.text = "Starting server… %d s (%s)" % [seconds,
			"waiting for KYBER" if game_seen else "waiting for Battlefront II"]
		if status == _restart_status and _restarting:
			_panel_body.text = _restart_headline("")
	if FileAccess.get_file_as_string(String(started.get("log", ""))).contains("UNAUTHENTICATED"):
		why += " KYBER rejected the sign-in: open the KYBER Launcher once, let it update, then try again."
	if KyberHost.cli_outdated(GcPrefs.kyber_cli_path()):
		why += " Your kyber_cli is older than your KYBER Launcher: download the new one from kyber.gg."
	status.text = why + " Details: Settings → Open log folder → kyber_cli.log"
	var tail := FileAccess.get_file_as_string(String(started.get("log", ""))).strip_edges().split("\n")
	GcLog.note("kyber", "host from GC failed: %s | CLI: %s" % [why, " / ".join(tail.slice(-6))])
	return false


func _wizard_launch_kyber(status: Label, launch_b: Button, on_done: Callable) -> void:
	_sfx_confirm()
	var path := KyberPluginInstaller.configured_launcher_path()
	if path.is_empty():
		path = KyberPluginInstaller.detect_launcher()
	if path.is_empty() or not FileAccess.file_exists(path):
		status.text = "KYBER's launcher wasn't found. Set it in Settings → KYBER Setup… first."
		status.add_theme_color_override("font_color", Tokens.WARNING)
		return
	_kyber_running_checked_ms = 0
	_link_wanted = true
	if _kyber_running_cached():
		status.text = "Restarting KYBER…"
		status.add_theme_color_override("font_color", Tokens.TEXT_DIM)
		launch_b.disabled = true
		KyberPluginInstaller.close_kyber()
		await get_tree().create_timer(1.0).timeout
	var res := KyberPluginInstaller.launch(path)
	if bool(res.get("ok", false)):
		GcPrefs.set_server_hosted(false)
		launch_b.disabled = true
		status.text = "Starting KYBER… Turn on Module Debug Mode there so GC can read results."
		await get_tree().create_timer(6.0).timeout
		if not is_instance_valid(status):
			return
		if KyberPluginInstaller.gc_kyber_running():
			on_done.call()
			return
		status.text = "KYBER didn't stay open with the GC plugin. Try again."
		status.add_theme_color_override("font_color", Tokens.WARNING)
		launch_b.disabled = false
	else:
		status.text = String(res.get("reason", "Couldn't launch KYBER."))
		status.add_theme_color_override("font_color", Tokens.WARNING)
		launch_b.disabled = false


func _show_start_screen() -> void:
	if is_instance_valid(_start_screen):
		return
	var shell := _modal_overlay("Galactic Conquest", Vector2(560, 720), true, false, true)
	_start_screen = shell["overlay"]
	var close_start_screen := func():
		if is_instance_valid(_start_screen):
			_start_screen.queue_free()
		_start_screen = null
		_layout_topbar()
		_update_window_title()
	_update_window_title()
	_build_campaign_wizard(shell["body"], false, Callable(),
		func(campaign_id: StringName, faction: StringName, level: StringName, two_player: bool):
			_start_new_campaign_at(campaign_id, level, faction, two_player)
			close_start_screen.call(),
		func(campaign_id: StringName, faction: StringName):
			_start_online_host(campaign_id, faction),
		func(ip: String, port: int):
			_start_online_join(ip, port))


func _close_setup_overlays() -> void:
	if is_instance_valid(_start_screen):
		_start_screen.queue_free()
		_start_screen = null
	if is_instance_valid(_difficulty_modal):
		_difficulty_modal.queue_free()
		_difficulty_modal = null
	_layout_topbar()
	_update_window_title()


func _on_difficulty_pressed() -> void:
	if is_instance_valid(_difficulty_modal) or _watching:
		return
	var shell := _modal_overlay("New Campaign", Vector2(560, 720), true, false, true)
	_difficulty_modal = shell["overlay"]
	var close := func():
		if is_instance_valid(_difficulty_modal):
			_difficulty_modal.queue_free()
		_difficulty_modal = null
	_build_campaign_wizard(shell["body"], true, close,
		func(campaign_id: StringName, faction: StringName, level: StringName, two_player: bool):
			_start_new_campaign_at(campaign_id, level, faction, two_player)
			close.call(),
		func(campaign_id: StringName, faction: StringName):
			_start_online_host(campaign_id, faction),
		func(ip: String, port: int):
			_start_online_join(ip, port))


func _start_new_campaign_at(campaign_id: StringName, level: StringName,
		faction: StringName = Faction.REPUBLIC, two_player: bool = false) -> void:
	CampaignSettings.save(campaign_id)
	if not two_player:
		DifficultySettings.save(level)
		FactionSettings.save(faction)
	var campaign_seed := randi()
	state = ContentLoader.new_campaign(campaign_id, faction, campaign_seed, level, false, two_player)
	state.capture_all = _next_capture_all and not two_player
	_next_capture_all = false
	_ai_opening_seed = campaign_seed if (not two_player and ContentLoader.ai_takes_opening(campaign_seed)) else -1
	_rebuild_map_for_campaign()
	_clear_selection()
	_reset_kyber_battle_state()
	_seen_battle_id = ""
	_battle_intro_end_ms = 0
	if is_instance_valid(_victory_modal):
		_victory_modal.queue_free()
	_victory_modal = null
	_victory_modal_shown_for = &""
	if two_player:
		_notice = "New %s campaign — 2 Player (hotseat). Both sides are played by hand; hand over the mouse and keyboard each turn." % \
			ContentLoader.campaign_def(campaign_id).display_name
	else:
		_notice = "New %s campaign — %s.%s" % [
			ContentLoader.campaign_def(campaign_id).display_name,
			Faction.display_name(faction),
			"  The enemy moves first…" if _ai_opening_seed >= 0 else ""]
	_refresh()
	if _ai_opening_seed >= 0:
		var token := state
		get_tree().create_timer(AI_OPENING_DELAY_S).timeout.connect(func(): _run_ai_opening(token))


func _run_ai_opening(token: GalaxyState) -> void:
	if state != token or _ai_opening_seed < 0:
		return
	var seed := _ai_opening_seed
	_ai_opening_seed = -1
	TurnResolver.run_ai_opening(state, seed + state.turn)
	_notice = "The enemy moved first."
	_refresh()


func _rebuild_map_for_campaign() -> void:
	if is_instance_valid(_planets_root):
		_planets_root.queue_free()
	_planet_nodes.clear()
	_planet_body_nodes.clear()
	_planet_glow_base_modulate.clear()
	_atmosphere_tint.clear()
	for id in _atmosphere_glow_nodes:
		var rect: Node = _atmosphere_glow_nodes[id]
		if is_instance_valid(rect):
			rect.queue_free()
	_atmosphere_glow_nodes.clear()
	for id in _insignia_icon_nodes:
		var icon: Node = _insignia_icon_nodes[id]
		if is_instance_valid(icon):
			icon.queue_free()
	_insignia_icon_nodes.clear()
	for id in _insignia_glow_nodes:
		var glow: Node = _insignia_glow_nodes[id]
		if is_instance_valid(glow):
			glow.queue_free()
	_insignia_glow_nodes.clear()
	for id in _fleet_nodes.keys():
		var n: Node = _fleet_nodes[id]
		if is_instance_valid(n):
			n.queue_free()
	_fleet_nodes.clear()
	_fleet_targets.clear()
	_no_campaign = false
	_build_map_3d()
	_sync_fleet_nodes()
	_reset_pad_cursor()


func _saves_blocked_reason() -> String:
	if _watching:
		return "Saving and loading aren't available while watching."
	if _gc_net != null:
		return "Saving and loading aren't available in an online game."
	return ""


func _on_saves_pressed() -> void:
	if is_instance_valid(_saves_modal):
		return
	var shell := _modal_overlay("Saved Games", Vector2(680, 640))
	_saves_modal = shell["overlay"]
	_saves_modal.set_meta("controller_cancel", _close_saves_modal)
	var col: VBoxContainer = shell["body"]
	var blocked := _saves_blocked_reason()
	if blocked != "":
		var l := Label.new()
		l.text = blocked
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_color_override("font_color", Tokens.TEXT_DIM)
		col.add_child(l)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", int(Tokens.SPACE_3))
	col.add_child(rows)
	if blocked == "":
		_fill_save_rows(rows)
	var close := Button.new()
	close.text = "Close"
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func():
		_sfx_cancel()
		_close_saves_modal())
	col.add_child(close)


func _close_saves_modal() -> void:
	if is_instance_valid(_saves_modal):
		_saves_modal.queue_free()
	_saves_modal = null


func _fill_save_rows(rows: VBoxContainer) -> void:
	for c in rows.get_children():
		c.queue_free()
	var can_save := not _no_campaign and not is_instance_valid(_start_screen)
	for slot in SaveGame.SLOTS:
		var desc := SaveGame.describe(slot)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", int(Tokens.SPACE_2))
		var label := Label.new()
		label.text = "%s\n%s" % ["Autosave" if slot == "auto" else "Slot %s" % slot,
			desc if desc != "" else "— empty —"]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 120.0
		label.add_theme_color_override("font_color", Tokens.TEXT if desc != "" else Tokens.TEXT_DIM)
		row.add_child(label)
		if slot != "auto":
			var save_b := Button.new()
			save_b.text = "Save"
			save_b.disabled = not can_save
			save_b.pressed.connect(func():
				_save_to_slot(slot)
				_fill_save_rows(rows))
			row.add_child(save_b)
		var load_b := Button.new()
		load_b.text = "Load"
		load_b.disabled = desc == ""
		load_b.pressed.connect(func(): _load_saved_game(slot))
		row.add_child(load_b)
		var box := PanelContainer.new()
		var frame := StyleBoxFlat.new()
		frame.draw_center = false
		frame.border_color = Tokens.SURFACE_EDGE
		frame.set_border_width_all(2)
		frame.set_corner_radius_all(10)
		frame.set_content_margin_all(Tokens.SPACE_3)
		box.add_theme_stylebox_override("panel", frame)
		box.add_child(row)
		rows.add_child(box)
	if _controller != null and _controller.mode == ControllerDevice.Mode.GAMEPAD:
		_set_mouse_ui_enabled(false)


func _save_to_slot(slot: String) -> void:
	if state == null or _no_campaign or is_instance_valid(_start_screen) or _saves_blocked_reason() != "":
		return
	if SaveGame.save(slot, state, SaveGame.DIR, GcPrefs.offline_mode()):
		_sfx_confirm()
		_notice = "Game saved (slot %s)." % slot
		GcLog.note("save", "saved slot %s — turn %d" % [slot, state.turn])
	else:
		_sfx_cancel()
		_notice = "Couldn't write the save file."
	_refresh()


func _load_saved_game(slot: String) -> void:
	if _saves_blocked_reason() != "":
		return
	var loaded := SaveGame.load_state(slot)
	if loaded == null:
		_sfx_cancel()
		_notice = "That save couldn't be loaded (missing, damaged, or from a newer version)."
		_refresh()
		return
	_sfx_confirm()
	_close_saves_modal()
	if is_instance_valid(_start_screen):
		_start_screen.queue_free()
		_start_screen = null
	if is_instance_valid(_difficulty_modal):
		_difficulty_modal.queue_free()
		_difficulty_modal = null
	state = loaded
	_ai_opening_seed = -1
	GcPrefs.set_offline_mode(SaveGame.was_offline(slot))
	CampaignSettings.save(state.campaign_id)
	_rebuild_map_for_campaign()
	_clear_selection()
	_reset_kyber_battle_state()
	_seen_battle_id = ""
	_battle_intro_end_ms = 0
	if is_instance_valid(_victory_modal):
		_victory_modal.queue_free()
	_victory_modal = null
	_victory_modal_shown_for = &""
	_autosave_key = "%d:%d" % [state.campaign_seed, state.turn]
	_notice = "Loaded — turn %d." % state.turn
	GcLog.note("save", "loaded slot %s — turn %d" % [slot, state.turn])
	_layout_topbar()
	_refresh()


func _autosave_if_due() -> void:
	if state == null or is_instance_valid(_start_screen) or _gc_net != null or _watching or _ai_opening_seed >= 0:
		return
	if state.is_over() or state.has_pending_battle() or state.active_faction != state.player_faction:
		return
	var key := "%d:%d" % [state.campaign_seed, state.turn]
	if key == _autosave_key:
		return
	_autosave_key = key
	SaveGame.save("auto", state, SaveGame.DIR, GcPrefs.offline_mode())


func _detect_public_ip(on_done: Callable) -> void:
	var req := HTTPRequest.new()
	add_child(req)
	req.timeout = 5.0
	req.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray):
		req.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			var ip := body.get_string_from_utf8().strip_edges()
			if ip.split(".").size() == 4:
				on_done.call(ip)
				return
		on_done.call(""))
	if req.request("https://api.ipify.org") != OK:
		req.queue_free()
		on_done.call("")


func _local_lan_ip() -> String:
	for addr in IP.get_local_addresses():
		if addr.count(".") != 3:
			continue
		if addr.begins_with("127.") or addr.begins_with("169.254."):
			continue
		if addr.begins_with("192.168.") or addr.begins_with("10."):
			return addr
		if addr.begins_with("172."):
			var parts := addr.split(".")
			if parts.size() >= 2 and parts[1].is_valid_int():
				var second := int(parts[1])
				if second >= 16 and second <= 31:
					return addr
	return ""


func _join_code_row(body: Control, font_size: int) -> LineEdit:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	body.add_child(row)
	var field := LineEdit.new()
	field.editable = false
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_size_override("font_size", font_size)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(field)
	var copy_btn := Button.new()
	copy_btn.text = "Copy"
	copy_btn.pressed.connect(func():
		_sfx_confirm()
		DisplayServer.clipboard_set(field.text))
	row.add_child(copy_btn)
	return field


func _kyber_ids_row(body: Control) -> Dictionary:
	var heading := Label.new()
	heading.text = "COMMANDER NAMES"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font", Tokens.FONT_BOLD)
	heading.add_theme_color_override("font_color", Tokens.TEXT)
	body.add_child(heading)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(row)
	var my_edit := LineEdit.new()
	my_edit.placeholder_text = "Your KYBER name"
	my_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	my_edit.custom_minimum_size.x = 180.0
	my_edit.text = GcPrefs.my_kyber_name()
	row.add_child(my_edit)
	var friend_edit := LineEdit.new()
	friend_edit.placeholder_text = "Your friend's KYBER name"
	friend_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	friend_edit.custom_minimum_size.x = 180.0
	friend_edit.text = GcPrefs.friend_kyber_name()
	row.add_child(friend_edit)
	var tip := Label.new()
	tip.text = "The EA account names you each play under, as KYBER shows them"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_color_override("font_color", Tokens.TEXT_DIM)
	body.add_child(tip)
	return {"mine": my_edit, "friend": friend_edit}


func _save_kyber_ids(edits: Dictionary) -> void:
	GcPrefs.set_my_kyber_name((edits["mine"] as LineEdit).text.strip_edges())
	GcPrefs.set_friend_kyber_name((edits["friend"] as LineEdit).text.strip_edges())


func _start_online_host(campaign_id: StringName, faction: StringName) -> void:
	GcPrefs.set_offline_mode(false)
	if _gc_net != null:
		_gc_net.close()
	if _gc_net_udp_fallback != null:
		_gc_net_udp_fallback.close()
		_gc_net_udp_fallback = null
	if _gc_net_relay != null:
		_gc_net_relay.close()
		_gc_net_relay = null
	_gc_net = GcNet.new()
	if not _gc_net.host(GcNet.DEFAULT_PORT, faction):
		_gc_net = null
		_notice = "Couldn't open port %d for hosting — is another copy of GC already hosting on this machine?" % GcNet.DEFAULT_PORT
		_refresh()
		return

	var shell := _modal_overlay("Hosting Online Game", Vector2(560, 600), false, false, true)
	var overlay: Control = shell["overlay"]
	var body: VBoxContainer = shell["body"]
	(body.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var share := Label.new()
	share.text = "Share this code:"
	share.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(share)
	var code_field := _join_code_row(body, 22)
	var lan_ip := _local_lan_ip()
	var started_sharing := _start_sharing()
	var relay_code := ""
	var relay_base := GcRelay.normalise_base(GcPrefs.relay_url())
	if not relay_base.is_empty():
		relay_code = GcRelay.new_code()
		_gc_net_relay = GcNet.new()
		_gc_net_relay.host_relay(relay_base, relay_code, GcRelay.new_key(), faction)
	var codes := {"relay": relay_code.substr(0, 4) + "-" + relay_code.substr(4) if relay_code != "" else "",
		"internet": "", "lan": JoinCode.encode(lan_ip if lan_ip != "" else "127.0.0.1", GcNet.DEFAULT_PORT),
		"vpn": "", "spectator": _relay.code if _relay != null else ""}
	var mode := {"key": "relay" if relay_code != "" else "internet"}
	var hint := Label.new()
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", Tokens.TEXT_DIM)
	var ui := {"done": false, "field": code_field, "hint": hint, "overlay": overlay, "internet_failed": false,
		"codes": codes, "mode": mode}
	var refresh := func():
		var f: Variant = ui.get("field")
		var h: Variant = ui.get("hint")
		if f == null or not is_instance_valid(f) or h == null or not is_instance_valid(h):
			return
		var key := String(mode["key"])
		(f as LineEdit).text = String(codes[key])
		match key:
			"relay":
				(f as LineEdit).placeholder_text = "Not available - use Direct"
				(h as Label).text = "Give code to other commander on any network." \
					if _gc_net_relay != null and (_gc_net_relay.relay_connected or not bool(ui.get("relay_failed", false))) \
					else "Can't reach the relay right now. Try Direct instead."
			"internet":
				(f as LineEdit).placeholder_text = "Not available here - use Same network" \
					if bool(ui["internet_failed"]) else "Detecting your address…"
				(h as Label).text = "Backup if Online fails. For a friend on another network."
			"lan":
				(f as LineEdit).placeholder_text = ""
				(h as Label).text = "For the same computer or the same Wi-Fi / router."
			"vpn":
				(f as LineEdit).placeholder_text = "Enter your VPN address below"
				(h as Label).text = "For Hamachi, Tailscale or ZeroTier: type the address it gives you."
			_:
				(f as LineEdit).placeholder_text = "(no relay address set)"
				(h as Label).text = "Watch only - not for your opponent."
	ui["refresh"] = refresh
	if _gc_net_relay != null:
		get_tree().create_timer(6.0).timeout.connect(func():
			if _gc_net_relay != null and not _gc_net_relay.relay_connected:
				ui["relay_failed"] = true
				if not bool(ui["done"]):
					(ui["show_backup"] as Callable).call()
					refresh.call())
	var mode_row := HBoxContainer.new()
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_row.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	body.add_child(mode_row)
	var group := ButtonGroup.new()
	var vpn_edit := LineEdit.new()
	vpn_edit.placeholder_text = "VPN address, e.g. 25.12.34.56"
	vpn_edit.visible = false
	vpn_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vpn_edit.text_changed.connect(func(t: String):
		var parsed := JoinCode.parse_ip_port(t, GcNet.DEFAULT_PORT)
		codes["vpn"] = String(parsed["code"]) if bool(parsed.get("ok", false)) else ""
		(code_field as LineEdit).placeholder_text = "Not a valid IPv4 address" if codes["vpn"] == "" and t.strip_edges() != "" \
			else "Enter your VPN address below"
		refresh.call())
	var backup_row := HBoxContainer.new()
	backup_row.alignment = BoxContainer.ALIGNMENT_CENTER
	backup_row.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	var more_col := VBoxContainer.new()
	more_col.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	more_col.visible = relay_code == ""
	more_col.add_child(backup_row)
	var trouble := Button.new()
	trouble.text = "More…"
	trouble.toggle_mode = true
	trouble.button_pressed = more_col.visible
	trouble.toggled.connect(func(on: bool):
		_sfx_move()
		more_col.visible = on)
	ui["show_backup"] = func():
		more_col.visible = true
		trouble.button_pressed = true
	for pair in [["relay", "Online"], ["spectator", "Spectator"], ["internet", "Direct"], ["lan", "Same network"], ["vpn", "VPN"]]:
		var mb := Button.new()
		mb.text = pair[1]
		mb.toggle_mode = true
		mb.button_group = group
		mb.button_pressed = pair[0] == String(mode["key"])
		var key: String = pair[0]
		mb.pressed.connect(func():
			_sfx_confirm()
			mode["key"] = key
			vpn_edit.visible = key == "vpn"
			refresh.call())
		(backup_row if pair[0] in ["internet", "lan", "vpn"] else mode_row).add_child(mb)
	mode_row.add_child(trouble)
	body.add_child(hint)
	body.add_child(more_col)
	body.add_child(vpn_edit)
	var space_box := CheckBox.new()
	space_box.text = "Space Battles (10v10+)"
	space_box.tooltip_text = "Enables space battles when fleets converge in space. No bot support, so real players are needed."
	space_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	space_box.add_theme_color_override("font_color", Tokens.TEXT_DIM)
	space_box.add_theme_color_override("font_hover_color", Tokens.TEXT)
	space_box.add_theme_color_override("font_focus_color", Tokens.TEXT)
	space_box.add_theme_color_override("font_pressed_color", Tokens.WARNING)
	space_box.add_theme_color_override("font_hover_pressed_color", Tokens.WARNING)
	space_box.add_theme_icon_override("unchecked", _checkbox_icon(false))
	space_box.add_theme_icon_override("unchecked_disabled", _checkbox_icon(false))
	space_box.add_theme_icon_override("checked", _checkbox_icon(true))
	space_box.add_theme_icon_override("checked_disabled", _checkbox_icon(true))
	space_box.add_theme_constant_override("h_separation", 8)
	_stabilize_checkbox(space_box)
	_highlight_when_checked(space_box)
	ui["space_box"] = space_box
	more_col.add_child(space_box)
	var note := Label.new()
	note.text = "Waiting for a player to join…"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(note)
	ui["note"] = note
	var win_row := HBoxContainer.new()
	win_row.alignment = BoxContainer.ALIGNMENT_CENTER
	win_row.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	body.add_child(win_row)
	var win_label := Label.new()
	win_label.text = "Win condition"
	win_label.add_theme_color_override("font_color", Tokens.TEXT_DIM)
	win_row.add_child(win_label)
	var win_pick := OptionButton.new()
	win_pick.add_item("Capture home planet")
	win_pick.add_item("Capture every planet")
	win_pick.item_selected.connect(func(_i: int): _sfx_move())
	win_row.add_child(win_pick)
	ui["win_pick"] = win_pick
	body.add_child(HSeparator.new())
	var id_edits := _kyber_ids_row(body)
	refresh.call()

	var button_row := HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	button_row.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	body.add_child(button_row)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.pressed.connect(func():
		_sfx_cancel()
		ui["done"] = true
		if _gc_net != null:
			_gc_net.close()
			_gc_net = null
		if _gc_net_udp_fallback != null:
			_gc_net_udp_fallback.close()
			_gc_net_udp_fallback = null
		if _gc_net_relay != null:
			_gc_net_relay.close()
			_gc_net_relay = null
		GcUpnp.remove_mapping(GcNet.DEFAULT_PORT)
		if started_sharing:
			_stop_sharing()
		overlay.queue_free())
	button_row.add_child(cancel)
	var proceed := _primary_button("Continue")
	proceed.disabled = true
	ui["continue"] = proceed
	proceed.pressed.connect(func():
		_sfx_confirm()
		_save_kyber_ids(id_edits)
		overlay.queue_free())
	button_row.add_child(proceed)
	overlay.set_meta("controller_cancel", func(): cancel.pressed.emit())

	var finalize := func(net: GcNet) -> void:
		if ui["done"]:
			return
		ui["done"] = true
		_online_code = String(codes["relay"])
		if net != _gc_net_relay:
			_online_code = String(codes["internet"]) if String(codes["internet"]) != "" else String(codes["lan"])
		if net != _gc_net:
			_gc_net.close()
			_gc_net = net
		if _gc_net_udp_fallback != null and _gc_net_udp_fallback != net:
			_gc_net_udp_fallback.close()
		_gc_net_udp_fallback = null
		if _gc_net_relay != null and _gc_net_relay != net:
			_gc_net_relay.close()
		_gc_net_relay = null
		var go: Variant = ui.get("continue")
		if go != null and is_instance_valid(go):
			(go as Button).disabled = false
		var joined_note: Variant = ui.get("note")
		if joined_note != null and is_instance_valid(joined_note):
			(joined_note as Label).text = "A player joined!"
		_close_setup_overlays()
		_gc_net.intent_received.connect(_apply_remote_intent)
		_gc_net.disconnected.connect(_on_gc_net_disconnected)
		state = ContentLoader.new_campaign(campaign_id, faction, randi(), Difficulty.DEFAULT, false, true)
		var space_choice: Variant = ui.get("space_box")
		state.space_battles = space_choice != null and is_instance_valid(space_choice) and (space_choice as CheckBox).button_pressed
		if space_choice != null and is_instance_valid(space_choice):
			(space_choice as CheckBox).disabled = true
		var win_choice: Variant = ui.get("win_pick")
		if win_choice != null and is_instance_valid(win_choice):
			state.capture_all = (win_choice as OptionButton).selected == 1
			(win_choice as OptionButton).disabled = true
		_gc_net.host_send_hello(faction, campaign_id, state.to_dict())
		_reset_invite()
		_rebuild_map_for_campaign()
		_clear_selection()
		_reset_kyber_battle_state()
		_seen_battle_id = ""
		_battle_intro_end_ms = 0
		_notice = "A player joined! New %s campaign — online, you play %s." % [
			ContentLoader.campaign_def(campaign_id).display_name, Faction.display_name(faction)]
		_refresh()
		_gc_net.peer_joined.connect(func():
			if not is_instance_valid(self):
				return
			GcLog.note("net", "player reconnected — resending current state")
			_dismiss_disconnect_modal()
			_notice = "%s reconnected." % Faction.display_name(Faction.opponent(_current_seat_faction()))
			_gc_net.host_send_hello(_gc_net.my_faction, state.campaign_id, state.to_dict())
			_reset_invite()
			_refresh())
	_gc_net.peer_joined.connect(func(): finalize.call(_gc_net), CONNECT_ONE_SHOT)
	if _gc_net_relay != null:
		var relay_net := _gc_net_relay
		relay_net.peer_joined.connect(func(): finalize.call(relay_net), CONNECT_ONE_SHOT)

	GcUpnp.try_map_port_async(GcNet.DEFAULT_PORT, func(result: Dictionary):
		if ui["done"]:
			return
		if not bool(result.get("ok", false)):
			_try_holepunch_fallback(ui, faction, finalize))

	_detect_public_ip(func(ip: String):
		if ui["done"]:
			return
		if ip == "":
			ui["internet_failed"] = true
			(ui["refresh"] as Callable).call()
			return
		var code := JoinCode.encode(ip, GcNet.DEFAULT_PORT)
		if code != "" and String(codes["internet"]) == "":
			codes["internet"] = code
		(ui["refresh"] as Callable).call())


func _try_holepunch_fallback(ui: Dictionary, faction: StringName, finalize: Callable) -> void:
	_gc_net_udp_fallback = GcNet.new()
	var bound := _gc_net_udp_fallback.host_udp(GcNet.DEFAULT_PORT, faction)
	if not bool(bound.get("ok", false)):
		_gc_net_udp_fallback = null
		_holepunch_gave_up(ui, "couldn't open a local UDP socket (%s)" % String(bound.get("reason", "unknown reason")))
		return
	GcStun.discover_async(_gc_net_udp_fallback.udp_socket(), func(result: Dictionary):
		if ui["done"] or _gc_net_udp_fallback == null:
			return
		if not bool(result.get("ok", false)):
			_gc_net_udp_fallback = null
			_holepunch_gave_up(ui, String(result.get("reason", "couldn't reach a STUN server")))
			return
		var code := JoinCode.encode(String(result["ip"]), int(result["port"]))
		if code != "":
			(ui["codes"] as Dictionary)["internet"] = code
			(ui["refresh"] as Callable).call()
		if _gc_net_udp_fallback != null:
			_gc_net_udp_fallback.peer_joined.connect(func(): finalize.call(_gc_net_udp_fallback), CONNECT_ONE_SHOT))


func _holepunch_gave_up(ui: Dictionary, reason: String) -> void:
	GcLog.note("net", "no automatic internet route (%s)" % reason)
	var note: Variant = ui.get("note")
	if note != null and is_instance_valid(note):
		(note as Label).text = ("Couldn't open a route over the internet automatically. Same network "
			+ "works, or forward TCP port %d on your router, or use a VPN tool (Hamachi, Tailscale, ZeroTier): "
			+ "pick VPN above and type the address it gives you.") % GcNet.DEFAULT_PORT


func _start_online_join(ip: String, port: int) -> void:
	GcPrefs.set_offline_mode(false)
	_last_join_ip = ip
	_last_join_port = port
	if _gc_net != null:
		_gc_net.close()
	if _gc_net_udp_fallback != null:
		_gc_net_udp_fallback.close()
		_gc_net_udp_fallback = null
	if _gc_net_relay != null:
		_gc_net_relay.close()
		_gc_net_relay = null
	_gc_net = GcNet.new()
	var via_relay := ip.begins_with(RELAY_PREFIX)

	var shell := _modal_overlay("Joining Online Game", Vector2(440, 260))
	var overlay: Control = shell["overlay"]
	var body: VBoxContainer = shell["body"]
	var status := Label.new()
	status.text = "Connecting…" if via_relay else "Connecting to %s:%d…" % [ip, port]
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(status)
	var overlay_done := [false]
	var cancel := Button.new()
	cancel.text = "Back"
	cancel.pressed.connect(func():
		_sfx_cancel()
		overlay_done[0] = true
		if _gc_net != null:
			_gc_net.close()
			_gc_net = null
		if _gc_net_udp_fallback != null:
			_gc_net_udp_fallback.close()
			_gc_net_udp_fallback = null
		overlay.queue_free())
	body.add_child(cancel)
	overlay.set_meta("controller_cancel", func(): cancel.pressed.emit())

	var join_status := {"last_error": ""}

	var finalize := func(net: GcNet, host_faction: StringName, my_faction: StringName,
			campaign_id: StringName, initial_state: Dictionary) -> void:
		if overlay_done[0]:
			return
		overlay_done[0] = true
		if net != _gc_net:
			_gc_net.close()
			_gc_net = net
		if _gc_net_udp_fallback != null and _gc_net_udp_fallback != net:
			_gc_net_udp_fallback.close()
		_gc_net_udp_fallback = null
		overlay.queue_free()
		_close_setup_overlays()
		if via_relay:
			var raw := ip.trim_prefix(RELAY_PREFIX).replace("-", "")
			_online_code = raw.substr(0, 4) + "-" + raw.substr(4)
		else:
			_online_code = JoinCode.encode(ip, port)
		_gc_net.state_received.connect(_on_gc_net_state_received)
		_joined_server_id = ""
		_kyber_join = null
		_join_status = ""
		_server_details = {}
		_gc_net.server_invite.connect(_on_gc_net_server_invite)
		_gc_net.error_received.connect(_on_gc_net_error_received)
		_gc_net.disconnected.connect(_on_gc_net_disconnected)
		if _kyber_link != null:
			_kyber_link.close_link()
		if OS.get_name() == "Windows":
			KyberHost.install_crash_fix(KyberHost.mods_dir())
		state = GalaxyState.from_dict(initial_state)
		_rebuild_map_for_campaign()
		_clear_selection()
		_reset_kyber_battle_state()
		_seen_battle_id = ""
		_battle_intro_end_ms = 0
		_notice = "Connected! New %s campaign — online, you play %s." % [
			ContentLoader.campaign_def(campaign_id).display_name, Faction.display_name(my_faction)]
		_refresh()

	if via_relay:
		var relay_base := GcRelay.normalise_base(GcPrefs.relay_url())
		if relay_base.is_empty() or not _gc_net.join_relay(relay_base, ip.trim_prefix(RELAY_PREFIX)):
			_gc_net = null
			status.text = "Couldn't reach the relay."
			return
		_gc_net.joined.connect(func(hf, mf, cid, st): finalize.call(_gc_net, hf, mf, cid, st), CONNECT_ONE_SHOT)
		_gc_net.error_received.connect(func(reason: String): join_status["last_error"] = reason)
		_gc_net.disconnected.connect(func():
			if not overlay_done[0]:
				_gc_net = null
				status.text = String(join_status["last_error"]) if String(join_status["last_error"]) != "" \
					else "Couldn't find that game. Check the code, and that the host has the Hosting window open.")
		return

	var tcp_ok := _gc_net.join(ip, port)
	if tcp_ok:
		_gc_net.joined.connect(func(hf, mf, cid, st): finalize.call(_gc_net, hf, mf, cid, st), CONNECT_ONE_SHOT)
		_gc_net.error_received.connect(func(reason: String): join_status["last_error"] = reason)
		_gc_net.disconnected.connect(func():
			if not overlay_done[0]:
				_gc_net = null
				_update_join_status_if_both_failed(status, join_status))
	else:
		_gc_net = null

	_gc_net_udp_fallback = GcNet.new()
	var udp_bound := _gc_net_udp_fallback.join_udp(0, ip, port)
	if bool(udp_bound.get("ok", false)):
		var udp_net := _gc_net_udp_fallback
		udp_net.joined.connect(func(hf, mf, cid, st): finalize.call(udp_net, hf, mf, cid, st), CONNECT_ONE_SHOT)
		udp_net.error_received.connect(func(reason: String): join_status["last_error"] = reason)
		udp_net.disconnected.connect(func():
			if not overlay_done[0]:
				if _gc_net_udp_fallback == udp_net:
					_gc_net_udp_fallback = null
				_update_join_status_if_both_failed(status, join_status))
	else:
		_gc_net_udp_fallback = null

	if not tcp_ok and _gc_net_udp_fallback == null:
		status.text = "Couldn't reach %s:%d." % [ip, port]
		return
	status.text = "Connecting to %s:%d… (trying a direct connection too — this can take up to 15s)" % [ip, port]


func _update_join_status_if_both_failed(status: Label, join_status: Dictionary) -> void:
	if _gc_net != null or _gc_net_udp_fallback != null:
		return
	status.text = String(join_status["last_error"]) if String(join_status["last_error"]) != "" \
		else "Couldn't connect — the host may not be running yet, or the port isn't forwarded."


func _on_gc_net_state_received(state_dict: Dictionary) -> void:
	state = GalaxyState.from_dict(state_dict)
	var battle := String(state.pending_battle.get("id", "")) if state.has_pending_battle() else ""
	if battle != _join_battle:
		_join_battle = battle
		if battle != "" and not String(_server_details.get("id", "")).is_empty() \
				and OS.get_name() == "Windows" and not KyberHost.game_running():
			_start_join()
	_clear_selection()
	_refresh()


func _on_gc_net_error_received(reason: String) -> void:
	_notice = reason
	_refresh()


func _on_gc_net_disconnected() -> void:
	if _gc_net != null and _gc_net.role == GcNet.Role.CLIENT:
		_show_disconnect_modal("Connection to the host was lost.", true)
	else:
		_show_disconnect_modal("The other player disconnected. Still hosting — GC will resume the moment they reconnect.", false)
	_notice = ""
	_refresh()


func _show_disconnect_modal(message: String, offer_reconnect: bool) -> void:
	if is_instance_valid(_disconnect_modal):
		_disconnect_modal.queue_free()
	var shell := _modal_overlay("Connection Lost", Vector2(420, 300))
	_disconnect_modal = shell["overlay"]
	_disconnect_modal.set_meta("controller_cancel", _dismiss_disconnect_modal)
	var body: VBoxContainer = shell["body"]
	var msg := Label.new()
	msg.text = message
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(msg)
	if not _online_code.is_empty():
		var again := Label.new()
		again.text = "Join code to get back in:"
		again.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(again)
		_join_code_row(body, 22).text = _online_code
	if offer_reconnect:
		var reconnect_btn := Button.new()
		reconnect_btn.text = "Try to reconnect"
		reconnect_btn.pressed.connect(func():
			_sfx_confirm()
			var ip := _last_join_ip
			var port := _last_join_port
			_dismiss_disconnect_modal()
			_start_online_join(ip, port))
		body.add_child(reconnect_btn)
	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func():
		_sfx_cancel()
		_dismiss_disconnect_modal())
	body.add_child(close_btn)


func _dismiss_disconnect_modal() -> void:
	if is_instance_valid(_disconnect_modal):
		_disconnect_modal.queue_free()
	_disconnect_modal = null


func _apply_remote_intent(action: Dictionary) -> void:
	if _gc_net == null:
		return
	var client_faction := Faction.opponent(_gc_net.my_faction)
	var kind := String(action.get("type", ""))
	if kind != "battle_result" and state.active_faction != client_faction:
		_gc_net.host_send_error("Not your turn yet.")
		return
	match kind:
		"move":
			var fleet := state.get_fleet(StringName(action.get("fleet_id", &"")))
			if fleet == null or fleet.owner != client_faction:
				_gc_net.host_send_error("That fleet isn't yours.")
			else:
				var outcome := TurnResolver.move_fleet(state, fleet.id, StringName(action.get("dest", &"")))
				if outcome.status == TurnResolver.MoveStatus.INVALID:
					_gc_net.host_send_error(outcome.reason)
		"buy":
			var bo := TurnResolver.buy_fleet(state, client_faction)
			if not bo.ok:
				_gc_net.host_send_error(bo.reason)
		"reinforce":
			var rf := state.get_fleet(StringName(action.get("fleet_id", &"")))
			if rf == null or rf.owner != client_faction:
				_gc_net.host_send_error("That fleet isn't yours.")
			else:
				var ro := TurnResolver.reinforce_fleet(state, rf.id)
				if not ro.ok:
					_gc_net.host_send_error(ro.reason)
		"train":
			var tf := state.get_fleet(StringName(action.get("fleet_id", &"")))
			if tf == null or tf.owner != client_faction:
				_gc_net.host_send_error("That fleet isn't yours.")
			else:
				var to_ := TurnResolver.buy_combat_training(state, tf.id)
				if not to_.ok:
					_gc_net.host_send_error(to_.reason)
		"end_turn":
			TurnResolver.end_turn(state)
		"battle_result":
			if not state.has_pending_battle():
				_gc_net.host_send_error("No battle is pending.")
			else:
				var request := Battle.Request.from_dict(state.pending_battle)
				var result := TurnResolver.abandoned_result(request, client_faction) \
					if bool(action.get("abandoned", false)) \
					else TurnResolver.manual_result(request, StringName(action.get("victor", &"")))
				TurnResolver.resolve_player_battle(state, result)
		_:
			_gc_net.host_send_error("Unrecognised action.")
			return
	_gc_net_broadcast()
	_refresh()


func _with_layout(map_name: String, briefing: Dictionary) -> String:
	var layout := String((briefing["factions"] as Dictionary).get("layout", ""))
	return map_name if layout.is_empty() else "%s (%s)" % [map_name, layout]


func _offline_briefing_text() -> String:
	if _watching:
		return _online_match_text(_watch_battle.get("info", {}))
	if not state.has_pending_battle():
		return ""
	if not _is_offline():
		var req := Battle.Request.from_dict(state.pending_battle)
		return _online_match_text(_battle_parts(req, state.get_planet(req.planet_id)))
	var request := Battle.Request.from_dict(state.pending_battle)
	var planet := state.get_planet(request.planet_id)
	var b := KyberBridge.offline_briefing(request, planet, ContentLoader.load_map_catalog(state.campaign_id),
		_current_seat_faction(), state.difficulty)
	var map_name := String(b["map_name"]).get_slice(" — Co-Op", 0).get_slice(" - Co-Op", 0) \
		if not planet.capturable else planet.display_name
	var yours: Dictionary = b["your_units"]
	var theirs: Dictionary = b["enemy_units"]
	var me := _current_seat_faction()
	var rows: Array = [["", "[color=#%s]%s (you)[/color]" % [Tokens.FRIENDLY.to_html(false), Faction.short_name(me)],
			"[color=#%s]%s[/color]" % [Tokens.HOSTILE.to_html(false), Faction.short_name(Faction.opponent(me))]],
		["[b]AI Count[/b]", str(int(b["your_bots"])), str(int(b["enemy_bots"]))]]
	for pair in [["Heroes", "heroes"], ["Reinforcements", "reinforcements"],
			["Light Vehicles", "light_vehicles"], ["Heavy Vehicles", "heavy_vehicles"]]:
		if yours.has(pair[1]):
			rows.append(["[b]%s[/b]" % pair[0], str(yours[pair[1]]), str(theirs[pair[1]])])
	var lines := PackedStringArray()
	var gold := Tokens.WARNING.to_html(false)
	lines.append("[b]Mode:[/b] [color=#%s][b]%s[/b][/color]      [b]Map:[/b] [color=#%s][b]%s[/b][/color]" % [
		gold, String(b["mode_name"]), gold, _with_layout(map_name, b)])
	lines.append("")
	var table := "[table=3]"
	for row in rows:
		for cell in row:
			table += "[cell padding=10,2,10,2]%s[/cell]" % cell
	lines.append(table + "[/table]")
	lines.append("")
	var ai: Dictionary = b["ai"]
	var sides: Dictionary = b["factions"]
	var settings: Array = [["AI Difficulty", ai["difficulty"]], ["AI Reactivity", ai["reactivity"]],
		["AI Aggression", ai["aggression"]], ["AI Dodge and Jump", ai["movement"]]]
	if ai.has("ability"):
		settings.append(["AI Ability", ai["ability"]])
	settings.append(["Cross Era Content", sides["cross_era"]])
	if String(sides["light"]) != "":
		settings.append(["Lightside Faction", sides["light"]])
		settings.append(["Darkside Faction", sides["dark"]])
	if int(sides["play_as"]) != 0:
		settings.append(["Play as", "Lightside" if int(sides["play_as"]) == 1 else "Darkside"])
	for pair in settings:
		lines.append("%s: [color=#%s]%s[/color]" % [pair[0], Tokens.WARNING.to_html(false), pair[1]])
	if String(sides["note"]) != "":
		lines.append(String(sides["note"]))
	if String(b.get("reason", "")) != "":
		lines.append("")
		lines.append("[i]%s[/i]" % String(b["reason"]))
	return "
".join(lines)


func _on_panel_body_meta_clicked(meta: Variant) -> void:
	if String(meta) == "offline_setup":
		_sfx_confirm()
		_show_offline_briefing_modal()


func _show_offline_briefing_modal() -> void:
	if is_instance_valid(_offline_briefing_modal):
		_offline_briefing_modal.queue_free()
		_offline_briefing_modal = null
	var shell := _modal_overlay("Offline battle setup" if _is_offline() else "Match settings", Vector2(720, 640), true, false, true)
	_offline_briefing_modal = shell["overlay"]
	var dismiss := func():
		if is_instance_valid(_offline_briefing_modal):
			_offline_briefing_modal.queue_free()
		_offline_briefing_modal = null
	_offline_briefing_modal.set_meta("controller_cancel", dismiss)
	var body: VBoxContainer = shell["body"]
	for label: Label in _offline_briefing_modal.find_children("*", "Label", true, false):
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 640.0
	text.add_theme_color_override("default_color", Tokens.TEXT)
	text.add_theme_font_override("normal_font", Tokens.FONT_BOOK)
	text.add_theme_font_override("bold_font", Tokens.FONT_HEAVY)
	text.text = "[center]%s[/center]" % _offline_briefing_text()
	body.add_child(text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(Tokens.SPACE_2))
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var close := Button.new()
	close.text = "Close"
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func():
		_sfx_cancel()
		dismiss.call())
	row.add_child(close)
	body.add_child(row)


func _pending_team_one() -> StringName:
	if not state.has_pending_battle():
		return Faction.REPUBLIC
	var request := Battle.Request.from_dict(state.pending_battle)
	var planet := state.get_planet(request.planet_id)
	var catalog := ContentLoader.load_map_catalog(state.campaign_id)
	var params := KyberBridge.match_params(request, planet, catalog, _current_seat_faction(), false, _is_offline())
	var entry := ContentLoader.find_map(catalog, String(params["map_key"]))
	return StringName(entry.get("team_one_faction", Faction.REPUBLIC))


func _force_label(request: Battle.Request, is_attacker: bool) -> String:
	if is_attacker:
		return "fleet s%d t%d%s" % [request.attacker_strength, request.attacker_reinforcement,
			" ct%d" % request.attacker_training if request.attacker_training > 0 else ""]
	if request.defender_fleet_strength <= 0:
		return "garrison only"
	return "fleet s%d t%d%s" % [request.defender_fleet_strength, request.defender_reinforcement,
		" ct%d" % request.defender_training if request.defender_training > 0 else ""]


func _roman(n: int) -> String:
	return ["", "I", "II", "III"][clampi(n, 0, 3)]


func _stage_kyber_result(result: Dictionary) -> void:
	if not state.has_pending_battle():
		GcLog.note("battle", "KYBER sent a result but no battle is pending — ignored")
		return
	if bool(_kyber_staged.get("loser_retreats", false)):
		GcLog.note("battle", "kept the failed-boarding result")
		return
	if not _kyber_staged.is_empty() \
			and int(_kyber_staged.get("winner_team", 0)) != 0 \
			and int(result.get("winner_team", 0)) == 0:
		GcLog.note("battle", "kept the staged winner — later result was undetermined")
		return
	if String(_kyber_staged.get("source", "")) == "kyber_log" and String(result.get("source", "")) != "kyber_log":
		GcLog.note("battle", "kept the logged winner over a later plugin result")
		return
	_kyber_staged = result
	_release_input_after_match.call_deferred()
	_kyber_awaiting = {}
	_kyber_watch.disarm()
	GcLog.note("battle", "KYBER result is ready to apply")
	if int(result.get("winner_team", 0)) == 0:
		if _battle_is_coop() and _coop_result_hold_active():
			_notice = ("KYBER can't read co-op results — the result buttons unlock after the "
				+ "round has had time to play out.")
		else:
			_notice = "KYBER can't read co-op match results — log the match result below." if _battle_is_coop() 			else "KYBER match over — no automatic winner. Report it with the buttons below."
	else:
		_notice = "KYBER match over — %s.  Click \"Apply result\"." % _describe_staged_result()
	if _kyber_link != null and _kyber_link.is_online():
		if bool(result.get("loser_retreats", false)):
			_ship_chat = _result_chat_line()
		else:
			_gc_chat(_result_chat_line())
			if int(result.get("winner_team", 0)) != 0:
				_say_later("Back to Galactic Conquest for the next move.")
	_exit_battle_view()
	if GcPrefs.auto_apply_results() and int(result.get("winner_team", 0)) != 0:
		if _apply_staged_result():
			GcLog.note("battle", "auto-applied the KYBER result")
	_refresh()


func _hold_for_declaration(result: Dictionary) -> void:
	GcLog.note("battle", "holding the plugin's kill tally for the game's victory declaration")
	var battle := state.pending_battle
	get_tree().create_timer(DECLARATION_WAIT_S).timeout.connect(func():
		if state != null and state.has_pending_battle() and state.pending_battle == battle \
				and _kyber_staged.is_empty():
			GcLog.note("battle", "no victory declaration after %ds — using the kill tally" % int(DECLARATION_WAIT_S))
			_stage_kyber_result(result))


func _stage_log_winner(team: int) -> void:
	if not state.has_pending_battle():
		return
	if not _kyber_staged.is_empty() and int(_kyber_staged.get("winner_team", 0)) != 0:
		return
	GcLog.note("battle", "KYBER log named team %d the round winner — plugin had no score" % team)
	_stage_kyber_result({
		"type": "gc_result",
		"winner_team": team,
		"teams": {},
		"reason": "read from the KYBER log",
		"source": "kyber_log",
	})


func _on_kyber_play_pressed() -> void:
	_sfx_confirm()
	_send_battle()


func _send_team_names(team_one_faction: String) -> void:
	var host_team := 1 if team_one_faction == String(_gc_net.my_faction) else 2
	for pair in [[GcPrefs.my_kyber_name(), host_team], [GcPrefs.friend_kyber_name(), 3 - host_team]]:
		if String(pair[0]).is_empty():
			GcLog.note("kyber", "team not assigned — enter both KYBER names on the Hosting screen")
		else:
			_kyber_link.send_teamname(pair[0], pair[1])


func _send_battle() -> void:
	if not state.has_pending_battle() or _kyber_link == null:
		return
	if _is_net_client():
		return
	var request := Battle.Request.from_dict(state.pending_battle)
	var planet := state.get_planet(request.planet_id)
	var params := KyberBridge.match_params(request, planet, ContentLoader.load_map_catalog(state.campaign_id), _current_seat_faction(), state.two_player)
	if not bool(params["ok"]):
		_notice = String(params["reason"])
		_refresh()
		return

	if bool(params.get("fallback", false)):
		_notice = String(params["reason"])
	var one := String(params["team_one_faction"])
	var attacker_is_one := one == String(request.attacker)
	var bots_t1 := int(params["attacker_bots"]) if attacker_is_one else int(params["defender_bots"])
	var bots_t2 := int(params["defender_bots"]) if attacker_is_one else int(params["attacker_bots"])
	var seat_team := 1 if one == String(_current_seat_faction()) else 2
	var coop_role := String(params.get("coop_role", ""))
	var humans_t1 := 1 if (_gc_net != null or seat_team == 1) else 0
	var humans_t2 := 1 if (_gc_net != null or seat_team == 2) else 0
	if not bool(params.get("botless", false)):
		var reserved := KyberBridge.reserve_human_slots(bots_t1, bots_t2, humans_t1, humans_t2)
		bots_t1 = reserved[0]
		bots_t2 = reserved[1]
	var aim_t1 := float(params["aim_t1"])
	var aim_t2 := float(params["aim_t2"])
	var human_team := 0 if state.two_player else Faction.team_side(_current_seat_faction())
	var defender_team := Faction.team_side(request.defender)

	_kyber_link.clear_level()
	_kyber_match_live = false
	var level_path := String(params["level_path"])

	_kyber_link.set_stop_eor(false)

	if _kyber_link.load_level(level_path, String(params["frostbite_mode"]),
			bots_t1, bots_t2, aim_t1, aim_t2, 0, 0,
			int(params["match_max_s"]), int(params["match_margin"])):
		if state.two_player and _gc_net != null and _gc_net.role == GcNet.Role.HOST:
			_send_team_names(one)
		_kyber_watch.arm(level_path, planet.capturable)
		var atk_label := "%s attacker %s" % [String(request.attacker), _force_label(request, true)]
		var def_label := "%s defender %s" % [String(request.defender), _force_label(request, false)]
		_kyber_link.send_line("label 1 %s" % (atk_label if attacker_is_one else def_label))
		_kyber_link.send_line("label 2 %s" % (def_label if attacker_is_one else atk_label))
		_kyber_link.send_line("humanteam %d" % human_team)
		var boarding := {}
		if planet.capturable and _campaign_has_capital_ship_phase() and String(params["mode_name"]) == "Supremacy":
			var training_t1 := request.attacker_training if attacker_is_one else request.defender_training
			var training_t2 := request.defender_training if attacker_is_one else request.attacker_training
			boarding = KyberBridge.boarding_params(seat_team, _gc_net != null or state.two_player, training_t1, training_t2)
		_kyber_link.send_boarding(boarding)
		_kyber_link.send_line("heroprob %s" % str(snappedf(float(params["hero_probability"]), 0.01)))
		if String(params["frostbite_mode"]) in ["Mode9", "ModeDefend"]:
			_kyber_link.send_line("coopdef %d" % defender_team)
		_kyber_awaiting = {
			"level": level_path,
			"planet": String(params.get("map_name", planet.display_name)),
			"mode_name": String(params["mode_name"]),
			"deadline_ms": Time.get_ticks_msec() + 16000,
		}
		_notice = "Sent \"%s\" to SWBF2 — waiting for the match to load…" % \
			_battle_headline(request, planet, String(params.get("map_name", "")), String(params.get("mode_name", "")))
		GcLog.note("battle", "requested %s — %s / %s | bots t1/t2 %d/%d | aim t1/t2 %.2f/%.2f | human T%d" % [
			planet.display_name, params["frostbite_mode"], level_path,
			bots_t1, bots_t2, aim_t1, aim_t2, human_team
		])
		_gc_chat(_battle_briefing_line(request, planet))
		get_tree().create_timer(13.0).timeout.connect(func():
			if is_instance_valid(self) and _kyber_link != null and _kyber_link.is_online():
				_kyber_link.start_match())
	else:
		_notice = "KYBER link is not connected yet."
	_refresh()


func _poll_kyber_await() -> void:
	if _kyber_link == null:
		return
	var want := String(_kyber_awaiting.get("level", ""))
	var target := _kyber_await_target()

	if want != "" and String(_kyber_link.last_level.get("map", "")) == want and not _kyber_awaiting.is_empty():
		_kyber_battle_is_live(want)
		return

	var evt := _kyber_link.take_event()
	while not evt.is_empty():
		match String(evt.get("type", "")):
			"load_ack":
				if not bool(evt.get("running", true)):
					_kyber_await_failed("SWBF2 isn't in a match. Start it as %s, then click Play in KYBER again." % target)
			"load_failed":
				_kyber_await_failed(String(evt.get("reason",
					"SWBF2 didn't switch to %s. If you're hosting, click Play again." % target)))
		evt = _kyber_link.take_event()

	if _kyber_awaiting.is_empty():
		return
	if want != "" and String(_kyber_link.last_level.get("map", "")) == want:
		_kyber_battle_is_live(want)
	elif Time.get_ticks_msec() >= int(_kyber_awaiting.get("deadline_ms", 0)):
		_kyber_await_failed("No word from SWBF2. Start the match as %s, play it, then report the winner below." % target)


func _kyber_battle_is_live(map: String) -> void:
	_kyber_watch.confirm_live(map)
	_kyber_awaiting = {}
	_kyber_match_live = true
	if _battle_is_coop():
		_coop_result_armed = true
		_coop_result_unlock_ms = Time.get_ticks_msec() + COOP_RESULT_HOLD_MS
	_notice = "Battle live in SWBF2 — play the round."
	GcLog.note("battle", "KYBER switched to %s — battle is live" % map)
	if DisplayServer.get_name() != "headless":
		_enter_battle_view()
	_refresh()


func _kyber_await_target() -> String:
	var p := String(_kyber_awaiting.get("planet", "the target world"))
	var m := String(_kyber_awaiting.get("mode_name", ""))
	return "%s — %s" % [p, m] if m != "" else p


func _kyber_await_failed(msg: String) -> void:
	if _kyber_awaiting.is_empty():
		return
	_kyber_awaiting = {}
	_notice = msg
	GcLog.note("battle", "battle did not start — %s" % msg)
	_refresh()


func _battle_headline(request: Battle.Request, planet: Planet, map_name: String, mode_name: String = "") -> String:
	if planet.capturable:
		return "Battle for %s" % planet.display_name
	var place := map_name.split(" — ")[0].strip_edges()
	var is_ship := mode_name.to_lower().contains("co-op") or map_name.to_lower().contains("co-op")
	if not is_ship:
		if place == "" or place == map_name:
			place = planet.display_name
		return "Battle at %s" % place
	if place == "" or place == map_name:
		place = "%s capital ship" % Faction.sentence_name(request.defender)
	return ("Defend the %s" % place) if _current_seat_faction() == request.defender else "Board the %s" % place


func _battle_parts(request: Battle.Request, planet: Planet) -> Dictionary:
	var brief := KyberBridge.build_briefing(request, planet, ContentLoader.load_map_catalog(state.campaign_id),
		_current_seat_faction(), _is_offline())
	return {
		"headline": _battle_headline(request, planet, String(brief["map_name"]), String(brief.get("mode_name", ""))),
		"map": String(brief["map_name"]),
		"mode": String(brief.get("mode_name", "")),
		"att_bots": int(brief["attacker_bots"]),
		"def_bots": int(brief["defender_bots"]),
		"atk_level": request.attacker_reinforcement + 1,
		"def_level": (request.defender_reinforcement + 1) if request.defender_fleet_strength > 0 else 0,
		"attacker": String(request.attacker),
		"defender": String(request.defender),
	}


func _level_text(level: int) -> String:
	return "Level %d" % level if level > 0 else "Garrison"


func _battle_info_bbcode(parts: Dictionary) -> String:
	return "[color=#%s]%s - %s - %dv%d - %s vs %s[/color]" % [
		Tokens.WARNING.to_html(false), String(parts.get("headline", "")), String(parts.get("map", "")),
		int(parts.get("att_bots", 0)), int(parts.get("def_bots", 0)),
		_level_text(int(parts.get("atk_level", 1))), _level_text(int(parts.get("def_level", 0)))]


func _online_match_text(parts: Dictionary) -> String:
	if parts.is_empty():
		return "No battle yet."
	var gold := Tokens.WARNING.to_html(false)
	var lines := PackedStringArray()
	lines.append("[b]Mode:[/b] [color=#%s][b]%s[/b][/color]      [b]Map:[/b] [color=#%s][b]%s[/b][/color]" % [
		gold, String(parts.get("mode", "")), gold, String(parts.get("map", ""))])
	lines.append("")
	lines.append("[b]Team size:[/b] [color=#%s]%dv%d[/color]" % [gold, int(parts.get("att_bots", 0)), int(parts.get("def_bots", 0))])
	for pair in [["attacker", "atk_level", "Attacking"], ["defender", "def_level", "Defending"]]:
		var who := StringName(parts.get(pair[0], ""))
		lines.append("[b]%s:[/b] [color=#%s]%s - %s[/color]" % [pair[2], _owner_color(who).to_html(false),
			Faction.display_name(who), _level_text(int(parts.get(pair[1], 0)))])
	return "\n".join(lines)


func _battle_briefing_line(request: Battle.Request, planet: Planet) -> String:
	var atk_level := "Level %d" % (request.attacker_reinforcement + 1)
	var def_level := "Level %d" % (request.defender_reinforcement + 1) 		if request.defender_fleet_strength > 0 else "garrison"
	var levels := " (%s vs %s)" % [atk_level, def_level]
	if not planet.capturable:
		var brief := KyberBridge.build_briefing(request, planet, ContentLoader.load_map_catalog(state.campaign_id), _current_seat_faction())
		return _battle_headline(request, planet, String(brief["map_name"]), String(brief.get("mode_name", ""))) + levels
	var stake := ""
	if planet.capital_faction != &"":
		stake = ", the %s homeworld" % _faction_adjective(planet.capital_faction)
	return "%s attacks %s%s%s" % [Faction.sentence_name(request.attacker), planet.display_name, stake, levels]


func _faction_adjective(faction: StringName) -> String:
	match faction:
		Faction.REPUBLIC:
			return "Republic"
		Faction.SEPARATIST:
			return "Separatist"
		Faction.EMPIRE:
			return "Imperial"
		Faction.REBELLION:
			return "Rebel"
	return Faction.short_name(faction)


func _enter_battle_view() -> void:
	if not is_instance_valid(self) or _kyber_link == null or not _kyber_link.is_online():
		return
	_battle_active = true
	_update_music()


func _exit_battle_view() -> void:
	_battle_active = false
	_update_music()


func _end_kyber_match(winner_team: int) -> void:
	if _kyber_link == null or not _kyber_link.is_online():
		return
	_kyber_link.end_match(winner_team)
	_notice = "Told KYBER to end the match."
	GcLog.note("battle", "end match requested (winner %s)" % ("by score" if winner_team == 0 else str(winner_team)))
	_refresh()


func _on_kyber_apply_pressed() -> void:
	_sfx_confirm()
	if _apply_staged_result():
		_clear_selection()
	_refresh()


func _apply_staged_result() -> bool:
	if _kyber_staged.is_empty() or not state.has_pending_battle():
		return false
	if _is_net_client():
		return false
	var request := Battle.Request.from_dict(state.pending_battle)
	var report := BattleResultParser.parse(JSON.stringify(_kyber_staged), request, _pending_team_one())
	if report.result == null:
		_notice = "Couldn't read the KYBER result: %s" % report.note
		return false
	GcLog.note("battle", "applied — %s won" % Faction.display_name(report.result.victor))
	_notice = ""
	_reset_kyber_battle_state()
	if _battle_active:
		_exit_battle_view()
	TurnResolver.resolve_player_battle(state, report.result)
	_gc_net_broadcast()
	return true


const CHAT_PREFIX := "GALACTIC CONQUEST: "
const CHAT_MAX_LEN := 112
func _gc_chat(body: String) -> void:
	if _kyber_link == null or not _kyber_link.is_online():
		return
	var line := CHAT_PREFIX + body.strip_edges()
	if line.length() > CHAT_MAX_LEN:
		var cut := line.left(CHAT_MAX_LEN - 1)
		var sp := cut.rfind(" ")
		line = (cut.left(sp) if sp > CHAT_PREFIX.length() + 10 else cut) + "…"
	_kyber_link.send_line("say " + line)


func _result_chat_line() -> String:
	var winner_team := int(_kyber_staged.get("winner_team", 0))
	if winner_team == 0:
		return "KYBER can't read co-op results — log the winner in GC." if _battle_is_coop() 			else "No winner detected — the commander reports it in GC."
	var req := Battle.Request.from_dict(state.pending_battle)
	var planet := state.get_planet(req.planet_id)
	var winner: StringName = _pending_team_one() if winner_team == 1 else Faction.opponent(_pending_team_one())
	var who := Faction.sentence_name(winner)
	var place := planet.display_name if planet != null else "the system"
	if planet != null and planet.capital_faction != &"" and planet.capital_faction == Faction.opponent(winner):
		return "%s WINS THE %s!" % [who.to_upper(), _campaign_war_name()]
	if planet != null and not planet.capturable:
		return "%s wins the space battle over %s." % [who, place]
	if bool(_kyber_staged.get("loser_retreats", false)):
		var outcome := "takes" if winner == req.attacker else "holds"
		return "%s still %s %s. Enemy fleet retreats - next move is in Galactic Conquest." % [who, outcome, place]
	if winner == req.attacker:
		return "%s wins and now controls %s!" % [who, place]
	return "%s holds %s — the assault is repelled." % [who, place]


func _result_ends_campaign() -> bool:
	if _kyber_staged.is_empty() or not state.has_pending_battle():
		return false
	var winner_team := int(_kyber_staged.get("winner_team", 0))
	if winner_team == 0:
		return false
	var req := Battle.Request.from_dict(state.pending_battle)
	var planet := state.get_planet(req.planet_id)
	if planet == null or planet.capital_faction == &"":
		return false
	var winner: StringName = _pending_team_one() if winner_team == 1 else Faction.opponent(_pending_team_one())
	return planet.capital_faction == Faction.opponent(winner)


func _campaign_war_name() -> String:
	if _is_cross():
		return "GALACTIC WAR"
	match state.campaign_id:
		&"clone_wars":
			return "CLONE WARS"
		&"galactic_civil_war":
			return "GALACTIC CIVIL WAR"
		&"sequel_era":
			return "GALACTIC WAR"
	return "CAMPAIGN"


func _stage_ship_failure(winner_team: int) -> void:
	_stage_kyber_result({"type": "gc_result", "winner_team": winner_team, "mode": "Mode1",
		"source": "kyber_log", "loser_retreats": true})


const CHAT_GAP_S := 6.0
var _ship_chat := ""


func _say_later(line: String) -> void:
	if line == "":
		return
	await get_tree().create_timer(CHAT_GAP_S).timeout
	_gc_chat(line)


func _describe_staged_result() -> String:
	var teams: Dictionary = _kyber_staged.get("teams", {})
	var t1: Dictionary = teams.get("1", {})
	var t2: Dictionary = teams.get("2", {})
	var s1 := int(t1.get("score", 0))
	var s2 := int(t2.get("score", 0))
	var k1 := int(t1.get("kills", 0))
	var k2 := int(t2.get("kills", 0))
	var tally := ""
	if s1 != 0 or s2 != 0:
		tally = "%d–%d" % [s1, s2]
	elif k1 != 0 or k2 != 0:
		tally = "%d–%d kills" % [k1, k2]
	var winner_team := int(_kyber_staged.get("winner_team", 0))
	if winner_team == 0:
		return "no clear winner%s — use the manual buttons" % ((" (%s)" % tally) if tally != "" else "")
	var who := Faction.sentence_name(_pending_team_one()) if winner_team == 1 		else Faction.sentence_name(Faction.opponent(_pending_team_one()))
	if bool(_kyber_staged.get("loser_retreats", false)):
		return "%s won, the enemy fleet escaped" % who
	if String(_kyber_staged.get("source", "")) == "kyber_log" or tally == "":
		return "%s won" % who
	return "%s won (%s)" % [who, tally]


func _on_kyber_connect_pressed() -> void:
	if _kyber_link == null:
		return
	_notice = ""
	if _can_restart_server():
		_sfx_confirm()
		_restart_server()
		return
	if not KyberPluginInstaller.kyber_running():
		var path := KyberPluginInstaller.configured_launcher_path()
		if path.is_empty():
			path = KyberPluginInstaller.detect_launcher()
		var res := KyberPluginInstaller.launch(path)
		if bool(res.get("ok", false)):
			_notice = "KYBER is starting with the GC plugin.\nHost a server with mods in KYBER. GC will connect."
		else:
			_notice = String(res.get("reason", "Couldn't start KYBER — use KYBER Setup…"))
	elif KyberPluginInstaller.gc_kyber_running():
		_kyber_link.connect_to()
		_notice = "KYBER already has the GC plugin. Click Host in KYBER — GC will connect."
	else:
		_kyber_link.connect_to()
		_notice = ("Reconnecting… Make sure you are Hosting an active server through KYBER. "
			+ "If you already are, restart KYBER with the GC plugin under Settings → KYBER Setup…")
	_refresh()


func _publish_to_spectators() -> void:
	if _relay == null or _relay.role != GcRelay.Role.HOST or _watching:
		return
	if state == null or is_instance_valid(_start_screen) or _ai_opening_seed >= 0:
		return
	var view := SpectatorView.from_state(state)
	if state.has_pending_battle():
		var request := Battle.Request.from_dict(state.pending_battle)
		var planet := state.get_planet(request.planet_id)
		if planet != null:
			(view["battle"] as Dictionary)["info"] = _battle_parts(request, planet)
	_relay.publish(view)


func _start_sharing() -> bool:
	if _relay != null and _relay.role == GcRelay.Role.HOST:
		return false
	if GcRelay.normalise_base(GcPrefs.relay_url()).is_empty():
		return false
	if _relay != null:
		_relay.close()
	_relay = GcRelay.new()
	_relay.start_host(GcPrefs.relay_url())
	return true


func _stop_sharing() -> void:
	if _relay != null:
		_relay.close()
		_relay = null


func _poll_relay() -> void:
	if _relay == null:
		return
	_relay.poll()
	if _relay.role == GcRelay.Role.WATCHER:
		var view := _relay.take_view()
		if not view.is_empty():
			_apply_watched_view(view)
	if is_instance_valid(_relay_status):
		_relay_status.text = _relay_status_text()


func _relay_status_text() -> String:
	if _relay == null:
		return ""
	if not _relay.connected:
		return "Connecting to the relay…"
	if _relay.role == GcRelay.Role.HOST:
		return "Sharing — %d watching" % _relay.watchers
	return "Connected." if _watching else "Connected — waiting for the host to share the map…"


func _apply_watched_view(view: Dictionary) -> void:
	if not SpectatorView.is_readable(view):
		_notice = "The host is running a different version of Galactic Conquest."
		return
	var campaign := StringName(view.get("campaign_id", ""))
	var def: CampaignDef = null
	for c in ContentLoader.load_campaigns():
		if c.id == campaign:
			def = c
	if def == null:
		return
	var rebuild := not _watching or state.campaign_id != campaign
	var seen := SpectatorView.apply(
		ContentLoader.new_campaign(campaign, def.light_side, 1, Difficulty.DEFAULT, false), view)
	_watch_battle = view.get("battle", {})
	_watch_victor = StringName(view.get("victor", Faction.NEUTRAL))
	if not _watching:
		_watching = true
		for node in [_start_screen, _difficulty_modal, _relay_modal]:
			if is_instance_valid(node):
				node.queue_free()
		_start_screen = null
		_difficulty_modal = null
	state = seen
	_ai_opening_seed = -1
	if rebuild:
		_clear_selection()
		_rebuild_map_for_campaign()
	_layout_topbar()
	_refresh()


func _refresh_watching() -> void:
	_set_turn_title()
	var lines := PackedStringArray()
	if _watch_victor != Faction.NEUTRAL:
		lines.append("[b]%s wins the war[/b]" % Faction.display_name(_watch_victor))
	elif not _watch_battle.is_empty():
		var where := state.get_planet(StringName(_watch_battle.get("planet_id", "")))
		if _watch_battle.has("info"):
			lines.append(_battle_info_bbcode(_watch_battle["info"]))
		else:
			lines.append("[b]Battle[/b] — %s attacks %s" % [
				Faction.display_name(StringName(_watch_battle.get("attacker", ""))),
				where.display_name if where != null else "an unknown world"])
	else:
		lines.append("[b]Watching[/b] — %s to move" % Faction.display_name(state.active_faction))
	var inspected := state.get_planet(_inspect_id) if _inspect_id != &"" else null
	lines.append(_inspect_text(inspected) if inspected != null else "Settings, then Spectators, to leave.")
	_panel_body.text = "\n".join(lines)
	_row_mouse.visible = false
	_row_battle.visible = false
	_battle_box.visible = false
	for c in _battle_box.get_children():
		(c as Control).visible = false
	_pad_bar.visible = false
	_pad_upgrade_bar.visible = false
	for b in [_end_turn_button, _buy_button, _reinforce_button, _training_button, _cancel_button]:
		b.visible = false
	_center_body()
	_layout_topbar()
	queue_redraw()


func _relay_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", Tokens.TEXT_DIM)
	return l


func _relay_address_field(body: VBoxContainer) -> LineEdit:
	body.add_child(_relay_label("Relay address"))
	var field := LineEdit.new()
	field.text = GcPrefs.relay_url()
	field.placeholder_text = "gc-relay.yourname.workers.dev"
	body.add_child(field)
	return field


func _open_relay_modal(title: String) -> VBoxContainer:
	if is_instance_valid(_relay_modal):
		_relay_modal.queue_free()
	var shell := _modal_overlay(title, Vector2(520, 420), false, false, true)
	_relay_modal = shell["overlay"]
	return shell["body"]


func _on_spectators_pressed() -> void:
	if is_instance_valid(_start_screen) and not _watching:
		_open_watch_modal()
		return
	var body := _open_relay_modal("Spectators")
	var close := Button.new()
	close.text = "Close"
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func():
		_sfx_cancel()
		_relay_modal.queue_free())
	if _watching:
		body.add_child(_relay_label("You're watching someone else's war."))
		var leave := Button.new()
		leave.text = "Stop watching"
		leave.pressed.connect(func():
			_relay.close()
			get_tree().reload_current_scene())
		body.add_child(leave)
	elif _is_net_client():
		body.add_child(_relay_label("Only the host of an online game can share it."))
	elif _relay != null and _relay.role == GcRelay.Role.HOST:
		body.add_child(_relay_label("Spectator code — they see who holds each world, where fleets are, "
			+ "and where battles happen. Never credits, strength or upgrades."))
		var code := LineEdit.new()
		code.text = _relay.code
		code.editable = false
		code.alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(code)
		var copy := Button.new()
		copy.text = "Copy code"
		copy.pressed.connect(func():
			_sfx_confirm()
			DisplayServer.clipboard_set(_relay.code))
		body.add_child(copy)
		_relay_status = _relay_label(_relay_status_text())
		body.add_child(_relay_status)
		var stop := Button.new()
		stop.text = "Stop sharing"
		stop.pressed.connect(func():
			_sfx_cancel()
			_stop_sharing()
			_relay_modal.queue_free())
		body.add_child(stop)
	else:
		body.add_child(_relay_label("Share a read-only view of this war. Nobody connects to your PC, "
			+ "so no port forwarding is needed."))
		var address := _relay_address_field(body)
		var start := Button.new()
		start.text = "Share this war"
		start.pressed.connect(func():
			if GcRelay.normalise_base(address.text).is_empty():
				_sfx_cancel()
				return
			_sfx_confirm()
			GcPrefs.set_relay_url(address.text)
			_start_sharing()
			_publish_to_spectators()
			_on_spectators_pressed())
		body.add_child(start)
	body.add_child(close)


func _open_watch_modal() -> void:
	var body := _open_relay_modal("Watch a Game")
	var address := _relay_address_field(body)
	body.add_child(_relay_label("Spectator code"))
	var code := LineEdit.new()
	code.placeholder_text = "8 characters"
	body.add_child(code)
	var watch := Button.new()
	watch.text = "Watch"
	body.add_child(watch)
	_relay_status = _relay_label("")
	body.add_child(_relay_status)
	watch.pressed.connect(func():
		var wanted := GcRelay.normalise_code(code.text)
		if wanted.is_empty() or GcRelay.normalise_base(address.text).is_empty():
			_sfx_cancel()
			_relay_status.text = "Enter the relay address and the 8-character code."
			return
		_sfx_confirm()
		GcPrefs.set_relay_url(address.text)
		_relay = GcRelay.new()
		_relay.start_watch(address.text, wanted))
	var close := Button.new()
	close.text = "Back"
	close.pressed.connect(func():
		_sfx_cancel()
		if _relay != null and not _watching:
			_relay.close()
			_relay = null
		_relay_modal.queue_free())
	body.add_child(close)


func _inspect_text(p: Planet) -> String:
	var me := _current_seat_faction()
	var fleets: Array = state.fleets_at(p.id)
	var line := ""
	if not fleets.is_empty():
		var parts := PackedStringArray()
		for f: Fleet in fleets:
			if f.owner == me and not _watching:
				parts.append(_fleet_label(f))
			else:
				parts.append("%s fleet" % Faction.short_name(f.owner))
		line = " · ".join(parts)
	var head := "[b]%s[/b]" % p.display_name
	if p.capturable and p.owner != Faction.NEUTRAL:
		var color: Color = _owner_color(p.owner) if _watching else (OWN_WORLD if p.owner == me else ENEMY_WORLD)
		head = "[color=#%s]%s[/color]" % [color.to_html(false), head]
	return head if line == "" else head + "\n" + line


const OWN_WORLD := Color(0.36, 0.66, 1.0)
const ENEMY_WORLD := Color(1.0, 0.38, 0.32)


func _fleet_selectable(f: Fleet) -> bool:
	return f.owner == _current_seat_faction() and f.owner == state.active_faction and not f.has_moved \
		and not state.has_pending_battle() and not state.is_over() and _ai_opening_seed < 0


func _fleet_label(f: Fleet) -> String:
	var text := "Level %d" % (f.reinforcement_tier + 1)
	if f.combat_training_level > 0:
		text += " · Training %s" % _roman(f.combat_training_level)
	return text


func _draw_gear(button: Button) -> void:
	var lit := button.is_hovered() or button.has_focus()
	var color := Tokens.TEXT if lit else Tokens.TEXT_DIM
	var centre := button.size * 0.5
	var outline := PackedVector2Array()
	const TEETH := 8
	for i in TEETH:
		var base := TAU * i / TEETH
		for point: Vector2 in [Vector2(-0.34, 10.0), Vector2(-0.19, 14.0), Vector2(0.19, 14.0), Vector2(0.34, 10.0)]:
			outline.append(centre + Vector2.from_angle(base + point.x) * point.y)
	outline.append(outline[0])
	button.draw_polyline(outline, color, 1.6, true)
	button.draw_arc(centre, 4.5, 0.0, TAU, 32, color, 1.6, true)


func _build_credits_badge() -> void:
	_credits_badge = VBoxContainer.new()
	_credits_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_badge.position = Vector2(Tokens.SPACE_4, 0.0)
	if is_instance_valid(_bottombar):
		_bottombar.add_child(_credits_badge)
	else:
		add_child(_credits_badge)
	var cap := Label.new()
	cap.text = "CREDITS"
	cap.add_theme_font_override("font", Tokens.FONT_MEDIUM)
	cap.add_theme_font_size_override("font_size", 11)
	cap.add_theme_color_override("font_color", Tokens.TEXT_DIM)
	_credits_badge.add_child(cap)
	_credits_value = Label.new()
	_credits_value.add_theme_font_override("font", Tokens.FONT_HEAVY)
	_credits_value.add_theme_font_size_override("font_size", 30)
	_credits_value.add_theme_color_override("font_color", Tokens.WARNING)
	_credits_badge.add_child(_credits_value)
	_credits_income = Label.new()
	_credits_income.add_theme_font_override("font", Tokens.FONT_BOOK)
	_credits_income.add_theme_font_size_override("font_size", Tokens.FONT_SIZE_SMALL)
	_credits_income.add_theme_color_override("font_color", Tokens.TEXT_DIM)
	_credits_badge.add_child(_credits_income)


func _update_credits_badge() -> void:
	if _credits_badge == null or state == null:
		return
	_credits_badge.visible = not _watching
	var me := _current_seat_faction()
	_credits_value.text = str(int(state.credits.get(me, 0)))
	_credits_income.text = "+%d / turn" % state.income_for(me)


func _set_turn_title() -> void:
	var active := state.active_faction
	if _turn_icon != null:
		_turn_icon.texture = FACTION_INSIGNIA.get(active, null)
		var mat := _turn_icon.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("tint", _owner_color(active))
	if _turn_label != null:
		var yours := active == _current_seat_faction()
		_turn_label.text = "TURN %d" % state.turn
		if _gc_net != null and yours and not state.is_over():
			_turn_label.text += " · YOUR TURN"
		var col := Tokens.WARNING if _gc_net != null and yours else Tokens.TEXT_DIM
		_turn_label.add_theme_color_override("font_color", col)
	if _turn_box != null:
		_turn_box.tooltip_text = "Turn %d — %s" % [state.turn, Faction.display_name(active)]
	_panel_title.visible = false
	_update_window_title()


func _update_window_title() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var who := "Watching" if _watching else Faction.display_name(_current_seat_faction())
	var title := "Galactic Conquest — %s — Turn %d" % [who, state.turn]
	if is_instance_valid(_start_screen) and not _watching:
		title = "Galactic Conquest"
	if get_window().title != title:
		get_window().title = title


func _planet_name(planet_id: StringName) -> String:
	var p := state.get_planet(planet_id)
	if p == null:
		return String(planet_id)
	return p.display_name if p.capturable else "%s (hyperlane)" % p.display_name


func _planet_at(point: Vector2) -> Planet:
	var best: Planet = null
	var best_d := INF
	for p: Planet in state.planets.values():
		var d := point.distance_to(_screen_position(p))
		if d <= _screen_radius(p) + 6.0 and d < best_d:
			best = p
			best_d = d
	return best


func _screen_position(planet: Planet) -> Vector2:
	if _camera == null or not _planet_nodes.has(planet.id):
		return Vector2.ZERO
	return _camera.unproject_position((_planet_nodes[planet.id] as Node3D).global_position)


func _screen_radius(planet: Planet) -> float:
	if _camera == null or not _planet_nodes.has(planet.id):
		return 12.0
	var node: Node3D = _planet_nodes[planet.id]
	var span := (PLANET_GLOW if planet.capturable else STAR_GLOW) * 0.42 * node.scale.x
	var edge := node.global_position + _camera.global_transform.basis.x * span
	var r := _screen_position(planet).distance_to(_camera.unproject_position(edge))
	return clampf(r, 5.0, 400.0)


func _show_victory_modal(winner: StringName, title_text: String, body_text: String) -> void:
	if _victory_modal_shown_for == winner:
		return
	if is_instance_valid(_victory_modal):
		_victory_modal.queue_free()
	_victory_modal_shown_for = winner

	var shell := _modal_overlay(title_text, Vector2(520, 600), true)
	_victory_modal = shell["overlay"]
	var victory_overlay: Control = shell["overlay"]
	victory_overlay.set_meta("controller_cancel", func():
		if is_instance_valid(victory_overlay):
			victory_overlay.queue_free()
		if _victory_modal == victory_overlay:
			_victory_modal = null)
	var col: VBoxContainer = shell["body"]
	if col.get_child_count() > 0 and col.get_child(0) is Label:
		(col.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var summary := Label.new()
	summary.text = body_text
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(summary)

	var turns := Label.new()
	turns.text = "%d turn%s" % [state.turn, "" if state.turn == 1 else "s"]
	turns.add_theme_color_override("font_color", Tokens.TEXT_DIM)
	turns.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(turns)

	var stats := GridContainer.new()
	stats.columns = 3
	stats.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stats.add_theme_constant_override("h_separation", int(Tokens.SPACE_4))
	stats.add_theme_constant_override("v_separation", int(Tokens.SPACE_1))
	col.add_child(stats)

	var add_cell := func(text: String, dim: bool = false):
		var l := Label.new()
		l.text = text
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if dim:
			l.add_theme_color_override("font_color", Tokens.TEXT_DIM)
		stats.add_child(l)

	add_cell.call("", true)
	for f in _campaign_factions():
		add_cell.call(Faction.short_name(f).to_upper(), true)

	add_cell.call("Battles won", true)
	for f in _campaign_factions():
		add_cell.call(str(state.battles_won_by(f)))

	add_cell.call("Battles lost", true)
	for f in _campaign_factions():
		add_cell.call(str(state.battles_lost_by(f)))

	add_cell.call("Worlds captured", true)
	for f in _campaign_factions():
		add_cell.call(str(state.worlds_captured_by(f)))

	add_cell.call("Worlds held", true)
	for f in _campaign_factions():
		add_cell.call(str(state.planets_owned_by(f).size()))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", int(Tokens.SPACE_3))
	col.add_child(buttons)

	var new_campaign_button := Button.new()
	new_campaign_button.text = "New Campaign"
	new_campaign_button.pressed.connect(func():
		_sfx_confirm()
		if is_instance_valid(_victory_modal):
			_victory_modal.queue_free()
		_victory_modal = null
		_on_difficulty_pressed())
	buttons.add_child(new_campaign_button)


func _release_input_after_match() -> void:
	if _controller != null and not _kyber_staged.is_empty():
		GcLog.note("input", "match over - mouse and keyboard re-enabled (mode was %d)" % _controller.mode)
		_controller.release_to_mouse()
		_set_mouse_ui_enabled(true)


func _on_input_mode_changed(new_mode: int) -> void:
	if state != null and state.has_pending_battle():
		GcLog.note("input", "input mode -> %d (focused %s)" % [new_mode, str(_window_focused)])
	if new_mode == ControllerDevice.Mode.GAMEPAD:
		if _ui_layers.is_empty() and state != null and _window_focused:
			var hovered := get_viewport().gui_get_hovered_control()
			if hovered == null or hovered == self:
				var hover := _planet_at(get_global_mouse_position())
				if hover != null:
					_pad_cursor_id = hover.id
					_map_cursor.set_current(hover.id)
					_inspect_id = hover.id
		_hover_id = &""
		_keyboard_map_nav = false
		mouse_default_cursor_shape = Control.CURSOR_ARROW
		_set_mouse_ui_enabled(false)
		if not _ui_layers.is_empty():
			var layer: Control = _ui_layers.back()["control"]
			var focus := get_viewport().gui_get_focus_owner()
			if focus == null or not layer.is_ancestor_of(focus) or not focus.is_visible_in_tree():
				_focus_first_in(layer)
		elif state != null and state.has_pending_battle():
			_pad_last_region = "bar"
		else:
			_pad_last_region = "map"
			_pad_menu = "main"
			_pad_upgrade_index = 0
			_focus_map()
		_pad_sync_battle_focus.call_deferred()
		queue_redraw()
	else:
		_reset_pad_state()
		_set_mouse_ui_enabled(true)
		_pad_menu = "main"
		_pad_upgrade_index = 0
		queue_redraw()
	_apply_cursor_visibility()
	_refresh()


func _apply_cursor_visibility() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var pad := _controller != null and _controller.mode == ControllerDevice.Mode.GAMEPAD
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if pad else Input.MOUSE_MODE_VISIBLE


func _on_controller_family_changed(_family: int) -> void:
	_refresh_controls_modal()
	_refresh()


func _on_controller_connection_changed(_connected: bool, _device: int, _device_name: String) -> void:
	_refresh_controls_modal()
	_refresh()


func _set_mouse_ui_enabled(enabled: bool) -> void:
	if enabled:
		for c in _mouse_filters.keys():
			if is_instance_valid(c):
				(c as Control).mouse_filter = int(_mouse_filters[c])
		_mouse_filters.clear()
		for b in _mouse_hover_colors.keys():
			if is_instance_valid(b):
				(b as Button).add_theme_color_override("font_hover_color", _mouse_hover_colors[b])
		_mouse_hover_colors.clear()
		if theme != null and _theme_button_hover != null:
			theme.set_stylebox("hover", "Button", _theme_button_hover)
		return
	if theme != null and _theme_button_normal != null:
		theme.set_stylebox("hover", "Button", _theme_button_normal)
	var all: Array[Control] = []
	_collect_all_controls(get_tree().root, all)
	for c: Control in all:
		if c.mouse_filter != Control.MOUSE_FILTER_IGNORE and not _mouse_filters.has(c):
			_mouse_filters[c] = c.mouse_filter
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if c is Button and not _mouse_hover_colors.has(c):
			var b := c as Button
			_mouse_hover_colors[b] = b.get_theme_color("font_hover_color")
			var normal_col := b.get_theme_color("font_disabled_color") if b.disabled \
				else b.get_theme_color("font_color")
			b.add_theme_color_override("font_hover_color", normal_col)


func _pad_process(delta: float) -> void:
	if _controller == null or _controller.mode != ControllerDevice.Mode.GAMEPAD:
		return
	if not _window_focused or state == null or _controller.active_device < 0 or _controller.block_pad:
		return
	if DisplayServer.get_name() != "headless" and not get_window().has_focus():
		return
	if not _ui_layers.is_empty() or state.has_pending_battle():
		return
	if _pad_menu == "upgrades":
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null and focus.is_visible_in_tree():
		return
	_pad_handle_stick(delta)
	if not _ui_layers.is_empty():
		return
	_pad_handle_triggers(delta)
	_pad_handle_right_stick(delta)


func _pad_sync_battle_focus() -> void:
	if _controller == null or _controller.mode != ControllerDevice.Mode.GAMEPAD:
		return
	if state == null or not state.has_pending_battle():
		_pad_auto_focused_battle = ""
		return
	if not _ui_layers.is_empty() or _battle_intro_playing():
		return
	var battle_id := String(state.pending_battle.get("id", ""))
	if battle_id == _pad_auto_focused_battle:
		return
	if _focus_bar_first():
		_pad_auto_focused_battle = battle_id


func _pad_handle_stick(delta: float) -> void:
	var device := _controller.active_device
	var raw := Vector2.ZERO
	var dpad := Vector2.ZERO
	if device >= 0:
		raw = Vector2(
			Input.get_joy_axis(device, JOY_AXIS_LEFT_X),
			Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
		if Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_LEFT):
			dpad.x -= 1.0
		if Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_RIGHT):
			dpad.x += 1.0
		if Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_UP):
			dpad.y -= 1.0
		if Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_DOWN):
			dpad.y += 1.0
	var dpad_pressed := dpad != Vector2.ZERO
	if dpad_pressed and not _pad_dpad_held:
		_pad_axis_armed = true
		_pad_repeat_wait = 0.0
	_pad_dpad_held = dpad_pressed
	var active := raw.length() >= 0.55 or dpad != Vector2.ZERO
	if not active:
		if raw.length() < 0.45:
			_pad_repeat_dir = Vector2.ZERO
			_pad_axis_armed = true
		_pad_repeat_wait = 0.0
		return
	var dir := dpad if dpad != Vector2.ZERO else raw
	var major := maxf(absf(dir.x), absf(dir.y))
	var minor := minf(absf(dir.x), absf(dir.y))
	if minor >= major * 0.6 and (dpad != Vector2.ZERO or minor >= 0.4):
		dir = Vector2(signf(dir.x), signf(dir.y)).normalized()
	elif absf(dir.x) >= absf(dir.y):
		dir = Vector2(signf(dir.x), 0.0)
	else:
		dir = Vector2(0.0, signf(dir.y))
	if _pad_axis_armed:
		_pad_move_cursor(dir)
		_pad_axis_armed = false
		_pad_repeat_dir = dir
		_pad_repeat_wait = 0.35
		return
	if dir.dot(_pad_repeat_dir) < 0.9:
		if dpad_pressed:
			_pad_move_cursor(dir)
			_pad_repeat_dir = dir
			_pad_repeat_wait = 0.35
			return
		_pad_repeat_wait -= delta
		if _pad_repeat_wait <= 0.0:
			_pad_move_cursor(dir)
			_pad_repeat_dir = dir
			_pad_repeat_wait = 0.18
		return
	_pad_repeat_wait -= delta
	if _pad_repeat_wait <= 0.0:
		_pad_move_cursor(dir)
		_pad_repeat_wait = 0.12


func _pad_handle_triggers(delta: float) -> void:
	var device := _controller.active_device
	if device < 0:
		return
	var rt := maxf(0.0, Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT))
	var lt := maxf(0.0, Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT))
	if rt < 0.08:
		rt = 0.0
	if lt < 0.08:
		lt = 0.0
	var change := (rt - lt) * PAD_ZOOM_RATE * delta
	if absf(change) < 0.00001:
		return
	var new_target := clampf(_view_zoom_target + change, 0.0, 1.0)
	if is_equal_approx(new_target, _view_zoom_target):
		return
	if change > 0.0 and _pad_cursor_id != &"":
		var p := state.get_planet(_pad_cursor_id) if state != null else null
		if p != null:
			_zoom_target_pos_raw = _planet_world_pos(p)
	_view_zoom_target = new_target
	_zoom_planet_id = &""
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()


func _pad_handle_right_stick(delta: float) -> void:
	if _zoom_t < 0.02:
		return
	var device := _controller.active_device
	if device < 0:
		return
	var v := Vector2(
		Input.get_joy_axis(device, JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y))
	if v.length() < 0.20:
		return
	_pan_view(Vector2(-v.x, -v.y) * 900.0 * delta)


func _pad_move_cursor(direction: Vector2) -> void:
	if state == null or state.has_pending_battle():
		return
	var allowed := _pad_allowed_ids()
	var here := state.get_planet(_pad_cursor_id)
	if allowed.is_empty() and here != null:
		allowed[here.id] = true
		for c in here.connections:
			allowed[c] = true
	var positions := {}
	for p: Planet in state.planets.values():
		if not allowed.is_empty() and not allowed.has(p.id):
			continue
		var wp := _planet_world_pos(p)
		positions[p.id] = Vector2(wp.x, -wp.y)
	_map_cursor.set_current(_pad_cursor_id)
	var next := MapCursor.next_adjacent(positions, _pad_cursor_id, direction)
	if next == &"" or next == _pad_cursor_id:
		return
	_pad_cursor_id = next
	_map_cursor.set_current(next)
	_inspect_id = next
	_pad_last_region = "map"
	_notice = ""
	_center_camera_on_cursor()
	_refresh()


func _pad_allowed_ids() -> Dictionary:
	var out := _reachable_ids()
	if selected_fleet != null:
		out[selected_fleet.location] = true
	return out


func _selected_fleet_reaches(id: StringName) -> bool:
	if selected_fleet == null or state == null:
		return false
	var origin := state.get_planet(selected_fleet.location)
	if origin == null or not origin.is_connected_to(id):
		return false
	return state.fleet_at(id, selected_fleet.owner) == null


func _center_camera_on_cursor() -> void:
	if _camera == null or _zoom_t < 0.02 or state == null or state.has_pending_battle():
		return
	var p := state.get_planet(_pad_cursor_id)
	if p == null:
		return
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_zoom_planet_id = &""
	_zoom_target_pos_raw = _planet_world_pos(p)


func _pad_zoom(direction: int) -> void:
	if state == null or _camera == null or state.has_pending_battle():
		return
	var new_target := clampf(_view_zoom_target + VIEW_ZOOM_STEP * direction, 0.0, 1.0)
	if is_equal_approx(new_target, _view_zoom_target):
		return
	if direction > 0 and _pad_cursor_id != &"":
		var p := state.get_planet(_pad_cursor_id)
		if p != null:
			_zoom_target_pos_raw = _planet_world_pos(p)
	_view_zoom_target = new_target
	_zoom_planet_id = &""
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()


func _pad_reset_camera() -> void:
	if state == null or state.has_pending_battle():
		return
	_view_zoom_target = 0.0
	_zoom_planet_id = &""
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()


func _pad_confirm() -> void:
	if _pad_menu == "upgrades":
		_pad_buy_upgrade()
		return
	if state == null or not _is_map_region():
		return
	if state.has_pending_battle():
		_focus_bar_first()
		return
	if selected_fleet != null:
		if _pad_cursor_id == selected_fleet.location:
			return
		if _selected_fleet_reaches(_pad_cursor_id):
			pending_dest = _pad_cursor_id
			_on_move_pressed()
		return
	if _pad_can_select_fleet_at(_pad_cursor_id):
		var p := state.get_planet(_pad_cursor_id)
		if p != null:
			_activate_world(p)


func _pad_can_select_fleet_at(id: StringName) -> bool:
	if state == null:
		return false
	for f: Fleet in state.fleets_at(id):
		if _fleet_selectable(f):
			return true
	return false


func _pad_accept_button() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if focus is BaseButton and focus.is_visible_in_tree() and not (focus as BaseButton).disabled:
		(focus as BaseButton).pressed.emit()
		return
	if _is_map_region():
		_pad_confirm()


func _is_attack(dest: Planet) -> bool:
	var enemy := Faction.opponent(selected_fleet.owner)
	return dest.owner == enemy or state.fleet_at(dest.id, enemy) != null


func _pad_confirm_label() -> String:
	if state == null or state.has_pending_battle():
		return ""
	if selected_fleet != null:
		var dest := state.get_planet(_pad_cursor_id)
		if dest == null or dest.id == selected_fleet.location:
			return "Move"
		return "Attack" if _is_attack(dest) else "Move"
	return "Select" if _pad_can_select_fleet_at(_pad_cursor_id) else ""


func _pad_confirm_enabled() -> bool:
	if state == null or state.has_pending_battle():
		return false
	if selected_fleet != null:
		return _pad_cursor_id != selected_fleet.location and _selected_fleet_reaches(_pad_cursor_id)
	return _pad_can_select_fleet_at(_pad_cursor_id)


func _pad_west_action() -> void:
	if state == null or _pad_menu != "main" or not _is_map_region():
		return
	if state.has_pending_battle():
		return
	if selected_fleet != null:
		_pad_menu = "upgrades"
		_pad_upgrade_index = 0
		_update_pad_bar()
		_refresh()
		return
	if _buy_button != null and (not _buy_button.visible or _buy_button.disabled):
		return
	_on_buy_pressed()


func _pad_north_action() -> void:
	if state == null or _pad_menu != "main" or not _is_map_region():
		return
	if state.has_pending_battle() or selected_fleet != null:
		return
	if _end_turn_button != null and (not _end_turn_button.visible or _end_turn_button.disabled):
		return
	_on_end_turn_pressed()


func _pad_choose_upgrade(direction: int) -> void:
	if _pad_menu != "upgrades":
		return
	_pad_upgrade_index = (_pad_upgrade_index + direction + 2) % 2
	_sfx_move()
	_update_pad_bar()


func _pad_buy_upgrade() -> void:
	if _pad_menu != "upgrades" or selected_fleet == null:
		return
	var btn: Button = _reinforce_button if _pad_upgrade_index == 0 else _training_button
	if btn != null and btn.disabled:
		return
	if _pad_upgrade_index == 0:
		_on_reinforce_pressed()
	else:
		_on_training_pressed()
	_update_pad_bar()


func _pad_cancel() -> bool:
	if not _ui_layers.is_empty():
		_layer_cancel()
		return true
	if _pad_menu == "upgrades":
		_pad_menu = "main"
		_pad_upgrade_index = 0
		_update_pad_bar()
		_refresh()
		return true
	if state != null and state.has_pending_battle():
		return true
	if selected_fleet != null or pending_dest != &"":
		_clear_selection()
		_notice = ""
		_pad_menu = "main"
		_refresh()
		return true
	return true


func _focus_bar_first() -> bool:
	if not _ui_layers.is_empty():
		return false
	var candidates: Array = [
		_end_turn_button, _buy_button, _move_button, _cancel_button,
		_reinforce_button, _training_button,
		_kyber_play_button, _kyber_connect_button, _kyber_apply_button,
		_more_button, _abandon_button, _restart_battle_button,
	]
	candidates.append_array(_win_buttons)
	for b in candidates:
		if not is_instance_valid(b):
			continue
		var btn := b as Button
		if btn.is_visible_in_tree() and not btn.disabled and btn.focus_mode != Control.FOCUS_NONE:
			btn.grab_focus()
			_pad_last_region = "bar"
			_update_pad_bar()
			return true
	for btn in _visible_bar_buttons():
		if btn.focus_mode != Control.FOCUS_NONE:
			btn.grab_focus()
			_pad_last_region = "bar"
			_update_pad_bar()
			return true
	return false


func _focus_map() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null and is_instance_valid(focus):
		focus.release_focus()
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	_pad_last_region = "map"
	_update_pad_bar()
	queue_redraw()


func _is_map_region() -> bool:
	if state == null or not _ui_layers.is_empty():
		return false
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null and focus.is_visible_in_tree():
		return false
	return true


func _reset_pad_state() -> void:
	_pad_repeat_dir = Vector2.ZERO
	_pad_repeat_wait = 0.0
	_pad_axis_armed = true
	_pad_dpad_held = false


func _pad_cursor_drawn() -> bool:
	var active := _keyboard_map_nav or (_controller != null and _controller.mode == ControllerDevice.Mode.GAMEPAD)
	return active and _is_map_region() and _pad_cursor_id != &"" and state != null \
		and not state.has_pending_battle()


func _validate_pad_cursor() -> void:
	if state == null:
		return
	if _pad_cursor_id == &"" or state.get_planet(_pad_cursor_id) == null:
		_reset_pad_cursor()
	elif selected_fleet != null and not _pad_allowed_ids().has(_pad_cursor_id):
		_pad_cursor_id = selected_fleet.location
		_map_cursor.set_current(_pad_cursor_id)
	else:
		_map_cursor.set_current(_pad_cursor_id)


func _reset_pad_cursor() -> void:
	if state == null:
		return
	var id: StringName = &""
	var cap := state.capital_for(_current_seat_faction())
	if cap != null:
		id = cap.id
	if id == &"":
		var fleets: Array[Fleet] = state.fleets_owned_by(_current_seat_faction())
		if not fleets.is_empty():
			id = fleets[0].location
	if id == &"":
		for p: Planet in state.planets.values():
			if p.capturable:
				id = p.id
				break
	if id == &"" and not state.planets.is_empty():
		id = StringName(state.planets.keys()[0])
	_pad_cursor_id = id
	_map_cursor.set_current(id)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).ctrl_pressed and (event as InputEventKey).shift_pressed \
			and (event as InputEventKey).physical_keycode == KEY_D:
		_on_log_pressed()
		get_viewport().set_input_as_handled()
		return
	if _controller == null:
		return
	var focused := _window_focused
	if DisplayServer.get_name() != "headless":
		focused = focused and get_window().has_focus()
	if (not focused or _controller.block_pad) and (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	if event.is_action_pressed("ui_cancel"):
		if _pad_cancel():
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept"):
		if _is_map_region():
			_pad_confirm()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if not jb.pressed:
			return
		if jb.button_index == JOY_BUTTON_START:
			if _ui_layers.is_empty():
				_open_settings()
			get_viewport().set_input_as_handled()
			return
		if jb.button_index == JOY_BUTTON_BACK:
			if _ui_layers.is_empty():
				_on_controls_pressed()
			get_viewport().set_input_as_handled()
			return
		if jb.button_index == JOY_BUTTON_A:
			_pad_accept_button()
			get_viewport().set_input_as_handled()
			return
		if jb.button_index == JOY_BUTTON_B:
			if _pad_cancel():
				get_viewport().set_input_as_handled()
			return
		if not _ui_layers.is_empty():
			return
		if _pad_menu == "upgrades":
			if jb.button_index == JOY_BUTTON_DPAD_LEFT:
				_pad_choose_upgrade(-1)
				get_viewport().set_input_as_handled()
				return
			if jb.button_index == JOY_BUTTON_DPAD_RIGHT:
				_pad_choose_upgrade(1)
				get_viewport().set_input_as_handled()
				return
		if jb.button_index == JOY_BUTTON_Y:
			if _is_map_region() and _pad_menu == "main":
				_pad_north_action()
			get_viewport().set_input_as_handled()
			return
		if jb.button_index == JOY_BUTTON_X:
			if _is_map_region() and _pad_menu == "main":
				_pad_west_action()
			get_viewport().set_input_as_handled()
			return
		if not _is_map_region():
			return
		match jb.button_index:
			JOY_BUTTON_RIGHT_STICK:
				_pad_reset_camera()
			_:
				return
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if not _is_map_region():
			return
		if _pad_menu == "upgrades":
			match key.physical_keycode:
				KEY_LEFT, KEY_A:
					_pad_choose_upgrade(-1)
				KEY_RIGHT, KEY_D:
					_pad_choose_upgrade(1)
				KEY_M:
					if _ui_layers.is_empty():
						_open_settings()
				KEY_H:
					if _ui_layers.is_empty():
						_on_controls_pressed()
				_:
					return
			get_viewport().set_input_as_handled()
			return
		_keyboard_map_nav = true
		match key.physical_keycode:
			KEY_LEFT, KEY_A:
				_pad_move_cursor(Vector2.LEFT)
			KEY_RIGHT, KEY_D:
				_pad_move_cursor(Vector2.RIGHT)
			KEY_UP, KEY_W:
				_pad_move_cursor(Vector2.UP)
			KEY_DOWN, KEY_S:
				_pad_move_cursor(Vector2.DOWN)
			KEY_F:
				_pad_west_action()
			KEY_T:
				_pad_north_action()
			KEY_M:
				if _ui_layers.is_empty():
					_open_settings()
			KEY_H:
				if _ui_layers.is_empty():
					_on_controls_pressed()
			KEY_EQUAL, KEY_KP_ADD:
				_pad_zoom(1)
			KEY_MINUS, KEY_KP_SUBTRACT:
				_pad_zoom(-1)
			KEY_HOME:
				_pad_reset_camera()
			_:
				return
		get_viewport().set_input_as_handled()


func _layer_is_open(control: Control) -> bool:
	for entry: Dictionary in _ui_layers:
		if entry["control"] == control:
			return true
	return false


func _push_ui_layer(control: Control, cancel: Callable) -> void:
	if control == null or not is_inside_tree() or _layer_is_open(control):
		return
	var previous_focus := get_viewport().gui_get_focus_owner()
	var borrowed := {}
	for entry: Dictionary in _ui_layers:
		var off: Dictionary = entry.get("disabled_focus", {})
		for c in off.keys():
			if is_instance_valid(c) and (c == control or control.is_ancestor_of(c)):
				borrowed[c] = (c as Control).focus_mode
				(c as Control).focus_mode = int(off[c])
	var disabled_focus := {}
	var all: Array[Control] = []
	_collect_all_controls(get_tree().root, all)
	for c: Control in all:
		if c == control or control.is_ancestor_of(c):
			continue
		if c.focus_mode != Control.FOCUS_NONE:
			disabled_focus[c] = c.focus_mode
			c.focus_mode = Control.FOCUS_NONE
	_ui_layers.append({
		"control": control,
		"cancel": cancel,
		"previous_focus": previous_focus,
		"previous_region": _pad_last_region,
		"disabled_focus": disabled_focus,
		"borrowed_focus": borrowed,
	})
	_pad_last_region = "layer"
	_focus_first_in.call_deferred(control)
	_update_pad_bar()


func _pop_ui_layer(control: Control) -> void:
	if not is_inside_tree():
		return
	for i in range(_ui_layers.size() - 1, -1, -1):
		if _ui_layers[i]["control"] != control:
			continue
		var entry: Dictionary = _ui_layers[i]
		_ui_layers.remove_at(i)
		var disabled_focus: Dictionary = entry.get("disabled_focus", {})
		for c in disabled_focus.keys():
			if is_instance_valid(c):
				(c as Control).focus_mode = int(disabled_focus[c])
		var borrowed: Dictionary = entry.get("borrowed_focus", {})
		for c in borrowed.keys():
			if is_instance_valid(c):
				(c as Control).focus_mode = int(borrowed[c])
		_wire_focus_chain()
		if not _ui_layers.is_empty():
			_pad_last_region = "layer"
			_focus_first_in.call_deferred(_ui_layers.back()["control"])
			_update_pad_bar()
			return
		_pad_last_region = String(entry.get("previous_region", "map"))
		var previous = entry.get("previous_focus")
		if _pad_last_region == "map" or previous == _gear_button:
			_focus_map()
		elif is_instance_valid(previous) and previous is Control and (previous as Control).is_visible_in_tree():
			(previous as Control).grab_focus()
		elif _pad_last_region == "bar":
			if not _focus_bar_first():
				_focus_map()
		else:
			_focus_map()
		_update_pad_bar()
		return


func _layer_cancel() -> bool:
	if _ui_layers.is_empty():
		return false
	var top: Dictionary = _ui_layers.back()
	var control: Control = top["control"]
	if not is_instance_valid(control):
		return true
	var cancel_v: Variant = control.get_meta("controller_cancel", top.get("cancel", Callable()))
	if cancel_v is Callable and (cancel_v as Callable).is_valid():
		(cancel_v as Callable).call()
	return true


func _layer_ancestor(node: Node) -> Control:
	var n: Node = node
	while n != null:
		if n is Control and n.has_meta("controller_layer"):
			return n as Control
		n = n.get_parent()
	return null


func _focus_first_in(layer: Control) -> void:
	if not is_instance_valid(layer):
		return
	var controls := _collect_focusable(layer)
	for c: Control in controls:
		if c is BaseButton:
			c.grab_focus()
			return
	for c: Control in controls:
		if not (c is LineEdit):
			c.grab_focus()
			return
	if not controls.is_empty():
		controls[0].grab_focus()
	if _controller != null and _controller.mode == ControllerDevice.Mode.GAMEPAD:
		_set_mouse_ui_enabled(false)


func _drop_focus_unless_gamepad() -> void:
	if _controller == null or _controller.mode != ControllerDevice.Mode.GAMEPAD:
		get_viewport().gui_release_focus()


func _focus_if_valid(control: Control) -> void:
	if is_instance_valid(control) and control.is_visible_in_tree() and not control.is_queued_for_deletion():
		control.grab_focus()


func _collect_focusable(root: Node) -> Array[Control]:
	var out: Array[Control] = []
	_collect_focusable_into(root, out)
	return out


func _collect_all_controls(node: Node, out: Array[Control]) -> void:
	for child in node.get_children():
		if child is Control:
			out.append(child as Control)
		_collect_all_controls(child, out)


func _collect_focusable_into(node: Node, out: Array[Control]) -> void:
	for child in node.get_children():
		if child is Control:
			var c := child as Control
			if not c.is_visible_in_tree() or c.is_queued_for_deletion():
				continue
			if c.focus_mode != Control.FOCUS_NONE:
				if c is BaseButton and (c as BaseButton).disabled:
					pass
				else:
					out.append(c)
		_collect_focusable_into(child, out)


func _ensure_valid_focus() -> void:
	if _controller == null or _controller.mode != ControllerDevice.Mode.GAMEPAD:
		return
	if not _ui_layers.is_empty():
		var layer: Control = _ui_layers.back()["control"]
		if not is_instance_valid(layer):
			return
		var focus := get_viewport().gui_get_focus_owner()
		if focus == null or not layer.is_ancestor_of(focus) or not focus.is_visible_in_tree():
			_focus_first_in(layer)
		return
	if state != null and state.has_pending_battle() and not _battle_intro_playing():
		var focus := get_viewport().gui_get_focus_owner()
		var in_battle_row := focus != null and is_instance_valid(_row_battle) \
			and _row_battle.is_ancestor_of(focus) and focus.is_visible_in_tree()
		if not in_battle_row:
			_focus_bar_first()
		return
	_focus_map()


func _wire_focus_chain() -> void:
	var buttons := _visible_bar_buttons()
	if buttons.size() < 2:
		return
	for i in buttons.size():
		var b := buttons[i]
		b.focus_next = b.get_path_to(buttons[(i + 1) % buttons.size()])
		b.focus_previous = b.get_path_to(buttons[(i - 1 + buttons.size()) % buttons.size()])


func _visible_bar_buttons() -> Array[Button]:
	var out: Array[Button] = []
	if _bottombar == null:
		return out
	for c: Control in _collect_focusable(_bottombar):
		if c is Button:
			var b := c as Button
			if b.is_visible_in_tree() and not b.disabled:
				out.append(b)
	return out


func _current_glyph_style() -> int:
	var family := _controller.family if _controller != null else ControllerDevice.Family.GENERIC
	return ControllerGlyphs.style_for(family, GcPrefs.glyph_style())


func _update_pad_bar() -> void:
	if _pad_bar == null:
		return
	var pad_mode := _controller != null and _controller.mode == ControllerDevice.Mode.GAMEPAD
	if not pad_mode or state == null or state.is_over() or _watching or not _ui_layers.is_empty():
		_pad_bar.visible = false
		_pad_upgrade_bar.visible = false
		return
	if state.has_pending_battle():
		_pad_bar.visible = false
		_pad_upgrade_bar.visible = false
		return
	var style := _current_glyph_style()
	if _pad_menu == "upgrades" and selected_fleet != null:
		_pad_bar.visible = false
		_pad_upgrade_bar.visible = true
		var r_enabled := _reinforce_button != null and not _reinforce_button.disabled
		var t_enabled := _training_button != null and not _training_button.disabled
		var r_price := (_reinforce_button as CostButton).price
		var t_price := (_training_button as CostButton).price
		_pad_upgrade_a.setup("", _reinforce_button.text, style, r_enabled, _pad_upgrade_index == 0, false, r_price, (_reinforce_button as CostButton).step)
		_pad_upgrade_b.setup("", _training_button.text, style, t_enabled, _pad_upgrade_index == 1, false, t_price, (_training_button as CostButton).step)
		return
	if _pad_menu == "upgrades":
		_pad_menu = "main"
		_pad_upgrade_index = 0
	_pad_upgrade_bar.visible = false
	_pad_bar.visible = true

	var confirm_label := _pad_confirm_label()
	_pad_pill_confirm.visible = confirm_label != ""
	if confirm_label != "":
		_pad_pill_confirm.setup(ControllerGlyphs.ACTION_CONFIRM, confirm_label, style,
			_pad_confirm_enabled(), false)
	_pad_pill_cancel.visible = selected_fleet != null or pending_dest != &""
	if _pad_pill_cancel.visible:
		_pad_pill_cancel.setup(ControllerGlyphs.ACTION_CANCEL, "Back", style, true, false)
	var west_label := "Upgrades" if selected_fleet != null else "Buy Fleet"
	var west_price := 0 if selected_fleet != null else TurnResolver.BUY_FLEET_COST
	var west_enabled := true
	if selected_fleet == null:
		west_enabled = _buy_button != null and _buy_button.visible and not _buy_button.disabled
	_pad_pill_west.setup(ControllerGlyphs.ACTION_WEST, west_label, style, west_enabled, false, true, west_price)
	_pad_pill_north.visible = selected_fleet == null
	if _pad_pill_north.visible:
		_pad_pill_north.setup(ControllerGlyphs.ACTION_NORTH, "End Turn", style,
			_end_turn_button != null and _end_turn_button.visible and not _end_turn_button.disabled, false)


func _on_controls_pressed() -> void:
	if is_instance_valid(_controls_modal):
		return
	_build_controls_modal()


func _build_controls_modal() -> void:
	var shell := _modal_overlay("Controls", Vector2(720, 840))
	_controls_modal = shell["overlay"]
	var col: VBoxContainer = shell["body"]
	_controls_legend_icons.clear()

	_controls_status_label = Label.new()
	_controls_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_controls_status_label.add_theme_color_override("font_color", Tokens.TEXT)
	col.add_child(_controls_status_label)

	_controls_style_button = Button.new()
	_controls_style_button.text = _glyph_style_button_text()
	_controls_style_button.pressed.connect(func():
		_cycle_glyph_style())
	col.add_child(_controls_style_button)

	var vibration := CheckBox.new()
	vibration.text = "Vibration"
	vibration.button_pressed = GcPrefs.vibration()
	vibration.toggled.connect(func(on: bool): GcPrefs.set_vibration(on))
	col.add_child(vibration)

	col.add_child(HSeparator.new())
	_add_controls_legend(col, "Map", [
		[ControllerGlyphs.ACTION_CONFIRM, "Select fleet / Move to the highlighted world"],
		[ControllerGlyphs.ACTION_CANCEL, "Back / deselect fleet"],
		[ControllerGlyphs.ACTION_WEST, "Buy Fleet / Upgrades"],
		[ControllerGlyphs.ACTION_NORTH, "End Turn"],
		[ControllerGlyphs.ACTION_DPAD, "Move cursor; in Upgrades, choose an option"],
		[ControllerGlyphs.ACTION_RIGHT_STICK, "Right stick — pan when zoomed in"],
		[ControllerGlyphs.ACTION_ZOOM_OUT, "Zoom out (smooth while held)"],
		[ControllerGlyphs.ACTION_ZOOM_IN, "Zoom in (smooth while held)"],
		[ControllerGlyphs.ACTION_CENTER, "Reset camera"],
	])
	_add_controls_legend(col, "Menus", [
		[ControllerGlyphs.ACTION_CONFIRM, "Select"],
		[ControllerGlyphs.ACTION_CANCEL, "Back / close"],
		[ControllerGlyphs.ACTION_MENU, "Settings"],
		[ControllerGlyphs.ACTION_HELP, "Controls"],
	])

	var close := Button.new()
	close.text = "Close"
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(_close_controls_modal)
	col.add_child(close)
	_controls_modal.set_meta("controller_cancel", _close_controls_modal)
	_refresh_controls_modal()


func _add_controls_legend(parent: VBoxContainer, heading: String, rows: Array) -> void:
	var title := Label.new()
	title.text = heading.to_upper()
	title.add_theme_color_override("font_color", Tokens.TEXT)
	title.add_theme_font_override("font", Tokens.FONT_BOLD)
	title.add_theme_font_size_override("font_size", Tokens.FONT_SIZE_SMALL)
	parent.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", int(Tokens.SPACE_3))
	grid.add_theme_constant_override("v_separation", int(Tokens.SPACE_1))
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for row: Array in rows:
		var icon := GlyphIcon.new()
		icon.setup(String(row[0]), _current_glyph_style(), 22.0)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(icon)
		_controls_legend_icons.append(icon)
		var label := Label.new()
		label.text = String(row[1])
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_color", Tokens.TEXT_DIM)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)
	parent.add_child(grid)


func _close_controls_modal() -> void:
	if is_instance_valid(_controls_modal):
		_controls_modal.queue_free()
	_controls_modal = null
	_controls_status_label = null
	_controls_style_button = null
	_controls_legend_icons.clear()


func _refresh_controls_modal() -> void:
	if not is_instance_valid(_controls_modal):
		return
	if is_instance_valid(_controls_status_label):
		if _controller != null and _controller.has_controller():
			_controls_status_label.text = "Connected: %s — %s" % [
				_controller.device_name(), ControllerGlyphs.family_name(_controller.family)]
		else:
			_controls_status_label.text = "No controller connected — keyboard and mouse still work."
	if is_instance_valid(_controls_style_button):
		_controls_style_button.text = _glyph_style_button_text()
	for icon: GlyphIcon in _controls_legend_icons:
		if is_instance_valid(icon):
			icon.setup(icon.action, _current_glyph_style(), icon.glyph_px)


func _glyph_style_button_text() -> String:
	var auto := GcPrefs.glyph_style() == "auto"
	return "Glyph style: %s" % ControllerGlyphs.style_label(_current_glyph_style(), auto)


func _cycle_glyph_style() -> void:
	var styles := GcPrefs.GLYPH_STYLES
	var i := styles.find(GcPrefs.glyph_style())
	GcPrefs.set_glyph_style(String(styles[(i + 1) % styles.size()]))
	_refresh_controls_modal()
	_refresh()


func _refresh() -> void:
	_capitalise_bar.call_deferred()
	_sync_fleet_nodes()
	_sync_planet_glow_colors()
	_check_battle_intro()
	_update_battle_zoom()
	_update_status_row()
	_update_credits_badge()
	_publish_to_spectators()
	if _watching:
		_refresh_watching()
		return

	var winner := state.victor()
	if winner != Faction.NEUTRAL:
		_panel_title.visible = true
		var lost := state.capital_for(Faction.opponent(winner))
		var cap := lost.display_name if lost != null else "the enemy capital"
		if state.two_player:
			_panel_title.text = "%s WINS" % Faction.sentence_name(winner).to_upper()
			_panel_body.text = "%s has fallen. The %s campaign ends here." % [
				cap, Faction.display_name(Faction.opponent(winner))]
		elif winner == _current_seat_faction():
			_panel_title.text = "VICTORY"
			_panel_body.text = "%s has fallen. The %s war machine is broken." % [
				cap, Faction.display_name(Faction.opponent(_current_seat_faction()))]
		else:
			_panel_title.text = "DEFEAT"
			_panel_body.text = "%s has fallen. The %s campaign is lost." % [
				cap, Faction.display_name(_current_seat_faction())]
		_row_mouse.visible = false
		_row_battle.visible = false
		_pad_bar.visible = false
		_pad_upgrade_bar.visible = false
		_show_victory_modal(winner, _panel_title.text, CampaignEndings.epilogue(
			winner, state.two_player or winner == _current_seat_faction(), cap))
		_end_turn_button.disabled = true
		_center_body()
		_layout_topbar()
		queue_redraw()
		return

	_set_turn_title()

	if not state.has_pending_battle():
		_kyber_staged = {}
		_kyber_awaiting = {}
		_kyber_match_live = false
		_coop_result_unlock_ms = 0
		_coop_result_armed = false
		_kyber_watch.disarm()

	if state.has_pending_battle():
		var request := Battle.Request.from_dict(state.pending_battle)
		var planet := state.get_planet(request.planet_id)
		var brief := KyberBridge.build_briefing(request, planet, ContentLoader.load_map_catalog(state.campaign_id), _current_seat_faction(), _is_offline())
		var mp := KyberBridge.match_params(request, planet, ContentLoader.load_map_catalog(state.campaign_id), _current_seat_faction(), state.two_player, _is_offline())
		var headline := _battle_headline(request, planet, String(brief["map_name"]), String(brief.get("mode_name", "")))
		var line := _battle_info_bbcode(_battle_parts(request, planet))
		if not bool(mp["ok"]):
			line += "  [color=#%s](no verified map — use the manual buttons)[/color]" % Tokens.WARNING.to_html(false)
		elif bool(mp.get("fallback", false)):
			line += "  [color=#%s](%s)[/color]" % [Tokens.TEXT_DIM.to_html(false), String(mp["reason"])]
		if _is_offline():
			var hand := KyberBridge.offline_briefing(request, planet,
				ContentLoader.load_map_catalog(state.campaign_id), _current_seat_faction(), state.difficulty)
			line = "[b]%s[/b]" % headline
			if planet.capturable:
				line += " · %s — %s" % [hand["mode_name"], _with_layout(planet.display_name, hand)]
		_panel_body.text = _restart_headline(line)
	elif selected_fleet != null and pending_dest != &"":
		var dest := state.get_planet(pending_dest)
		if _is_attack(dest):
			_panel_body.text = "[color=#%s]Attack [color=#%s][b]%s[/b][/color] with your Level %d fleet?[/color]" % [
				Tokens.WARNING.to_html(false), Tokens.HOSTILE.to_html(false), dest.display_name,
				selected_fleet.reinforcement_tier + 1]
		else:
			var owner_note := ""
			if dest.owner != Faction.NEUTRAL:
				owner_note = " (%s)" % Faction.display_name(dest.owner)
			_panel_body.text = "Move to [b]%s[/b]%s." % [dest.display_name, owner_note]
	elif selected_fleet != null and _pad_menu == "upgrades":
		_panel_body.text = "Upgrades for fleet at [b]%s[/b]." % _planet_name(selected_fleet.location)
	elif selected_fleet != null:
		var sel_planet := state.get_planet(selected_fleet.location)
		if sel_planet != null:
			_panel_body.text = _inspect_text(sel_planet)
		else:
			_panel_body.text = "[b]%s[/b]" % _planet_name(selected_fleet.location)
	else:
		var inspected := state.get_planet(_inspect_id) if _inspect_id != &"" else null
		if inspected != null:
			_panel_body.text = _inspect_text(inspected)
		elif _gc_net != null and state.active_faction != _current_seat_faction():
			_panel_body.text = "Waiting for %s to end their turn…" % Faction.display_name(state.active_faction)
		elif state.turn == 1 and not state.fleets_owned_by(_current_seat_faction()).is_empty():
			var starter: Fleet = state.fleets_owned_by(_current_seat_faction())[0]
			_panel_body.text = "Your first fleet is at [b]%s[/b]." % _planet_name(starter.location)
		else:
			_panel_body.text = ""

	if _notice != "":
		_panel_body.text = "[color=#%s]%s[/color]" % [Tokens.WARNING.to_html(false), _notice]

	var battling := state.has_pending_battle()
	var at_fleet_cap := state.fleets_owned_by(_current_seat_faction()).size() >= TurnResolver.MAX_FLEETS
	var too_poor := int(state.credits.get(_current_seat_faction(), 0)) < TurnResolver.BUY_FLEET_COST

	var factions := _campaign_factions()
	for i in mini(2, factions.size()):
		var short := Faction.short_name(factions[i])
		_win_buttons[i].text = "%s won" % short
		_win_buttons[i].tooltip_text = "Report %s as the winner by hand" % Faction.display_name(factions[i])

	var battle_row := battling and not _battle_intro_playing()
	if not battle_row:
		_close_more_menu()
	var pad_mode := _controller != null and _controller.mode == ControllerDevice.Mode.GAMEPAD
	_row_battle.visible = battle_row
	_battle_box.visible = battle_row
	if selected_fleet == null or battling:
		_pad_menu = "main"
		_pad_upgrade_index = 0
	var fleet_selected := selected_fleet != null and not battling
	_move_button.visible = fleet_selected
	_move_button.disabled = not fleet_selected or pending_dest == &""
	var attacking := fleet_selected and pending_dest != &"" and _is_attack(state.get_planet(pending_dest))
	_move_button.text = "ATTACK" if attacking else "MOVE"
	if attacking:
		var yellow := _primary_button("")
		for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
			_move_button.add_theme_stylebox_override(state_name, yellow.get_theme_stylebox(state_name))
		yellow.free()
		_move_button.add_theme_font_override("font", Tokens.FONT_BOLD)
		for colour_name in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color",
				"font_hover_pressed_color", "font_disabled_color"]:
			_move_button.add_theme_color_override(colour_name, Tokens.VOID)
	else:
		for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
			_move_button.remove_theme_stylebox_override(state_name)
		_move_button.remove_theme_font_override("font")
		for colour_name in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color",
				"font_hover_pressed_color", "font_disabled_color"]:
			_move_button.remove_theme_color_override(colour_name)
	_cancel_button.visible = fleet_selected
	var my_turn_or_offline := _gc_net == null or state.active_faction == _current_seat_faction()
	_buy_button.visible = my_turn_or_offline and selected_fleet == null
	var enemy_phase := _ai_phase_running()
	_buy_button.disabled = too_poor or at_fleet_cap or _ai_opening_seed >= 0 or enemy_phase
	(_buy_button as CostButton).set_offer("Buy fleet", TurnResolver.BUY_FLEET_COST)
	_end_turn_button.visible = my_turn_or_offline and selected_fleet == null
	_end_turn_button.disabled = battling or _ai_opening_seed >= 0 or enemy_phase

	var can_reinforce := selected_fleet != null and not battling
	_reinforce_button.visible = can_reinforce
	_training_button.visible = can_reinforce
	if can_reinforce:
		var credits := int(state.credits.get(selected_fleet.owner, 0))
		var tier := selected_fleet.reinforcement_tier
		var r_max := tier >= TurnResolver.MAX_REINFORCEMENTS
		var r_cost := TurnResolver.reinforcement_cost(tier)
		(_reinforce_button as CostButton).set_offer("Reinforcements maxed" if r_max else "Reinforce",
			0 if r_max else r_cost, tier + 1)
		_reinforce_button.tooltip_text = "" if r_max else "More bots: fleet level %d → %d" % [tier + 1, tier + 2]
		_reinforce_button.disabled = r_max or credits < r_cost
		var t_level := selected_fleet.combat_training_level
		if t_level >= TurnResolver.MAX_COMBAT_TRAINING:
			(_training_button as CostButton).set_offer("Training %s maxed" % _roman(t_level), 0)
			_training_button.disabled = true
		else:
			var t_cost := TurnResolver.combat_training_cost(t_level)
			(_training_button as CostButton).set_offer("Combat training %s" % _roman(t_level + 1), t_cost, t_level + 1)
			_training_button.tooltip_text = "This fleet's team gets sharper bot aim in KYBER matches (level %d → %d)" % [t_level, t_level + 1]
			_training_button.disabled = credits < t_cost

	var offline := _is_offline()

	var result_unreadable := not _kyber_staged.is_empty() \
		and int(_kyber_staged.get("winner_team", 0)) == 0
	var coop_ready := _battle_is_coop() and _coop_result_armed and not _coop_result_hold_active()
	var manual_visible := offline or result_unreadable or coop_ready or (_battle_is_space() and not _is_net_client())
	var result_inline := battle_row and manual_visible
	_place_result_buttons(result_inline, battle_row and result_unreadable)
	if is_instance_valid(_abandon_button):
		_abandon_button.visible = _kyber_staged.is_empty() or result_unreadable
	for b in _win_buttons:
		b.visible = true
	if is_instance_valid(_restart_battle_button):
		_restart_battle_button.visible = true
	if is_instance_valid(_abandon_button):
		_abandon_button.visible = battle_row and not offline
	if _more_button != null:
		var show_more := battle_row and GcPrefs.show_online_more_menu() and not result_inline
		_more_button.visible = show_more
		if not show_more:
			_close_more_menu()
	if battle_row and not manual_visible and _is_net_client():
		_panel_body.text += "\n\n[color=#%s]Waiting for the host to start the match in KYBER[/color]" % Tokens.TEXT_DIM.to_html(false)

	if _kyber_setup_button != null:
		_kyber_setup_button.visible = not offline and not _is_net_client()

	var have_staged := not _kyber_staged.is_empty()
	var awaiting := not _kyber_awaiting.is_empty()
	var linked := _kyber_link != null and _kyber_link.is_online()

	if battling and offline:
		_panel_body.text += "\n\n[color=#%s]Offline battle[/color] — recreate this in Arcade / Instant Action." % \
			Tokens.TEXT_DIM.to_html(false)
	if _offline_setup_button != null:
		_offline_setup_button.visible = battling and offline

	if battling and _kyber_link != null and _kyber_link.is_online() \
			and _kyber_link.plugin_build != "" \
			and _kyber_link.plugin_build != KyberLink.EXPECTED_PLUGIN_BUILD:
		_panel_body.text += ("\n\n[color=#%s]KYBER is running an older GC plugin (%s). "
			+ "Restart KYBER from Settings → KYBER Setup… before playing.[/color]") % [
				Tokens.WARNING.to_html(false), _kyber_link.plugin_build]

	var kyber_ui := battling and not offline and not _is_net_client()
	if _kyber_play_button != null:
		var undetermined := have_staged and int(_kyber_staged.get("winner_team", 0)) == 0
		var show_apply := kyber_ui and have_staged and not undetermined
		_kyber_play_button.visible = kyber_ui and linked and not have_staged and not awaiting
		_kyber_end_row.visible = kyber_ui and linked and _kyber_match_live and not have_staged
		_kyber_result_label.visible = show_apply
		_kyber_apply_button.visible = show_apply
		if show_apply:
			_kyber_result_label.text = _describe_staged_result()
			_kyber_apply_button.disabled = false
			_kyber_apply_button.text = "Apply result"
	if _restart_battle_button != null:
		_restart_battle_button.visible = result_unreadable or (kyber_ui and linked)
	if _kyber_connect_button != null:
		var need_connect := kyber_ui and not linked and not have_staged and OS.get_name() == "Windows"
		_kyber_connect_button.visible = need_connect
		_kyber_connect_button.disabled = _restarting
		if need_connect:
			_kyber_connect_button.text = "Restart server" if _can_restart_server() else "Start KYBER"
	if linked and _restart_status != null:
		_restart_status.visible = false

	_row_mouse.visible = not battling and not pad_mode and _mouse_row_has_action()
	_pad_sync_battle_focus()
	_update_pad_bar()
	_center_body()
	_layout_topbar()
	_validate_pad_cursor()
	_wire_focus_chain()
	_ensure_valid_focus.call_deferred()
	queue_redraw()
	_autosave_if_due()


func _can_restart_server() -> bool:
	return GcPrefs.server_hosted() and not _host_cli().is_empty()


func _on_node_added_caps(n: Node) -> void:
	if n.get_class() == "Button":
		_cap_buttons.append(n as Button)
		_cap_button.call_deferred(n)


var _cap_buttons: Array[Button] = []


func _caps_sweep() -> void:
	var i := _cap_buttons.size() - 1
	while i >= 0:
		var b: Button = _cap_buttons[i]
		if not is_instance_valid(b):
			_cap_buttons.remove_at(i)
		else:
			var up := b.text.to_upper()
			if b.text != up:
				b.text = up
		i -= 1


func _cap_button(b: Button) -> void:
	if is_instance_valid(b) and b.text != b.text.to_upper():
		b.text = b.text.to_upper()


func _capitalise_all_buttons() -> void:
	for b: Button in find_children("*", "Button", true, false):
		if b.get_class() == "Button" and b.text != b.text.to_upper():
			b.text = b.text.to_upper()


func _capitalise_bar() -> void:
	if _bottombar == null:
		return
	for b: Button in _bottombar.find_children("*", "Button", true, false):
		b.text = b.text.to_upper()


func _center_body() -> void:
	if _panel_body != null and not _panel_body.text.begins_with("[center]"):
		_panel_body.text = "[center]%s[/center]" % _panel_body.text


func _kyber_running_cached() -> bool:
	var now := Time.get_ticks_msec()
	if now - _kyber_running_checked_ms > 3000:
		_kyber_running_checked_ms = now
		_kyber_running_cache = KyberPluginInstaller.kyber_running()
	return _kyber_running_cache


func _kyber_runtime_state() -> Dictionary:
	_kyber_running_checked_ms = 0
	var running := _kyber_running_cached()
	var online := running and _kyber_link != null and _kyber_link.is_online()
	if running and not online:
		if _kyber_link != null:
			_kyber_link.retry_now()
		online = KyberLink.plugin_listening()
	return {"running": running, "plugin_online": online}


func _draw() -> void:
	if _galaxy_root == null:
		draw_rect(Rect2(Vector2.ZERO, size), Tokens.VOID)
	if state == null or _camera == null or _no_campaign:
		return

	var reachable := _reachable_ids()

	var overlay_fade := _overlay_fade()

	var pad_active := _keyboard_map_nav or (_controller != null and _controller.mode == ControllerDevice.Mode.GAMEPAD)
	var focus_id: StringName = &""
	if pad_active:
		focus_id = _pad_cursor_id
	elif _is_map_region() and not state.has_pending_battle():
		focus_id = _hover_id if _hover_id != &"" else _inspect_id
	var persistent_label := focus_id != &"" and overlay_fade < 0.6 \
		and _is_map_region() and not state.has_pending_battle()

	var drawn := {}
	var origin_id: StringName = selected_fleet.location if selected_fleet != null else &""
	for p: Planet in state.planets.values():
		for other_id in p.connections:
			var other: Planet = state.get_planet(other_id)
			if other == null:
				continue
			var a := String(p.id)
			var b := String(other_id)
			var key := "%s|%s" % [a, b] if a < b else "%s|%s" % [b, a]
			if drawn.has(key):
				continue
			drawn[key] = true
			var lit := reachable.has(other_id) or reachable.has(p.id)
			var lane_col := Color(0.66, 0.80, 1.0, 0.80) if lit else Color(0.60, 0.72, 0.98, 0.32)
			var width := 1.0
			var outgoing := false
			var from_planet := p
			var to_planet := other
			if selected_fleet != null and (p.id == origin_id or other_id == origin_id):
				var dest_id: StringName = other_id if p.id == origin_id else p.id
				if reachable.has(dest_id):
					outgoing = true
					lane_col = Tokens.LANE_ACTIVE
					width = 3.0
					if p.id != origin_id:
						from_planet = other
						to_planet = p
			_line_between(p, other, _faded(lane_col, overlay_fade), width)
			if outgoing:
				_draw_move_pulse(from_planet, to_planet, overlay_fade)

	if selected_fleet != null and pending_dest != &"":
		var from_planet: Planet = state.get_planet(selected_fleet.location)
		var to_planet: Planet = state.get_planet(pending_dest)
		if from_planet != null and to_planet != null:
			_line_between(from_planet, to_planet, _faded(Tokens.LANE_ACTIVE, overlay_fade), 3.0)

	for p: Planet in state.planets.values():
		var centre := _screen_position(p)
		var r := _screen_radius(p)

		if p.capturable and Faction.is_playable(p.owner):
			draw_arc(centre, r + 4.0, 0, TAU, 48, _faded(_owner_color(p.owner), overlay_fade), 2.0, true)

		if reachable.has(p.id):
			draw_arc(centre, r + 7.0, 0, TAU, 40, _faded(Tokens.LANE_ACTIVE, overlay_fade), 1.0, true)

		if p.id == pending_dest:
			draw_arc(centre, r + 7.0, 0, TAU, 40, _faded(Tokens.LANE_ACTIVE, overlay_fade), 2.5, true)

		var stationed := state.fleets_at(p.id)
		for i in stationed.size():
			var f: Fleet = stationed[i]
			var pip := centre + Vector2(-9.0 + i * 9.0, r + 13.0)
			var pip_colour := _owner_color(f.owner)
			if f == selected_fleet:
				draw_circle(pip, 6.0, _faded(Tokens.LANE_ACTIVE, overlay_fade))
			draw_circle(pip, 4.0, _faded(pip_colour, overlay_fade))

		if selected_fleet != null and p.id == selected_fleet.location:
			draw_arc(centre, r + 12.0, 0, TAU, 56, _faded(Tokens.WARNING, overlay_fade), 3.5, true)
			draw_arc(centre, r + 18.0, 0, TAU, 56, _faded(Tokens.WARNING, overlay_fade * 0.4), 1.5, true)
		elif selected_fleet == null:
			for f: Fleet in stationed:
				if _fleet_selectable(f):
					var top := centre + Vector2(0.0, -r - 12.0)
					draw_colored_polygon(PackedVector2Array([top + Vector2(-6, -7), top + Vector2(6, -7), top]),
						_faded(Tokens.LANE_ACTIVE, overlay_fade))
					break
		if p.id == _inspect_id and not (selected_fleet != null and p.id == selected_fleet.location):
			draw_arc(centre, r + 9.0, 0, TAU, 48, _faded(Tokens.TEXT, overlay_fade * 0.7), 1.5, true)
		var named := p.capturable
		if named and overlay_fade > 0.05 and not (persistent_label and p.id == focus_id):
			var strong := p.id == _hover_id or p.id == _inspect_id
			var col := Tokens.TEXT if strong else Tokens.TEXT_DIM
			_draw_map_label(centre + Vector2(0.0, r + 44.0), p.display_name,
				Tokens.FONT_MAP, 14 if strong else 13, _faded(col, overlay_fade))

	if _pad_cursor_drawn():
		var cursor_planet := state.get_planet(_pad_cursor_id)
		if cursor_planet != null:
			var cursor_centre := _screen_position(cursor_planet)
			var cursor_r := _screen_body_radius(cursor_planet)
			var ring_r := maxf(cursor_r + 10.0, 26.0)
			draw_arc(cursor_centre, ring_r, 0.0, TAU, 64, Color(0.0, 0.0, 0.0, 0.55), 6.0, true)
			draw_arc(cursor_centre, ring_r, 0.0, TAU, 64, Tokens.LANE_ACTIVE, 3.0, true)
			draw_arc(cursor_centre, ring_r + 5.0, 0.0, TAU, 64, _faded(Tokens.LANE_ACTIVE, 0.35), 1.5, true)
			if persistent_label and cursor_planet.capturable:
				_draw_map_label(cursor_centre + Vector2(0.0, ring_r + 24.0), cursor_planet.display_name,
					Tokens.FONT_MAP, 14, Tokens.TEXT)

	if not pad_active and focus_id != &"" and overlay_fade < 0.9:
		var mouse_planet := state.get_planet(focus_id)
		if mouse_planet != null:
			var mouse_centre := _screen_position(mouse_planet)
			var mouse_r := maxf(_screen_body_radius(mouse_planet) + 10.0, 26.0)
			draw_arc(mouse_centre, mouse_r, 0.0, TAU, 64, Color(0.0, 0.0, 0.0, 0.45), 5.0, true)
			draw_arc(mouse_centre, mouse_r, 0.0, TAU, 64, Tokens.TEXT, 2.5, true)
			if persistent_label and mouse_planet.capturable:
				_draw_map_label(mouse_centre + Vector2(0.0, mouse_r + 24.0), mouse_planet.display_name,
					Tokens.FONT_MAP, 14, Tokens.TEXT)


func _draw_map_label(at: Vector2, text: String, font: Font, font_size: int, col: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var w := 240.0
	var pos := at - Vector2(w if align == HORIZONTAL_ALIGNMENT_RIGHT else w * 0.5, 0.0)
	draw_string(font, pos + Vector2(1, 1), text, align, w, font_size, Color(0, 0, 0, col.a * 0.8))
	draw_string(font, pos, text, align, w, font_size, col)


static func _faded(c: Color, mult: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * mult)


func _overlay_fade() -> float:
	return 1.0 - smoothstep(0.3, 0.75, _zoom_t)


const LANE_EDGE_MARGIN := 4.0

func _line_between(a: Planet, b: Planet, col: Color, width: float) -> void:
	var pa := _screen_position(a)
	var pb := _screen_position(b)
	var seg := pb - pa
	var dist := seg.length()
	if dist < 0.01:
		return
	var dir := seg / dist
	var ra := _screen_radius(a) + LANE_EDGE_MARGIN
	var rb := _screen_radius(b) + LANE_EDGE_MARGIN
	if ra + rb >= dist:
		return
	draw_line(pa + dir * ra, pb - dir * rb, col, width, true)


const MOVE_PULSE_TRAVEL_S := 1.35
const MOVE_PULSE_TAIL := 0.55

func _draw_move_pulse(from: Planet, to: Planet, alpha: float) -> void:
	if alpha <= 0.01:
		return
	var pa := _screen_position(from)
	var pb := _screen_position(to)
	var seg := pb - pa
	var dist := seg.length()
	if dist < 0.01:
		return
	var dir := seg / dist
	var ra := _screen_radius(from) + LANE_EDGE_MARGIN
	var rb := _screen_radius(to) + LANE_EDGE_MARGIN
	if ra + rb >= dist:
		return
	var start := pa + dir * ra
	var end := pb - dir * rb
	if start.distance_to(end) < 6.0:
		return
	var span := 1.0 + MOVE_PULSE_TAIL
	var cycle_s := MOVE_PULSE_TRAVEL_S * span
	var phase := fmod(Time.get_ticks_msec() * 0.001 / cycle_s, 1.0)
	var base_head := phase * span - MOVE_PULSE_TAIL
	_draw_pulse_streak(start, end, base_head, alpha)
	_draw_pulse_streak(start, end, base_head + span, alpha)


func _draw_pulse_streak(start: Vector2, end: Vector2, head_f: float, alpha: float) -> void:
	var tail_f := head_f - MOVE_PULSE_TAIL
	var lo := maxf(tail_f, 0.0)
	var hi := minf(head_f, 1.0)
	if hi - lo < 0.002:
		return
	var steps := 24
	var pts := PackedVector2Array()
	var core_cols := PackedColorArray()
	var glow_cols := PackedColorArray()
	var core := Color(0.82, 0.97, 1.0)
	var glow := Color(0.30, 0.72, 1.0)
	for i in steps + 1:
		var s := lerpf(lo, hi, float(i) / float(steps))
		pts.append(start.lerp(end, s))
		var along := clampf((s - tail_f) / MOVE_PULSE_TAIL, 0.0, 1.0)
		var a := pow(along, 1.15) * alpha
		core_cols.append(Color(core, a))
		glow_cols.append(Color(glow, a * 0.24))
	draw_polyline_colors(pts, glow_cols, 11.0, true)
	draw_polyline_colors(pts, core_cols, 3.6, true)


func _reachable_ids() -> Dictionary:
	var out := {}
	if selected_fleet == null:
		return out
	var origin: Planet = state.get_planet(selected_fleet.location)
	if origin == null:
		return out
	for c in origin.connections:
		if state.fleet_at(c, selected_fleet.owner) == null:
			out[c] = true
	return out
