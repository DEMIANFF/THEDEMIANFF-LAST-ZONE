extends CanvasLayer
const PLAYER_HEALTH=preload("res://scripts/player/third_person_operator.gd")
## Transparent native touch HUD for the first Aurora training slice.
## Every button emits a real gameplay action; no decorative fake multiplayer.
signal fire_pressed
signal fire_released
signal fire_aim_changed(relative: Vector2)
signal crouch_pressed
signal heal_pressed
signal aurora_cover_pressed
signal aim_pressed
signal reload_pressed
signal weapon_pressed
signal inventory_equip_requested(slot: int)
signal supply_locker_requested
signal syringe_pressed
signal run_pressed
signal run_released
signal jump_pressed
signal movement_axis_changed(value: Vector2)
signal start_battle_requested
signal leave_to_lobby_requested
signal vehicle_action_requested
signal settings_requested
signal hud_editor_closed
const SAFE_SCREEN=preload("res://scripts/ui/safe_screen.gd")
const VIRTUAL_PAD = preload("res://scripts/ui/virtual_joystick.gd")
const DIRECTIONAL_FIRE = preload("res://scripts/ui/directional_fire_pad.gd")
const TACTICAL_RETICLE = preload("res://scripts/ui/scope_reticle.gd")
const TRAINING_RADAR = preload("res://scripts/ui/aurora_training_radar.gd")
const TACTICAL_MAP=preload("res://scripts/ui/aurora_tactical_map.gd")
const DAMAGE_COMPASS=preload("res://scripts/ui/aurora_damage_compass.gd")
const HUD_LAYOUT=preload("res://scripts/persistence/hud_layout.gd")
const HUD_EDITOR=preload("res://scripts/ui/hud_edit_surface.gd")
const HUD_ICON=preload("res://scripts/ui/hud_action_icon.gd")
const VEHICLE_SPEEDOMETER=preload("res://scripts/ui/aurora_vehicle_speedometer.gd")

var _weapon: Label
var _ammo: Label
var _quick_weapons: HBoxContainer
var _quick_weapon_buttons: Array[Button]=[]
var _quick_weapon_items: Dictionary={}
var _quick_weapon_active: int=-1
var _status: Label
var _fps: Label
var _compass: Label
var _hit: Label
var _incoming_hint: Label
var _damage_compass: Control
var _incoming_timer: float=0.0
var _health_label: Label
var _armor_label: Label
var _lila_ability_label: Label
var _lila_ability_seconds: float=0.0
var _lila_ability_displayed: int=-1
var _combat_feed_label: Label
var _hit_confirm_label: Label
var _zone_warning_label: Label
var _real_grenade_warning_label: Label
var _real_grenade_warning_left: float=0.0
var _reload_button: Button
var _reload_progress: ProgressBar
var _hit_confirm_timer: float=0.0
var _combat_events: Array[Dictionary]=[]
const MAX_VISIBLE_COMBAT_EVENTS: int=4
const COMBAT_EVENT_DURATION: float=4.5
var _hint: Label
var _hit_timer: float = 0.0
var _fps_clock: float = 0.0
# Navigation heading must not wait for the unrelated 600ms FPS counter.
# Only update Label.text if the actual compass bearing has changed.
var _heading_clock: float=0.0
# Direction/remaining-distance text derives from the same map waypoint.
# Throttle to 4Hz to avoid UI reallocations in 120Hz flight rendering.
var _airdrop_guidance_clock: float=0.0
var _ads: bool = false
var _run_latched: bool = false
var _run_button: Button
var _crouch_button: Button
var _aim_button: Button
var _medkit_button: Button
var _heal_progress_bar: ProgressBar
var _heal_channel_active: bool=false
var _cover_button: Button
var _cover_charges: int=0
var _cover_cooldown: float=0.0
var _training_radar: Control
var _map_button: Button
var _map_overlay: Control
var _crouching: bool = false
var _reticle: Control
var _battle_button: Button
var _battle_status: Label
var _ground_intel: Label
var _ground_intel_clock: float=0.0
var _eliminations_label: Label
var _health_meter: ProgressBar
var _armor_meter: ProgressBar
var _helmet_meter: ProgressBar
var _vitals_backdrop: Panel
var _helmet_level_live: int=0
var _damage_flash: ColorRect
var _result_window: PanelContainer
var _result_text: Label
var _jump_button: Button
var _vehicle_action_button: Button
var _vehicle_speed_label: Label
var _vehicle_speedometer: Control
var _driving_vehicle: bool=false
var _exit_button: Button
var _settings_button: Button
var _inventory_button: Button
var _supply_locker_button: Button
var _supply_locker_caption: Label
var _supply_locker_progress: ProgressBar
var _supply_allowed: bool=false
var _inventory_panel: PanelContainer
var _inventory_label: Label
var _inventory_close: Button
var _inventory_scroll: ScrollContainer
var _inventory_tiles: Dictionary={}
var _inventory_metrics: Label
var _inventory_ar: Button
var _inventory_awm: Button
const EXPANSION_WEAPONS=preload("res://scripts/combat/aurora_weapon_catalog.gd")
var _inventory_expansion_buttons: Dictionary={}
var _inventory_expansion_row: HFlowContainer
var _inventory_medkit: Button
var _inventory_syringe: Button
var _inventory_grenade: Button
var _grenade_button: Button
var _grenade_count: int=0
var _grenade_battle_mode: bool=false
var _grenade_controls_enabled: bool=true
signal grenade_requested
var air_stage: String="ground"
var _hud_layout: RefCounted
var _hud_editor: Control
var _hud_editor_label: Label
# When opened from the lobby, saving returns there without starting Training.
# In a real match or explicitly started Training, saving keeps the session open.
var return_to_lobby_on_save: bool=false
var _vibration_enabled: bool=false
var _hud_editing: bool=false
var _hud_selected: String=""


func _ready() -> void:
    _hud_layout=HUD_LAYOUT.new()
    var root := Control.new()
    root.name = "AuroraTacticalOverlay"
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)
    _damage_flash=ColorRect.new()
    _damage_flash.name="DamageFlash"
    _damage_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _damage_flash.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _damage_flash.color=Color(.80,.12,.10,0.0)
    root.add_child(_damage_flash)
    # UI-only, one unclickable CanvasItem. Actual incoming_fire events
    # feed it a direction; there is no enemy tracking or aim assistance.
    _damage_compass=DAMAGE_COMPASS.new()
    _damage_compass.name="AuroraRealDamageDirection"
    root.add_child(_damage_compass)

    var header := PanelContainer.new()
    header.name = "AuroraHeader"
    header.anchor_left = .01
    header.anchor_right = .46
    header.anchor_top = .025
    header.anchor_bottom = .025
    header.offset_top = 0
    header.offset_bottom = 54
    header.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var header_box := StyleBoxFlat.new()
    header_box.bg_color = Color(.025,.09,.14,.84)
    header_box.border_width_bottom = 2
    header_box.border_color = Color(.37,.72,.98)
    header.add_theme_stylebox_override("panel",header_box)
    root.add_child(header)

    _status = Label.new()
    _status.text = "THEDEMIAN: LAST ZONE / AURORA     ENTRENAMIENTO NATIVO"
    _status.add_theme_font_size_override("font_size",15)
    _status.add_theme_color_override("font_color",Color(.83,.95,.98))
    _status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    header.add_child(_status)

    _weapon = _text(root, "AR-7  /  ASALTO",.76,.085,21,Color(.90,.96,1),HORIZONTAL_ALIGNMENT_RIGHT)
    _ammo = _text(root, "30 / 180",.79,.137,22,Color(1,.79,.49),HORIZONTAL_ALIGNMENT_RIGHT)
    _build_quick_weapons(root)
    _fps = _text(root,"FPS —",.865,.028,13,Color(.67,.94,.81),HORIZONTAL_ALIGNMENT_RIGHT)
    _compass=_text(root,"N 000°",.45,.025,18,Color(.87,.97,1),HORIZONTAL_ALIGNMENT_CENTER)
    _compass.name="CameraHeading"
    _eliminations_label=_text(root,"BAJAS 0",.72,.027,16,Color(.99,.63,.55),HORIZONTAL_ALIGNMENT_LEFT)
    _health_label = _text(root,"SALUD 200 / 200",.018,.095,16,Color(.71,.98,.82),HORIZONTAL_ALIGNMENT_LEFT)
    _armor_label=_text(root,"",.018,.128,14,Color(.52,.85,1),HORIZONTAL_ALIGNMENT_LEFT)
    _armor_label.name="PlayerArmorStatus"
    _lila_ability_label=_text(root,"",.42,.17,15,
        Color(.87,.69,1.0),HORIZONTAL_ALIGNMENT_CENTER)
    _lila_ability_label.name="LilaTacticalAcceleration"
    _lila_ability_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _health_meter=ProgressBar.new()
    _health_meter.name="PlayerHealthMeter"
    _health_meter.anchor_left=.02
    _health_meter.anchor_right=.02
    _health_meter.anchor_top=.152
    _health_meter.anchor_bottom=.152
    _health_meter.offset_left=0
    _health_meter.offset_right=180
    _health_meter.offset_top=0
    _health_meter.offset_bottom=12
    _health_meter.show_percentage=false
    _health_meter.max_value=PLAYER_HEALTH.MAX_HEALTH
    _health_meter.value=PLAYER_HEALTH.MAX_HEALTH
    _health_meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var health_bg:=StyleBoxFlat.new()
    health_bg.bg_color=Color(.07,.12,.14,.91)
    var health_fill:=StyleBoxFlat.new()
    health_fill.bg_color=Color(.27,.78,.58,.93)
    _health_meter.add_theme_stylebox_override("background",health_bg)
    _health_meter.add_theme_stylebox_override("fill",health_fill)
    root.add_child(_health_meter)
    health_bg.set_corner_radius_all(4)
    health_fill.set_corner_radius_all(4)
    _vitals_backdrop=Panel.new()
    _vitals_backdrop.name="AuroraVitalsBackdrop"
    _vitals_backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var vitals_skin:=StyleBoxFlat.new()
    vitals_skin.bg_color=Color(.025,.045,.065,.68)
    vitals_skin.border_color=Color(.65,.79,.87,.34)
    vitals_skin.set_border_width_all(1)
    vitals_skin.set_corner_radius_all(7)
    _vitals_backdrop.add_theme_stylebox_override("panel",vitals_skin)
    root.add_child(_vitals_backdrop)
    root.move_child(_vitals_backdrop,_health_label.get_index())
    _armor_meter=_make_vitals_meter(root,"PlayerVestMeter",75.0,Color(.30,.79,1.0,.96))
    _helmet_meter=_make_vitals_meter(root,"PlayerHelmetMeter",45.0,Color(.85,.72,1.0,.96))
    _helmet_meter.visible=false
    _armor_label.add_theme_font_size_override("font_size",12)
    _armor_label.clip_text=true
    _armor_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    _battle_button=_button(root,"INICIAR BR",.63,.035,139,52,Color(.25,.39,.49),_battle_down)
    _battle_status=_text(root,"ENTRENAMIENTO",.46,.125,15,Color(.98,.85,.61),HORIZONTAL_ALIGNMENT_CENTER)
    _style_intel_label(_battle_status,Color(.028,.048,.068,.74),Color(.65,.78,.85,.38))
    _style_intel_label(_eliminations_label,Color(.065,.045,.055,.76),Color(.92,.56,.48,.55))
    _ground_intel=_text(root,"",.38,.18,12,
        Color(.99,.87,.53),HORIZONTAL_ALIGNMENT_CENTER)
    _ground_intel.name="RealGroundBattleIntel"
    _ground_intel.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _ground_intel.visible=false

    _training_radar=TRAINING_RADAR.new()
    _training_radar.anchor_left=.017
    _training_radar.anchor_right=.017
    _training_radar.anchor_top=.175
    _training_radar.anchor_bottom=.175
    _training_radar.offset_left=0
    _training_radar.offset_right=178
    _training_radar.offset_top=0
    _training_radar.offset_bottom=162
    root.add_child(_training_radar)

    _result_window=PanelContainer.new()
    _result_window.name="SectorMatchResult"
    _result_window.anchor_left=.32
    _result_window.anchor_right=.68
    _result_window.anchor_top=.30
    _result_window.anchor_bottom=.63
    _result_window.visible=false
    _result_window.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var end_bg:=StyleBoxFlat.new()
    end_bg.bg_color=Color(.035,.095,.17,.91)
    end_bg.border_color=Color(.51,.88,.97)
    end_bg.set_border_width_all(2)
    end_bg.set_corner_radius_all(15)
    _result_window.add_theme_stylebox_override("panel",end_bg)
    root.add_child(_result_window)
    _result_text=Label.new()
    _result_text.name="MatchResultsText"
    _result_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    _result_text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    _result_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    _result_text.add_theme_font_size_override("font_size",23)
    _result_text.add_theme_color_override("font_color",Color(.91,.98,1.0))
    _result_window.add_child(_result_text)

    _reticle = TACTICAL_RETICLE.new()
    _reticle.name = "AimReticle"
    _reticle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _reticle.mouse_filter=Control.MOUSE_FILTER_IGNORE
    root.add_child(_reticle)
    _hint = _text(root,"ARRASTRA PARA GIRAR  ·  IZQUIERDA PARA MOVER",.23,.94,12,Color(.68,.86,.90),HORIZONTAL_ALIGNMENT_CENTER)
    _hit = _text(root,"",.36,.375,21,Color(1,.80,.41),HORIZONTAL_ALIGNMENT_CENTER)
    _hit_confirm_label=_text(root,"",.54,.37,19,Color(1,.91,.43),HORIZONTAL_ALIGNMENT_LEFT)
    _hit_confirm_label.name="ConfirmedBulletDamage"
    _zone_warning_label=_text(root,"",.35,.255,17,Color(1,.43,.30),HORIZONTAL_ALIGNMENT_CENTER)
    _zone_warning_label.name="ActualZoneDistance"
    _real_grenade_warning_label=_text(root,"",.36,.215,15,
        Color(1.0,.61,.30),HORIZONTAL_ALIGNMENT_CENTER)
    _real_grenade_warning_label.name="LivePhysicalGrenadeThreat"
    # Keep directional distance and countdown legible on 964x434.
    _real_grenade_warning_label.add_theme_font_size_override("font_size",12)
    _real_grenade_warning_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _real_grenade_warning_label.visible=false
    _combat_feed_label=_text(root,"",.35,.185,12,Color(.91,.96,.99),HORIZONTAL_ALIGNMENT_RIGHT)
    _combat_feed_label.name="ActualEliminationFeed"
    _combat_feed_label.vertical_alignment=VERTICAL_ALIGNMENT_TOP
    _combat_feed_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _incoming_hint=_text(root,"",.39,.22,17,Color(1,.47,.37),HORIZONTAL_ALIGNMENT_CENTER)
    _incoming_hint.name="IncomingAttackDirection"
    _incoming_hint.mouse_filter=Control.MOUSE_FILTER_IGNORE

    var fire_pad: Control = DIRECTIONAL_FIRE.new()
    fire_pad.name="DirectionalFirePad"
    fire_pad.anchor_left=.905
    fire_pad.anchor_right=.905
    fire_pad.anchor_top=.70
    fire_pad.anchor_bottom=.70
    fire_pad.offset_left=-86
    fire_pad.offset_right=86
    fire_pad.offset_top=-86
    fire_pad.offset_bottom=86
    root.add_child(fire_pad)
    fire_pad.pressed.connect(_fire_down)
    fire_pad.released.connect(_fire_up)
    fire_pad.look_dragged.connect(func(delta: Vector2): fire_aim_changed.emit(delta))
    _aim_button=_button(root,"MIRA",.778,.66,74,62,Color(.12,.39,.49),_aim_down)
    _reload_button=_button(root,"RECARGA",.790,.80,81,59,Color(.14,.30,.37),_reload_down)
    # Child bar follows a HUD-edited reload button. It is not another touch
    # target and does not interfere with fire-pad drag or other fingers.
    _reload_progress=ProgressBar.new()
    _reload_progress.name="ActualReloadProgress"
    _reload_progress.position=Vector2(6,66)
    _reload_progress.size=Vector2(64,6)
    _reload_progress.show_percentage=false
    _reload_progress.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _reload_progress.max_value=100.0
    _reload_progress.value=0.0
    _reload_progress.visible=false
    var reload_track:=StyleBoxFlat.new()
    reload_track.bg_color=Color(.04,.08,.11,.90)
    var reload_fill:=StyleBoxFlat.new()
    reload_fill.bg_color=Color(.94,.74,.36,.97)
    _reload_progress.add_theme_stylebox_override("background",reload_track)
    _reload_progress.add_theme_stylebox_override("fill",reload_fill)
    _reload_button.add_child(_reload_progress)
    _button(root,"ARMA",.905,.87,79,59,Color(.19,.35,.41),_weapon_down)
    _run_button=_button(root,"CORRER",.11,.61,82,57,Color(.09,.30,.36),_run_down,_run_up)
    _jump_button=_button(root,"SALTAR",.685,.82,76,54,Color(.12,.34,.41),_jump_down)
    _crouch_button=_button(root,"AGACHAR",.68,.70,80,53,Color(.16,.30,.36),_crouch_down)
    _medkit_button=_button(root,"CURAR 2",.575,.855,84,56,Color(.20,.36,.29),_heal_down)
    # The progress bar is a child of the editable medkit button, so it
    # follows the player's saved HUD placement, scaling and transparency.
    _heal_progress_bar=ProgressBar.new()
    _heal_progress_bar.name="AuroraFirstAidProgress"
    _heal_progress_bar.position=Vector2(5,66)
    _heal_progress_bar.size=Vector2(68,7)
    _heal_progress_bar.min_value=0.0
    _heal_progress_bar.max_value=100.0
    _heal_progress_bar.value=0.0
    _heal_progress_bar.show_percentage=false
    _heal_progress_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _heal_progress_bar.visible=false
    var first_aid_track:=StyleBoxFlat.new()
    first_aid_track.bg_color=Color(.06,.11,.09,.88)
    var first_aid_fill:=StyleBoxFlat.new()
    first_aid_fill.bg_color=Color(.34,.91,.63,.98)
    _heal_progress_bar.add_theme_stylebox_override("background",first_aid_track)
    _heal_progress_bar.add_theme_stylebox_override("fill",first_aid_fill)
    _medkit_button.add_child(_heal_progress_bar)
    _cover_button=_button(root,"BARRERA 0",.52,.68,96,55,Color(.13,.53,.68),_cover_down)
    _cover_button.visible=false
    _cover_button.disabled=true
    _grenade_button=_button(root,"GRANADA",.48,.61,78,78,
        Color(.36,.38,.19),_quick_grenade_down)
    _grenade_button.visible=false
    _grenade_button.disabled=true
    _vehicle_action_button=_button(root,"CONDUCIR",.5,.60,92,74,
        Color(.24,.43,.30),func(): vehicle_action_requested.emit())
    _vehicle_action_button.name="AuroraRealVehicleAction"
    _vehicle_action_button.visible=false
    _vehicle_action_button.disabled=true
    _vehicle_speed_label=_text(root,"",.49,.45,15,
        Color(.86,.96,.75),HORIZONTAL_ALIGNMENT_CENTER)
    _vehicle_speed_label.name="RealVehicleSpeedKMH"
    _vehicle_speed_label.visible=false
    _vehicle_speedometer=VEHICLE_SPEEDOMETER.new()
    _vehicle_speedometer.name="AuroraVehicleSpeedometer"
    _vehicle_speedometer.anchor_left=.98
    _vehicle_speedometer.anchor_right=.98
    _vehicle_speedometer.anchor_top=.40
    _vehicle_speedometer.anchor_bottom=.40
    _vehicle_speedometer.offset_left=-158
    _vehicle_speedometer.offset_right=-14
    _vehicle_speedometer.offset_top=0
    _vehicle_speedometer.offset_bottom=144
    _vehicle_speedometer.visible=false
    root.add_child(_vehicle_speedometer)
    _exit_button=_button(root,"LOBBY",.936,.255,95,46,Color(.13,.27,.43),_return_lobby)
    _settings_button=_button(root,"AJUSTES",.85,.255,78,78,
        Color(.16,.34,.44),func(): settings_requested.emit())
    _inventory_button=_button(root,"MOCHILA",.75,.255,105,46,
        Color(.17,.35,.41),_toggle_inventory)
    _inventory_button.disabled=true
    # Context-sensitive world interaction, not a permanently visible
    # decorative control. Director decides the true reachable/visible
    # physical supply locker; the HUD never creates resources itself.
    _supply_locker_button=_button(root,"ABRIR DEPÓSITO",.42,.53,138,61,
        Color(.31,.43,.29),func(): supply_locker_requested.emit())
    _supply_locker_button.name="AuroraPhysicalSupplyInteraction"
    _supply_locker_button.disabled=true
    _supply_locker_button.visible=false
    _supply_locker_progress=ProgressBar.new()
    _supply_locker_progress.name="AuroraPhysicalLockerSearchProgress"
    _supply_locker_progress.position=Vector2(5,57)
    _supply_locker_progress.size=Vector2(125,7)
    _supply_locker_progress.max_value=100.0
    _supply_locker_progress.value=0.0
    _supply_locker_progress.show_percentage=false
    _supply_locker_progress.visible=false
    _supply_locker_progress.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _supply_locker_button.add_child(_supply_locker_progress)
    _supply_locker_caption=_text(
        root,"",.42,.49,14,Color(.98,.87,.58),
        HORIZONTAL_ALIGNMENT_CENTER)
    _supply_locker_caption.name="AuroraPhysicalSupplyCaption"
    _supply_locker_caption.visible=false
    _supply_locker_caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
    # The minimap itself is the ONLY opener, as in the reference footage.
    # Keep the legacy MAPA node solely for saved HUD preset compatibility:
    # it is an invisible touch target over the radar, not a second circle.
    _map_button=_button(root,"MAPA",.017,.175,178,162,
        Color(.0,.0,.0),_toggle_map)
    _map_button.text=""
    _map_button.tooltip_text="Abrir mapa táctico Aurora"
    var map_hitbox_style:=StyleBoxEmpty.new()
    for state in ["normal","hover","pressed","disabled","focus"]:
        _map_button.add_theme_stylebox_override(state,map_hitbox_style)
    _inventory_panel=PanelContainer.new()
    _inventory_panel.name="RealMatchInventory"
    _inventory_panel.visible=false
    _inventory_panel.mouse_filter=Control.MOUSE_FILTER_STOP
    var inventory_skin:=StyleBoxFlat.new()
    inventory_skin.bg_color=Color(.025,.075,.11,.95)
    inventory_skin.border_color=Color(.25,.76,.86,.91)
    inventory_skin.set_border_width_all(2)
    inventory_skin.set_corner_radius_all(10)
    _inventory_panel.add_theme_stylebox_override("panel",inventory_skin)
    root.add_child(_inventory_panel)
    # The old 290x169 card clipped weapon buttons, syringe and grenades.
    # Fixed header + scrolling content keep touch targets reachable on 964x434.
    var inventory_shell:=VBoxContainer.new()
    inventory_shell.name="AuroraInventoryShell"
    inventory_shell.add_theme_constant_override("separation",4)
    _inventory_panel.add_child(inventory_shell)
    var inventory_header:=HBoxContainer.new()
    inventory_header.name="AuroraInventoryHeader"
    inventory_header.add_theme_constant_override("separation",6)
    inventory_shell.add_child(inventory_header)
    _inventory_label=Label.new()
    _inventory_label.name="RealInventoryContents"
    _inventory_label.add_theme_font_size_override("font_size",17)
    _inventory_label.add_theme_color_override("font_color",Color(1.0,.87,.55))
    _inventory_label.text="EQUIPO AURORA / SIN PARTIDA"
    _inventory_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    _inventory_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    inventory_header.add_child(_inventory_label)
    _inventory_close=Button.new()
    _inventory_close.name="CloseRealInventory"
    _inventory_close.text="CERRAR"
    _inventory_close.custom_minimum_size=Vector2(74,39)
    _inventory_close.pressed.connect(func(): _inventory_panel.hide())
    inventory_header.add_child(_inventory_close)
    _inventory_scroll=ScrollContainer.new()
    _inventory_scroll.name="RealInventoryScroll"
    _inventory_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    _inventory_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
    _inventory_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    _inventory_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
    _inventory_scroll.custom_minimum_size=Vector2(0,145)
    inventory_shell.add_child(_inventory_scroll)
    var contents:=VBoxContainer.new()
    contents.name="InventoryActions"
    contents.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    contents.add_theme_constant_override("separation",6)
    _inventory_scroll.add_child(contents)
    var grid:=GridContainer.new()
    grid.name="RealInventoryEquipmentGrid"
    grid.columns=2
    grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    grid.add_theme_constant_override("h_separation",5)
    grid.add_theme_constant_override("v_separation",5)
    contents.add_child(grid)
    for key in ["ar","awm","backpack","armor","supplies","tactical"]:
        var slot:=PanelContainer.new()
        slot.name="InventoryTile_"+key
        slot.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        var skin:=StyleBoxFlat.new()
        skin.bg_color=Color(.055,.112,.15,.92)
        skin.border_color=Color(.24,.48,.56,.82)
        skin.set_border_width_all(1)
        skin.set_corner_radius_all(5)
        skin.content_margin_left=6
        skin.content_margin_right=6
        skin.content_margin_top=4
        skin.content_margin_bottom=4
        slot.add_theme_stylebox_override("panel",skin)
        grid.add_child(slot)
        var caption:=Label.new()
        caption.name="InventoryValue_"+key
        caption.custom_minimum_size=Vector2(136,40)
        caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        caption.add_theme_font_size_override("font_size",13)
        caption.add_theme_color_override("font_color",Color(.89,.96,.99))
        caption.text="SIN DATOS"
        caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
        slot.add_child(caption)
        _inventory_tiles[key]=caption
    _inventory_metrics=Label.new()
    _inventory_metrics.name="RealInventoryCombatMetrics"
    _inventory_metrics.text="RECOGIDOS 0 · DAÑO 0 · PRECISIÓN 0%"
    _inventory_metrics.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    _inventory_metrics.add_theme_font_size_override("font_size",12)
    _inventory_metrics.add_theme_color_override("font_color",Color(.7,.85,.9))
    _inventory_metrics.mouse_filter=Control.MOUSE_FILTER_IGNORE
    contents.add_child(_inventory_metrics)
    var selectors:=HBoxContainer.new()
    selectors.name="InventoryWeaponSelectors"
    selectors.add_theme_constant_override("separation",8)
    contents.add_child(selectors)
    _inventory_ar=Button.new()
    _inventory_ar.name="EquipAR"
    _inventory_ar.text="EQUIPAR AR-7"
    _inventory_ar.custom_minimum_size=Vector2(125,35)
    _inventory_ar.pressed.connect(func():
        _inventory_panel.hide()
        inventory_equip_requested.emit(0))
    selectors.add_child(_inventory_ar)
    _inventory_awm=Button.new()
    _inventory_awm.name="EquipAWM"
    _inventory_awm.text="EQUIPAR AWM"
    _inventory_awm.custom_minimum_size=Vector2(125,35)
    _inventory_awm.pressed.connect(func():
        _inventory_panel.hide()
        inventory_equip_requested.emit(1))
    selectors.add_child(_inventory_awm)
    _inventory_expansion_row=HFlowContainer.new()
    _inventory_expansion_row.visible=false
    contents.add_child(_inventory_expansion_row)
    for slot in range(EXPANSION_WEAPONS.SCAR,EXPANSION_WEAPONS.ENTRIES.size()):
        var equip_button:=Button.new()
        equip_button.name="Equip"+str(EXPANSION_WEAPONS.ENTRIES[slot]["short"])
        equip_button.custom_minimum_size=Vector2(125,35)
        equip_button.pressed.connect(func():
            _inventory_panel.hide()
            inventory_equip_requested.emit(slot))
        _inventory_expansion_row.add_child(equip_button)
        _inventory_expansion_buttons[slot]=equip_button
    _inventory_medkit=Button.new()
    _inventory_medkit.name="UseMedkitInventory"
    _inventory_medkit.visible=false
    _inventory_medkit.custom_minimum_size=Vector2(0,40)
    _inventory_medkit.pressed.connect(func():
        _inventory_panel.hide()
        heal_pressed.emit())
    contents.add_child(_inventory_medkit)
    _inventory_syringe=Button.new()
    _inventory_syringe.name="UseSyringe"
    _inventory_syringe.visible=false
    _inventory_syringe.custom_minimum_size=Vector2(0,40)
    _inventory_syringe.pressed.connect(func():
        _inventory_panel.hide()
        syringe_pressed.emit())
    contents.add_child(_inventory_syringe)
    _inventory_grenade=Button.new()
    _inventory_grenade.name="ThrowGrenade"
    _inventory_grenade.visible=false
    _inventory_grenade.custom_minimum_size=Vector2(0,40)
    _inventory_grenade.pressed.connect(func():
        _inventory_panel.hide()
        grenade_requested.emit())
    contents.add_child(_inventory_grenade)
    var pad: Control=VIRTUAL_PAD.new()
    pad.name="MovePad"
    pad.anchor_left=.05
    pad.anchor_right=.05
    pad.anchor_top=.66
    pad.anchor_bottom=.66
    pad.offset_left=0
    pad.offset_right=245
    pad.offset_top=0
    pad.offset_bottom=215
    root.add_child(pad)
    pad.connect("vector_changed",func(axis: Vector2): movement_axis_changed.emit(axis))
    _build_hud_editor(root)
    _map_overlay=TACTICAL_MAP.new()
    _map_overlay.visible=false
    root.add_child(_map_overlay)
    _map_overlay.connect("waypoint_changed",func(point: Vector2):
        _training_radar.call("set_waypoint",point)
        _refresh_airdrop_waypoint_guidance()
        _refresh_ground_battle_intel())
    _training_radar.call("set_waypoint",_map_overlay.get("waypoint"))
    apply_ui_settings()
    get_viewport().size_changed.connect(_layout)
    _layout.call_deferred()


func _style_intel_label(label: Label,bg: Color,edge: Color) -> void:
    var plate:=StyleBoxFlat.new()
    plate.bg_color=bg
    plate.border_color=edge
    plate.set_border_width_all(1)
    plate.set_corner_radius_all(5)
    label.add_theme_stylebox_override("normal",plate)
    label.clip_text=true
    label.mouse_filter=Control.MOUSE_FILTER_IGNORE


func _text(parent: Control,value: String,x: float,y: float,size: int,color: Color,align: HorizontalAlignment) -> Label:
    var l := Label.new()
    l.text=value
    l.anchor_left=x
    l.anchor_right=x+.18
    l.anchor_top=y
    l.anchor_bottom=y
    l.offset_right=10
    l.offset_bottom=50
    l.horizontal_alignment=align
    l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size",size)
    l.add_theme_color_override("font_color",color)
    l.add_theme_color_override("font_shadow_color",Color.BLACK)
    l.add_theme_constant_override("shadow_offset_x",1)
    l.add_theme_constant_override("shadow_offset_y",2)
    l.mouse_filter=Control.MOUSE_FILTER_IGNORE
    parent.add_child(l)
    return l


func _button(root: Control,label: String,x: float,y: float,w: float,h: float,color: Color,down: Callable,up: Callable=Callable()) -> Button:
    var button := Button.new()
    button.name=label
    button.text=label
    button.anchor_left=x
    button.anchor_right=x
    button.anchor_top=y
    button.anchor_bottom=y
    button.offset_left=-w*.5
    button.offset_right=w*.5
    button.offset_top=-h*.5
    button.offset_bottom=h*.5
    button.focus_mode=Control.FOCUS_NONE
    button.add_theme_font_size_override("font_size",12 if label.length()>6 else 15)
    var normal:=StyleBoxFlat.new()
    normal.bg_color=Color(color.r*.78,color.g*.76,color.b*.80,.88)
    normal.border_color=Color(.37,.76,.94,.86)
    normal.set_border_width_all(2)
    # Circular gameplay actions, not rounded rectangles. Non-gameplay BR
    # launch remains rectangular. Style radius is not enough on its own:
    # _layout also assigns genuinely square hit rectangles to every action.
    normal.set_corner_radius_all(100 if label!="INICIAR BR" else 12)
    normal.shadow_color=Color(0,0,0,.22)
    normal.shadow_size=3
    var pressed:=normal.duplicate() as StyleBoxFlat
    pressed.bg_color=color.lightened(.19)
    button.add_theme_stylebox_override("normal",normal)
    button.add_theme_stylebox_override("hover",normal)
    button.add_theme_stylebox_override("disabled",normal)
    button.add_theme_stylebox_override("pressed",pressed)
    button.button_down.connect(down)
    if up.is_valid():
        button.button_up.connect(up)
    root.add_child(button)
    if HUD_ICON.IDS.has(label):
        # Preserve the actual Button and legacy text/ID contracts. The
        # child alone paints the icon and cannot intercept multitouch.
        for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
            button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
        for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color","font_hover_pressed_color","font_outline_color"]:
            button.add_theme_color_override(state,Color.TRANSPARENT)
        button.tooltip_text=label
        var art: Control=HUD_ICON.new()
        art.name="AuroraActionIcon"
        art.action=HUD_ICON.IDS[label]
        button.add_child(art)
    return button


func _toggle_map() -> void:
    if _hud_editing or _map_overlay==null:
        return
    _map_overlay.visible=not _map_overlay.visible
    if _map_overlay.visible:
        # Opening the map by tapping the real minimap must show the actual
        # player neighbourhood, not the stale remote point from the last
        # pan/zoom. Keep waypoint and physical safe-zone state untouched.
        _map_overlay.call("_follow")
        _map_overlay.queue_redraw()


func set_tactical_map_sources(character: CharacterBody3D,world: StaticBody3D,
        match_director: Node3D) -> void:
    if _map_overlay!=null:
        _map_overlay.call("set_sources",character,world,match_director)
        _map_overlay.call("_ensure_terrain_texture")
        if _training_radar!=null:
            _training_radar.call("set_sector_director",match_director)
            _training_radar.set("map_texture",_map_overlay.get("_terrain_texture"))
            _training_radar.queue_redraw()


func apply_ui_settings() -> void:
    var cfg:=ConfigFile.new()
    cfg.load("user://aurora_ui_options.cfg")
    _vibration_enabled=bool(cfg.get_value("ui","vibration",false))
    if _fps:
        _fps.visible=bool(cfg.get_value("ui","show_fps",true))
    if _training_radar:
        _training_radar.set("rotate_with_camera",bool(cfg.get_value(
            "ui","radar_rotation",true)))
        _training_radar.queue_redraw()


func reload_hud_layout() -> void:
    _hud_layout=HUD_LAYOUT.new()
    if is_node_ready():
        _layout()


func _return_lobby() -> void:
    leave_to_lobby_requested.emit()


func _quick_grenade_down() -> void:
    if _grenade_button==null or _grenade_button.disabled or _hud_editing:
        return
    if _inventory_panel!=null and _inventory_panel.visible:
        return
    if _map_overlay!=null and _map_overlay.visible:
        return
    grenade_requested.emit()


func _refresh_grenade_button() -> void:
    if _grenade_button==null:
        return
    var live: bool=_grenade_battle_mode and _grenade_controls_enabled and (
        air_stage=="ground") and not _driving_vehicle
    _grenade_button.visible=live or _hud_editing
    _grenade_button.disabled=not live or _grenade_count<=0 or _hud_editing
    _grenade_button.text="GRANADA\n%d"%_grenade_count


func set_air_stage(value: String) -> void:
    reset_controls()
    air_stage=value
    var airborne: bool=value!="ground"
    var overlay: Control=get_node("AuroraTacticalOverlay") as Control
    # Combat UI is irrelevant while riding the aircraft or descending.
    if _inventory_panel:
        _inventory_panel.visible=false
    set_supply_interaction("",false)
    for name in ["DirectionalFirePad","MIRA","RECARGA","ARMA","AGACHAR","CURAR 2","CORRER","BARRERA 0","MOCHILA"]:
        var control: Control=overlay.get_node_or_null(name) as Control
        if control:
            control.visible=not airborne
    var pad: Control=overlay.get_node_or_null("MovePad") as Control
    if pad:
        pad.visible=value!="aircraft"
    if _reticle:
        _reticle.visible=not airborne
    for indicator in [_weapon,_ammo,_eliminations_label,_health_label,_health_meter,_armor_label,_armor_meter,_vitals_backdrop]:
        if indicator:
            indicator.visible=not airborne
    if _helmet_meter:
        _helmet_meter.visible=not airborne and _helmet_level_live>0
    # A plane without a visible minimap has no discoverable way to choose
    # a landing destination. Keep the SAME real radar + hidden touch target
    # available in flight, freefall and parachute; hide combat controls.
    if _training_radar:
        _training_radar.visible=true
    if _map_button:
        _map_button.disabled=false
    if _jump_button:
        _jump_button.text="SALTAR DEL AVIÓN" if value=="aircraft" else "PARACAÍDAS" if value=="freefall" else "SALTAR"
        _jump_button.custom_minimum_size=Vector2(140,58) if airborne else Vector2.ZERO
        _jump_button.visible=value!="parachute"
        _jump_button.disabled=value=="parachute"
    if _battle_button:
        _battle_button.disabled=airborne or _battle_button.text=="EN PARTIDA"
    if _status and airborne:
        _status.text="AURORA / "+("RUTA AÉREA" if value=="aircraft" else "CAÍDA LIBRE" if value=="freefall" else "ATERRIZAJE")
    _layout()
    _refresh_grenade_button()
    _refresh_quick_weapons()
    if _battle_status and airborne and value!="aircraft":
        _battle_status.text=(
            "CAÍDA LIBRE / ABRE PARACAÍDAS" if value=="freefall"
            else "PARACAÍDAS / PREPARA ATERRIZAJE")
    _airdrop_guidance_clock=0.0
    if airborne:
        _refresh_airdrop_waypoint_guidance()
    _refresh_ground_battle_intel()


## A 4Hz read-only indication of actual map targets and physical supplies.
## The same waypoint persists from the plane into combat; if none was set,
## nearby real ammo/medical/equipment and optional drivable cars take its
## place. This banner is not shown during training, aircraft or results.
func _refresh_ground_battle_intel() -> void:
    if _ground_intel==null or _training_radar==null:
        return
    _ground_intel.visible=false
    if air_stage!="ground" or _hud_editing:
        return
    var director: Node3D=_training_radar.get("_sector_director") as Node3D
    var actor: CharacterBody3D=_training_radar.get("player") as CharacterBody3D
    if (not is_instance_valid(director) or not is_instance_valid(actor) or
            actor.royale_eliminated or str(director.get("mode"))!="sector_battle"
            or bool(director.get("match_ended"))):
        return
    var target: Dictionary=_training_radar.call("landing_waypoint_guidance")
    if not target.is_empty():
        var metres: int=roundi(float(target["distance_m"]))
        var angle: float=float(target["relative_degrees"])
        var direction: String="FRENTE"
        if metres<12:
            direction="CERCA"
        elif absf(angle)>=150.0:
            direction="DETRAS"
        elif angle>22.0:
            direction="DERECHA"
        elif angle< -22.0:
            direction="IZQUIERDA"
        _ground_intel.text="DESTINO %d m · %s"%[metres,direction]
        _ground_intel.visible=true
        return
    var resources: Array=_training_radar.call("nearby_physical_resources")
    if not resources.is_empty():
        var first: Dictionary=resources[0]
        var kind: String=str(first["kind"])
        var label: String=("BOTIQUIN" if kind=="medkit"
            else "MUNICION" if kind.begins_with("ammo")
            else "EQUIPO" if kind.begins_with("vest") or
            kind.begins_with("helmet") or kind.begins_with("backpack")
            else "SUMINISTROS")
        _ground_intel.text="%s A %d m"%[
            label,roundi(float(first["meters"]))]
        _ground_intel.visible=true
        return
    var cars: Array=_training_radar.call("nearby_physical_vehicles")
    if not cars.is_empty():
        var car_at: Vector2=cars[0]
        var player_at:=Vector2(actor.global_position.x,
            actor.global_position.z)
        _ground_intel.text="VEHICULO REAL A %d m"%roundi(
            player_at.distance_to(car_at))
        _ground_intel.visible=true


## Read the live, persisted tactical waypoint instead of drawing a fictitious
## compass bearing. When it is cleared the flight instructions return at once.
func _refresh_airdrop_waypoint_guidance() -> void:
    if air_stage=="ground" or _hint==null or _training_radar==null:
        return
    var state: Dictionary=_training_radar.call("landing_waypoint_guidance")
    if state.is_empty():
        _hint.text=(
            "TOCA EL MINIMAPA PARA VER LA RUTA" if air_stage=="aircraft"
            else "JOYSTICK PARA DIRIGIR · MINIMAPA ACTIVO")
        return
    var distance: float=float(state.get("distance_m",0.0))
    var relative: float=float(state.get("relative_degrees",0.0))
    var bearing: String="AL FRENTE"
    if distance<12.0:
        bearing="DESTINO CERCA"
    elif absf(relative)>=150.0:
        bearing="DETRÁS"
    elif relative>=22.0:
        bearing="A LA DERECHA"
    elif relative<=-22.0:
        bearing="A LA IZQUIERDA"
    _hint.text="OBJETIVO %d m · %s"%[roundi(distance),bearing]


## The aircraft HUD uses the live 13-second flight timer, not a fake
## pre-rendered progress bar. Throttled from the real physics sequence at
## 4 Hz so it does not churn strings on a 120 Hz mobile display.
func set_aircraft_route_progress(seconds_elapsed: float,
        flight_duration: float) -> void:
    if air_stage!="aircraft" or _battle_status==null:
        return
    var total: float=maxf(.01,flight_duration)
    var fraction: float=clampf(seconds_elapsed/total,0.0,1.0)
    var remaining: int=ceili(maxf(0.0,total-seconds_elapsed))
    _battle_status.text="VUELO AURORA  |  SALTO EN %ds  |  RUTA %d%%"%[
        remaining,roundi(fraction*100.0)]


func _battle_down() -> void:
    start_battle_requested.emit()


func set_eliminations(kills: int) -> void:
    if _eliminations_label:
        _eliminations_label.text="BAJAS "+str(kills)


func show_damage_feedback(amount: float) -> void:
    if _damage_flash:
        _damage_flash.color.a=clampf(amount/80.0,.12,.25)


func clear_match_result() -> void:
    if _result_window:
        _result_window.visible=false


func show_match_result(victory: bool,kills: int,seconds_alive: int,
        rank: int=1,participants: int=9,damage: int=0,loot_count: int=0,
        accuracy: int=0,headshots: int=0) -> void:
    if not _result_window or not _result_text:
        return
    var summary: String="VICTORIA AURORA" if victory else "ELIMINADA"
    var minutes: String=str(int(seconds_alive/60)).pad_zeros(2)
    var seconds: String=str(seconds_alive%60).pad_zeros(2)
    _result_text.text=summary+"\nPOSICIÓN: #%d / %d"%[
        maxi(1,rank),maxi(1,participants)]
    _result_text.text+="\nBAJAS: %d | DAÑO: %d | BOTÍN: %d"%[
        maxi(0,kills),maxi(0,damage),maxi(0,loot_count)]
    _result_text.text+="\nPRECISIÓN: %d%% | CABEZA: %d"%[
        clampi(accuracy,0,100),maxi(0,headshots)]
    _result_text.text+="\nTIEMPO: "+minutes+":"+seconds+"\nREINICIAR BR"
    _result_window.visible=true


func set_sector_zone(center: Vector2,radius: float) -> void:
    if _training_radar:
        _training_radar.call("set_zone",center,radius)


func set_next_sector_zone(center: Vector2,radius: float) -> void:
    if _training_radar:
        _training_radar.call("set_next_zone",center,radius)


func clear_next_sector_zone() -> void:
    if _training_radar:
        _training_radar.call("clear_next_zone")


func set_radar_battle_mode(enabled: bool) -> void:
    _grenade_battle_mode=enabled
    _refresh_grenade_button()
    if _training_radar:
        _training_radar.call("set_battle_mode",enabled)


func note_enemy_gunfire(at: Vector3) -> void:
    if _training_radar:
        _training_radar.call("note_enemy_gunfire",at)


func clear_radar_gunfire() -> void:
    if _training_radar:
        _training_radar.call("clear_gunfire")


func set_battle_button(label: String) -> void:
    if _battle_button:
        _battle_button.text=label
        _battle_button.disabled=label=="EN PARTIDA"
        _battle_button.visible=label in ["INICIAR BR","REINICIAR BR"]


## The same mobile joystick steers/accelerates the four-wheel physics.
## This action is invisible unless a verified real car exists within range.
func set_vehicle_context(can_enter: bool,driving: bool,speed_kmh: float) -> void:
    var was_driving: bool=_driving_vehicle
    _driving_vehicle=driving
    _refresh_grenade_button()
    _refresh_quick_weapons()
    if _vehicle_action_button==null:
        return
    _vehicle_action_button.visible=driving or can_enter
    _vehicle_action_button.disabled=not (driving or can_enter)
    _vehicle_action_button.text="BAJAR" if driving else "CONDUCIR"
    if _vehicle_speed_label:
        # Kept as a stable accessible/QA node; the radial gauge is the visible dial.
        _vehicle_speed_label.visible=false
        _vehicle_speed_label.text="AUTO %d km/h"%roundi(speed_kmh)
    if _vehicle_speedometer:
        _vehicle_speedometer.visible=driving
        _vehicle_speedometer.call("set_speed",speed_kmh)
    # Preserve aircraft/parachute controls. Near-vehicle polling at 4 Hz
    # may never change button visibility unless riding mode actually flips.
    if was_driving==driving:
        return
    var root: Control=get_node_or_null("AuroraTacticalOverlay")
    if root:
        var fire_pad: Control=root.get_node_or_null("DirectionalFirePad")
        if fire_pad:
            fire_pad.visible=not driving and air_stage=="ground"
    for control in [_aim_button,_reload_button,_medkit_button,
            _cover_button,_crouch_button,_inventory_button]:
        if control:
            control.visible=not driving and air_stage=="ground"
    if _jump_button:
        _jump_button.visible=not driving  # usable for airborne controls too


func set_sector_state(status: String, alive: int, safe_radius: float, elapsed_seconds: int) -> void:
    if _battle_status:
        var radius_label: String=("%.2fm"%safe_radius if safe_radius<1.0
            else "%.1fm"%safe_radius if safe_radius<3.0
            else "%dm"%roundi(safe_radius))
        _battle_status.text=status+"  |  "+str(alive)+" VIVOS  |  "+radius_label+"  |  "+str(int(elapsed_seconds/60)).pad_zeros(2)+":"+str(elapsed_seconds%60).pad_zeros(2)
    if _status:
        _status.text="THEDEMIANFF / AURORA     "+status


func _fire_down() -> void:
    if _vibration_enabled and OS.has_feature("mobile"):
        Input.vibrate_handheld(10)
    fire_pressed.emit()


func _fire_up() -> void:
    fire_released.emit()


func _aim_down() -> void:
    aim_pressed.emit()


func _reload_down() -> void:
    reload_pressed.emit()


func _weapon_down() -> void:
    weapon_pressed.emit()


func _run_down() -> void:
    # Tap-to-toggle sprint: a player can run using one left-side finger.
    _run_latched = not _run_latched
    if _run_latched:
        run_pressed.emit()
    else:
        run_released.emit()
    if _run_button:
        _run_button.text = "CORRIENDO" if _run_latched else "CORRER"


func _run_up() -> void:
    pass  # Releasing the sprint button must not deactivate sprint.


func cancel_sprint() -> void:
    # Fire, match transition or focus loss can cancel sprint externally.
    # The HUD state must never disagree with the real player movement mode.
    if _run_latched:
        _run_latched=false
        if _run_button:
            _run_button.text="CORRER"
        run_released.emit()


func _jump_down() -> void:
    jump_pressed.emit()


func _heal_down() -> void:
    heal_pressed.emit()


func _cover_down() -> void:
    aurora_cover_pressed.emit()


func set_aurora_cover_count(charges: int,cooldown: float=0.0) -> void:
    _cover_charges=maxi(0,charges)
    _cover_cooldown=maxf(0.0,cooldown)
    if _cover_button:
        _cover_button.text="BARRERA %d"%_cover_charges
        _cover_button.set_meta("hud_cooldown",_cover_cooldown)
        _cover_button.disabled=_cover_charges<=0 or _cover_cooldown>0.0 or air_stage!="ground"


func _toggle_inventory() -> void:
    if air_stage!="ground" or _inventory_button.disabled:
        return
    _inventory_panel.visible=not _inventory_panel.visible
    if _inventory_panel.visible and _supply_locker_button!=null:
        _supply_locker_button.hide()
        _supply_locker_caption.hide()
    if _inventory_panel.visible and _inventory_scroll!=null:
        _inventory_scroll.scroll_vertical=0
        if _map_overlay!=null:
            _map_overlay.visible=false


## Only paints data from TrainingCombat.inventory_snapshot() after actual
## physical loot or weapon actions; never creates items or money in the HUD.
static func inventory_tile_text(key: String,items: Dictionary) -> String:
    match key:
        "ar":
            return "AR-7 / %d + %d\n%s"%[
                int(items.get("ar_loaded",0)),int(items.get("ar_reserve",0)),
                "DISPONIBLE" if bool(items.get("ar_owned",false)) else "NO RECOGIDA"]
        "awm":
            return "AWM / %d + %d\n%s"%[
                int(items.get("awm_loaded",0)),int(items.get("awm_reserve",0)),
                "DISPONIBLE" if bool(items.get("awm_owned",false)) else "SIN RECOGER"]
        "backpack":
            var level: int=clampi(int(items.get("backpack",0)),0,3)
            return "MOCHILA\n"+(
                "NIVEL %d"%level if level>0 else "SIN EQUIPAR")
        "armor":
            var vest: int=maxi(0,int(items.get("vest_level",0)))
            var helmet: int=maxi(0,int(items.get("helmet_level",0)))
            return "CHALECO N%d %d\nCASCO N%d %d"%[
                vest,int(items.get("armor",0)),
                helmet,int(items.get("helmet",0))]
        "supplies":
            return "BOTIQUINES %d\nJERINGAS %d"%[
                int(items.get("medkits",0)),int(items.get("syringes",0))]
        "tactical":
            return "GRANADAS %d\nBARRERAS %d"%[
                int(items.get("grenades",0)),int(items.get("covers",0))]
        _:
            return "SIN DATOS"


## Render only interaction targets validated by the actual director.
## The button never bypasses world occlusion, distance or round state.
func set_supply_interaction(caption: String,allowed: bool) -> void:
    _supply_allowed=allowed
    # A search in progress remains visible but the button cannot be
    # pressed again. The director owns the timer and interruption logic.
    if _supply_locker_progress!=null and _supply_locker_progress.visible:
        return
    if _supply_locker_button==null or _supply_locker_caption==null:
        return
    var show: bool=allowed and air_stage=="ground" and (
        _inventory_panel==null or not _inventory_panel.visible) and (
        _map_overlay==null or not _map_overlay.visible)
    _supply_locker_button.visible=show
    _supply_locker_button.disabled=not show
    _supply_locker_caption.visible=show
    if show:
        _supply_locker_caption.text=caption


## No synthetic percentage: caller passes progress from the actual
## uninterrupted on-foot search timer in the physics loop.
func set_supply_search_progress(progress: float,active: bool) -> void:
    if _supply_locker_progress==null:
        return
    _supply_locker_progress.visible=active
    _supply_locker_progress.value=clampf(progress,0.0,1.0)*100.0
    if active:
        _supply_locker_button.show()
        _supply_locker_button.disabled=true
        _supply_locker_button.text="ABRIENDO..."
        _supply_locker_caption.show()
        _supply_locker_caption.text="SAQUEO EN CURSO"
    else:
        _supply_locker_button.text="ABRIR DEPÓSITO"
        _supply_locker_button.hide()
        _supply_locker_caption.hide()


## Three bounded, direct equipment shortcuts. These are a projection of
## owned weapon IDs, never another inventory or an ammunition authority.
func _build_quick_weapons(root: Control) -> void:
    _quick_weapons=HBoxContainer.new()
    _quick_weapons.name="QuickWeaponStrip"
    _quick_weapons.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _quick_weapons.add_theme_constant_override("separation",4)
    root.add_child(_quick_weapons)
    for i in range(3):
        var button:=Button.new()
        button.name="QuickWeapon%d"%i
        button.custom_minimum_size=Vector2(88,42)
        button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        button.focus_mode=Control.FOCUS_NONE
        button.add_theme_font_size_override("font_size",11)
        button.add_theme_constant_override("icon_max_width",32)
        button.add_theme_constant_override("h_separation",3)
        button.pressed.connect(_equip_quick_weapon.bind(button))
        button.visible=false
        _quick_weapons.add_child(button)
        _quick_weapon_buttons.append(button)

func _equip_quick_weapon(button: Button) -> void:
    if _hud_editing or air_stage!="ground" or _driving_vehicle or not _grenade_controls_enabled:
        return
    if (_map_overlay!=null and _map_overlay.visible) or (_inventory_panel!=null and _inventory_panel.visible):
        return
    var slot: int=int(button.get_meta("weapon_slot",-1))
    if slot>=0 and _quick_weapon_items.has(slot) and slot!=_quick_weapon_active:
        inventory_equip_requested.emit(slot)

func _update_quick_weapons(items: Dictionary) -> void:
    _quick_weapon_items.clear()
    for slot in [0,1]:
        var prefix: String="ar" if slot==0 else "awm"
        if bool(items.get(prefix+"_owned",false)):
            _quick_weapon_items[slot]={"loaded":int(items.get(prefix+"_loaded",0)),"reserve":int(items.get(prefix+"_reserve",0))}
    var additions: Dictionary=items.get("additions",{})
    for slot in additions:
        var id: int=int(slot)
        if id>=2 and id<EXPANSION_WEAPONS.ENTRIES.size():
            _quick_weapon_items[id]=additions[slot]
    _quick_weapon_active=int(items.get("active_weapon",-1))
    _refresh_quick_weapons()

func _refresh_quick_weapons() -> void:
    if not is_instance_valid(_quick_weapons):
        return
    var owned: Array=_quick_weapon_items.keys()
    owned.sort()
    var shown: Array=owned.slice(0,3)
    if _quick_weapon_items.has(_quick_weapon_active) and not shown.has(_quick_weapon_active):
        if shown.size()>=3:
            shown[2]=_quick_weapon_active
        else:
            shown.append(_quick_weapon_active)
    var live: bool=air_stage=="ground" and not _driving_vehicle and _grenade_controls_enabled
    _quick_weapons.visible=(live and not shown.is_empty()) or _hud_editing
    for i in range(_quick_weapon_buttons.size()):
        var button: Button=_quick_weapon_buttons[i]
        var real: bool=i<shown.size()
        button.visible=real or _hud_editing
        var slot: int=int(shown[i]) if real else -1
        button.set_meta("weapon_slot",slot)
        button.disabled=not real or not live or _hud_editing or slot==_quick_weapon_active
        if not real:
            button.text="—"
            button.icon=null
            continue
        var counts: Dictionary=_quick_weapon_items[slot]
        var name: String=str(EXPANSION_WEAPONS.ENTRIES[slot]["short"])
        if slot==EXPANSION_WEAPONS.KRISS:
            name="VECTOR"
        button.text="%s\n%d/%d"%[name,int(counts.get("loaded",0)),int(counts.get("reserve",0))]
        if slot==EXPANSION_WEAPONS.KNIFE:
            button.text=name+"\n—"
        var key: String="rifle"
        if slot==EXPANSION_WEAPONS.KNIFE:
            key="knife"
        elif slot==EXPANSION_WEAPONS.MAGNUM:
            key="pistol"
        elif slot in [EXPANSION_WEAPONS.AWM,EXPANSION_WEAPONS.SNIPER]:
            key="sniper"
        button.icon=HUD_ICON.texture_for(key)
        # Only state changes allocate a new skin, not every ammo update.
        var active: bool=slot==_quick_weapon_active
        if not button.has_meta("quick_active_style") or bool(button.get_meta("quick_active_style"))!=active:
            button.set_meta("quick_active_style",active)
            var skin:=StyleBoxFlat.new()
            skin.bg_color=Color(.10,.25,.32,.88) if active else Color(.025,.045,.065,.63)
            skin.border_color=Color(.42,.93,1.0,.96) if active else Color(.73,.83,.88,.55)
            skin.set_border_width_all(2 if active else 1)
            skin.set_corner_radius_all(5)
            for state in ["normal","hover","pressed","disabled","focus"]:
                button.add_theme_stylebox_override(state,skin)
            button.add_theme_color_override("font_disabled_color",Color(.95,.98,1.0))

func set_inventory_snapshot(items: Dictionary) -> void:
    _update_quick_weapons(items)
    if _inventory_label==null:
        return
    for key in _inventory_tiles:
        (_inventory_tiles[key] as Label).text=inventory_tile_text(str(key),items)
    if _inventory_metrics!=null:
        _inventory_metrics.text=(
            "BOTÍN %d · DAÑO %d · PRECISIÓN %d%% · CABEZA %d"%[
                int(items.get("loot_collected",0)),int(items.get("damage_dealt",0)),
                int(items.get("accuracy",0)),int(items.get("headshots",0))])
    if _inventory_ar:
        _inventory_ar.disabled=not bool(items.get("ar_owned",false)) or (
            int(items.get("active_weapon",-1))==0)
        _inventory_ar.text="AR-7 / EN MANOS" if int(
            items.get("active_weapon",-1))==0 else "EQUIPAR AR-7"
    if _inventory_awm:
        _inventory_awm.disabled=not bool(items.get("awm_owned",false)) or (
            int(items.get("active_weapon",-1))==1)
        _inventory_awm.text="AWM / EN MANOS" if int(
            items.get("active_weapon",-1))==1 else "EQUIPAR AWM"
    var additions: Dictionary=items.get("additions",{})
    for slot: int in _inventory_expansion_buttons:
        var equip_button: Button=_inventory_expansion_buttons[slot]
        equip_button.visible=additions.has(slot)
        if equip_button.visible:
            var counts: Dictionary=additions[slot]
            if bool(EXPANSION_WEAPONS.ENTRIES[slot].get("melee",false)):
                equip_button.text="CUCHILLO / MELEE"
            else:
                equip_button.text="%s %d/%d"%[EXPANSION_WEAPONS.ENTRIES[slot]["short"],
                    counts["loaded"],counts["reserve"]]
            equip_button.disabled=int(items.get("active_weapon",0))==slot
    _inventory_expansion_row.visible=not additions.is_empty()
    var medkits: int=maxi(0,int(items.get("medkits",0)))
    _inventory_medkit.visible=medkits>0
    _inventory_medkit.text="USAR BOTIQUÍN ×%d"%medkits
    var syringes: int=int(items.get("syringes",0))
    _inventory_syringe.visible=syringes>0
    _inventory_syringe.text="USAR JERINGA ×%d"%syringes
    var grenades: int=maxi(0,int(items.get("grenades",0)))
    _grenade_count=grenades
    _refresh_grenade_button()
    _inventory_grenade.visible=grenades>0
    _inventory_grenade.text="LANZAR GRANADA ×%d"%grenades
    var backpack: int=clampi(int(items.get("backpack",0)),0,3)
    _inventory_label.text="EQUIPO AURORA / "+(
        "MOCHILA NIVEL %d"%backpack if backpack>0 else "SIN MOCHILA")
    if _inventory_button!=null:
        _inventory_button.text="MOCHILA N%d"%backpack if backpack>0 else "EQUIPO"


func set_medkit_count(count: int) -> void:
    if _medkit_button and not _heal_channel_active:
        _medkit_button.text="CURAR "+str(count)


## Render a real interrupted or completed medkit channel. This control
## remains attached to the user's persisted HUD medkit position.
func set_heal_channel(active: bool,seconds_left: float,total_seconds: float,
        medkits: int) -> void:
    _heal_channel_active=active
    if _medkit_button:
        _medkit_button.text="CANCELAR" if active else "CURAR "+str(medkits)
    if _heal_progress_bar:
        _heal_progress_bar.visible=active
        _heal_progress_bar.value=100.0*(1.0-clampf(
            seconds_left/maxf(.001,total_seconds),0.0,1.0))


func set_training_radar_sources(character: CharacterBody3D, enemies: Array[CharacterBody3D]) -> void:
    if _training_radar:
        _training_radar.call("set_sources",character,enemies)


func _crouch_down() -> void:
    # Actual CharacterBody clearance decides whether standing is allowed.
    crouch_pressed.emit()


func set_crouch_state(active: bool) -> void:
    _crouching=active
    if _crouch_button:
        _crouch_button.text="LEVANTAR" if active else "AGACHAR"


func _make_vitals_meter(root: Control,id: String,capacity: float,tint: Color) -> ProgressBar:
    var meter:=ProgressBar.new()
    meter.name=id
    meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
    meter.show_percentage=false
    meter.max_value=capacity
    meter.value=0.0
    var track:=StyleBoxFlat.new()
    track.bg_color=Color(.12,.18,.24,.92)
    track.set_corner_radius_all(3)
    var fill:=StyleBoxFlat.new()
    fill.bg_color=tint
    fill.set_corner_radius_all(3)
    meter.add_theme_stylebox_override("background",track)
    meter.add_theme_stylebox_override("fill",fill)
    root.add_child(meter)
    return meter


func set_health(value: float) -> void:
    var hp: float=clampf(value,0.0,PLAYER_HEALTH.MAX_HEALTH)
    var critical: bool=hp<PLAYER_HEALTH.MAX_HEALTH*.30
    var wounded: bool=hp<PLAYER_HEALTH.MAX_HEALTH*.60
    if _health_meter:
        _health_meter.value=hp
        var fill: StyleBoxFlat=_health_meter.get_theme_stylebox("fill") as StyleBoxFlat
        if fill!=null:
            var tint: Color=Color(.98,.27,.27) if critical else Color(1.0,.72,.26) if wounded else Color(.32,.88,.64)
            if fill.bg_color!=tint:
                fill.bg_color=tint
    if _health_label:
        _health_label.text="SALUD "+str(roundi(hp))+" / "+str(roundi(PLAYER_HEALTH.MAX_HEALTH))
        _health_label.add_theme_color_override("font_color",Color(.98,.45,.38) if critical else Color(1.0,.83,.46) if wounded else Color(.85,1.0,.92))


func set_weapon(name: String,loaded: int,reserve: int) -> void:
    if _weapon:
        _weapon.text=name
    if _ammo:
        _ammo.text=str(loaded)+" / "+str(reserve)

func set_melee_weapon(name: String) -> void:
    if _weapon:
        _weapon.text=name
    if _ammo:
        _ammo.text="CUERPO A CUERPO"
        _ammo.add_theme_color_override("font_color",Color(1,.81,.43))


func set_aim(active: bool,scope: String,zoom: float=1.0) -> void:
    _ads=active
    if _reticle:
        _reticle.set_zoom(zoom if active else 1.0)
    if _aim_button:
        _aim_button.text = ("8X" if zoom >= 6.0 else "4X" if zoom >= 3.8 else "2X") if active else "MIRA"
    if _hint:
        _hint.text=scope+"  ·  FUEGO Y ARRASTRA PARA PRECISION" if active else "CÁMARA LIBRE  ·  ARRASTRA FUEGO PARA APUNTAR"


## Uses the independently rotatable third-person camera to identify a real
## ballistic threat; it never invents an offscreen opponent or target lock.
func show_incoming_fire(at: Vector3,actor: CharacterBody3D) -> void:
    if _incoming_hint==null or not at.is_finite() or not is_instance_valid(actor):
        return
    var toward: Vector3=at-actor.global_position
    toward.y=0.0
    if toward.length_squared()<.01:
        return
    var camera_yaw: float=float(actor.get("_yaw"))
    var facing: Vector3=-Basis(Vector3.UP,camera_yaw).z
    var right: Vector3=Basis(Vector3.UP,camera_yaw).x
    toward=toward.normalized()
    var side: float=right.dot(toward)
    var forward: float=facing.dot(toward)
    var sector: String="FRENTE" if forward>.55 else "DETRÁS" if forward<-.55 else "DERECHA" if side>0.0 else "IZQUIERDA"
    _incoming_hint.text="DAÑO DESDE "+sector
    if _damage_compass!=null:
        _damage_compass.call("register_real_hit",Vector2(side,-forward))
    _incoming_timer=.95


## Display only confirmed health loss from the real ballistic ray.
func show_confirmed_hit(damage: float,eliminated: bool,
        headshot: bool=false) -> void:
    if _hit_confirm_label==null or not is_finite(damage) or damage<=0.0:
        return
    if headshot:
        _hit_confirm_label.text="CABEZA / BAJA +%d"%roundi(damage) if eliminated else "CABEZA +%d"%roundi(damage)
    else:
        _hit_confirm_label.text="BAJA +%d"%roundi(damage) if eliminated else "+%d"%roundi(damage)
    _hit_confirm_label.add_theme_color_override("font_color",
        Color(1,.30,.29) if headshot else Color(1,.45,.31) if eliminated else Color(1,.91,.43))
    _hit_confirm_timer=.85 if headshot else .65


func set_reload_state(active: bool,remaining: float,total: float) -> void:
    if _reload_progress:
        _reload_progress.visible=active
        _reload_progress.value=100.0*(1.0-clampf(
            remaining/maxf(.001,total),0.0,1.0))
    if _reload_button:
        _reload_button.text=("CARGA %d"%maxi(1,ceili(remaining))) if active else "RECARGA"


func set_ammo_warning(loaded: int,reserve: int,capacity: int) -> void:
    if _ammo==null:
        return
    var depleted: bool=loaded<=0 and reserve<=0
    var low: bool=loaded<=maxi(1,int(ceil(float(capacity)*.20)))
    _ammo.add_theme_color_override("font_color",
        Color(1,.34,.29) if depleted else Color(1,.69,.30) if low else Color(1,.79,.49))
    _ammo.text=str(loaded)+" / "+str(reserve)+("  SIN BALAS" if depleted else "")


func set_armor_status(armor: float,vest: int=0,helmet: float=0.0,helmet_level: int=0) -> void:
    var limit: int=25*clampi(vest,1,3) if vest>0 else 75
    var helmet_limit: int=15*clampi(helmet_level,1,3)
    if _armor_label!=null:
        _armor_label.text="ESCUDO %d / %d"%[clampi(roundi(armor),0,limit),limit]
        if helmet_level>0:
            _armor_label.text+="  ·  CASCO N%d %d"%[helmet_level,clampi(roundi(helmet),0,helmet_limit)]
    if _armor_meter!=null:
        _armor_meter.max_value=limit
        _armor_meter.value=clampf(armor,0.0,limit)
    if _helmet_meter!=null:
        _helmet_meter.max_value=helmet_limit
        _helmet_meter.value=clampf(helmet,0.0,helmet_limit) if helmet_level>0 else 0.0
        _helmet_meter.visible=air_stage=="ground" and helmet_level>0
    var changed: bool=_helmet_level_live!=helmet_level
    _helmet_level_live=helmet_level
    if changed and is_node_ready():
        _layout_vitals(SAFE_SCREEN.rect(get_viewport()))


## This display follows a real kill-confirmed gameplay status; it creates
## no reward, fake velocity or extra touch target of its own.
func start_tactical_acceleration(seconds: float) -> void:
    if not is_finite(seconds) or seconds<=0.0:
        return
    _lila_ability_seconds=seconds
    _lila_ability_displayed=-1
    _refresh_lila_ability()


func _refresh_lila_ability() -> void:
    if _lila_ability_label==null:
        return
    var second: int=ceili(_lila_ability_seconds)
    if second==_lila_ability_displayed:
        return
    _lila_ability_displayed=second
    _lila_ability_label.text=(
        "LILA / ACELERACIÓN TÁCTICA %ds"%second
        if second>0 else "")


func set_zone_threat(outside: bool,distance_meters: float) -> void:
    if _zone_warning_label!=null:
        _zone_warning_label.text="FUERA DE ZONA / %dm AL CÍRCULO"%ceili(
            maxf(0.0,distance_meters)) if outside else ""


## At most four event lines and only genuine CharacterBody3D eliminations.
func push_combat_event(message: String) -> void:
    if message.is_empty():
        return
    _combat_events.append({"line":message.left(65),"remaining":COMBAT_EVENT_DURATION})
    if _combat_events.size()>MAX_VISIBLE_COMBAT_EVENTS:
        _combat_events.pop_front()
    _refresh_combat_feed()


func clear_combat_events() -> void:
    _combat_events.clear()
    _hit_confirm_timer=0.0
    if _hit_confirm_label:
        _hit_confirm_label.text=""
    _refresh_combat_feed()


func _refresh_combat_feed() -> void:
    if _combat_feed_label==null:
        return
    var messages: PackedStringArray=PackedStringArray()
    for event in _combat_events:
        messages.append(str(event["line"]))
    _combat_feed_label.text="\n".join(messages)


func impact(message: String) -> void:
    if _hit:
        _hit.text=message
        _hit_timer=.9


func _process(delta: float) -> void:
    if _real_grenade_warning_left>0.0:
        _real_grenade_warning_left=maxf(0.0,
            _real_grenade_warning_left-maxf(0.0,delta))
        if (_real_grenade_warning_left<=0.0 and
                _real_grenade_warning_label!=null):
            _real_grenade_warning_label.visible=false
    if _lila_ability_seconds>0.0:
        _lila_ability_seconds=maxf(0.0,_lila_ability_seconds-delta)
        _refresh_lila_ability()
    if _hit_confirm_timer>0.0:
        _hit_confirm_timer=maxf(0.0,_hit_confirm_timer-delta)
        if _hit_confirm_timer==0.0 and _hit_confirm_label:
            _hit_confirm_label.text=""
    var changed_feed: bool=false
    for i in range(_combat_events.size()-1,-1,-1):
        _combat_events[i]["remaining"]=float(_combat_events[i]["remaining"])-delta
        if float(_combat_events[i]["remaining"])<=0.0:
            _combat_events.remove_at(i)
            changed_feed=true
    if changed_feed:
        _refresh_combat_feed()
    if _incoming_timer>0.0:
        _incoming_timer=maxf(0.0,_incoming_timer-delta)
        if _incoming_timer==0.0 and _incoming_hint:
            _incoming_hint.text=""
    if _damage_flash and _damage_flash.color.a>0:
        _damage_flash.color.a=maxf(0.0,_damage_flash.color.a-delta*.38)
    if air_stage=="ground":
        _ground_intel_clock-=delta
        if _ground_intel_clock<=0.0:
            _ground_intel_clock=.25
            _refresh_ground_battle_intel()
    else:
        _ground_intel_clock=0.0
    if air_stage!="ground":
        _airdrop_guidance_clock-=delta
        if _airdrop_guidance_clock<=0.0:
            _airdrop_guidance_clock=.25
            _refresh_airdrop_waypoint_guidance()
    _heading_clock-=delta
    if _heading_clock<=0.0:
        _heading_clock=.08
        _refresh_heading()
    _fps_clock-=delta
    if _fps_clock<=0:
        _fps_clock=.6
        if _fps:
            _fps.text=str(Engine.get_frames_per_second())+" FPS"
    if _hit_timer>0:
        _hit_timer=maxf(0,_hit_timer-delta)
        if _hit_timer==0 and _hit:
            _hit.text=""

## Short-lived warning only if an actual, physically moving grenade is
## near the player's CharacterBody3D. It does not reveal enemy locations.
func show_real_grenade_warning(seconds_left: float,
        at: Vector3=Vector3(INF,INF,INF)) -> void:
    if _real_grenade_warning_label==null or air_stage!="ground":
        return
    # Use the exact physical fuse position and the actual player's camera.
    # A zero-argument HUD-only call remains possible for older UI tests.
    var location: String=""
    var actor: CharacterBody3D=(
        _training_radar.get("player") as CharacterBody3D
        if _training_radar!=null else null)
    if at.is_finite() and is_instance_valid(actor):
        var delta:=Vector2(at.x-actor.global_position.x,
            at.z-actor.global_position.z)
        var angle: float=rad_to_deg(atan2(delta.x,-delta.y))
        # Godot +yaw points WEST in world-space; actual compass-right
        # relative bearing adds camera yaw instead of subtracting it.
        var relative: float=wrapf(
            angle+rad_to_deg(float(actor.get("_yaw"))),-180.0,180.0)
        var bearing: String="FRENTE"
        if absf(relative)>=155.0:
            bearing="DETRAS"
        elif relative>=25.0:
            bearing="DER"
        elif relative<=-25.0:
            bearing="IZQ"
        location=" / %dm %s"%[roundi(delta.length()),bearing]
    _real_grenade_warning_left=.42
    _real_grenade_warning_label.text="GRANADA CERCANA%s / %.1fs"%[
        location,maxf(0.0,seconds_left)]
    _real_grenade_warning_label.visible=true


func clear_real_grenade_warning() -> void:
    _real_grenade_warning_left=0.0
    if _real_grenade_warning_label!=null:
        _real_grenade_warning_label.visible=false
        _real_grenade_warning_label.text=""


func _refresh_heading() -> void:
    if _compass==null or _training_radar==null:
        return
    var actor: CharacterBody3D=_training_radar.get("player") as CharacterBody3D
    if actor==null or not is_instance_valid(actor):
        _compass.text="AURORA  •  N"
        return
    # Positive Godot Y yaw turns a -Z-facing camera toward WEST.
    # Compass headings increase clockwise N->E, hence invert yaw.
    var degrees: int=posmod(int(round(-rad_to_deg(float(actor.get("_yaw"))))),360)
    var names: Array[String]=["N","NE","E","SE","S","SO","O","NO"]
    var quadrant: int=int(round(float(degrees)/45.0))%8
    var title: String=names[quadrant]+"  %03d°"%degrees
    if _compass.text!=title:
        _compass.text=title


func _place(control: Control, rect: Rect2) -> void:
    control.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
    control.position=rect.position
    control.size=rect.size


## Read-only status cluster: never consumes combat touch or replaces HP.
func _layout_vitals(safe: Rect2) -> void:
    var w: float=safe.size.x
    var h: float=safe.size.y
    var at: Vector2=safe.position+Vector2(w*.5-124,h-123)
    _place(_vitals_backdrop,Rect2(at,Vector2(248,81)))
    _place(_armor_label,Rect2(at+Vector2(8,2),Vector2(232,20)))
    var vest_width: float=114.0 if _helmet_level_live>0 else 232.0
    _place(_armor_meter,Rect2(at+Vector2(8,24),Vector2(vest_width,7)))
    _place(_helmet_meter,Rect2(at+Vector2(126,24),Vector2(114,7)))
    _health_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    _place(_health_label,Rect2(at+Vector2(8,34),Vector2(232,22)))
    _place(_health_meter,Rect2(at+Vector2(8,60),Vector2(232,12)))


func _layout() -> void:
    var root: Control=get_node("AuroraTacticalOverlay")
    var safe: Rect2=SAFE_SCREEN.rect(get_viewport())
    var origin: Vector2=safe.position
    var w: float=safe.size.x
    var h: float=safe.size.y
    root.get_node("AuroraHeader").visible=false
    _place(_training_radar,Rect2(origin+Vector2(24,62),Vector2(156,142)))
    _layout_vitals(safe)
    _place(_lila_ability_label,Rect2(origin+Vector2(w*.5-165,h-151),
        Vector2(330,27)))
    _place(_weapon,Rect2(origin+Vector2(w-260,16),Vector2(230,30)))
    _place(_ammo,Rect2(origin+Vector2(w-210,48),Vector2(180,32)))
    _place(_fps,Rect2(origin+Vector2(24,211),Vector2(96,24)))
    _eliminations_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    _place(_eliminations_label,Rect2(origin+Vector2(w-358,12),Vector2(84,25)))
    _place(_compass,Rect2(origin+Vector2(w*.5-75,6),Vector2(150,28)))
    _place(_battle_status,Rect2(origin+Vector2(w*.5-210,37),Vector2(420,28)))
    _place(_ground_intel,Rect2(origin+Vector2(w*.5-165,83),Vector2(330,23)))
    _place(_battle_button,Rect2(origin+Vector2(w*.5-90,64),Vector2(180,46)))
    _place(_exit_button,Rect2(origin+Vector2(184,12),Vector2(54,54)))
    _place(_settings_button,Rect2(origin+Vector2(244,12),Vector2(54,54)))
    _place(_quick_weapons,Rect2(origin+Vector2(w-302,80),Vector2(280,44)))
    _place(_inventory_button,Rect2(origin+Vector2(280,h-275),Vector2(70,70)))
    _place(_supply_locker_button,Rect2(
        origin+Vector2(w*.5-80,h-158),Vector2(135,67)))
    _place(_supply_locker_caption,Rect2(
        origin+Vector2(w*.5-105,h-187),Vector2(185,25)))
    # A usable equipment panel with scrollable weapon choices; reserve
    # >40px from bottom on narrow phones and never clip the close control.
    var bag_w: float=minf(408.0,maxf(300.0,w*.435))
    var bag_h: float=minf(300.0,maxf(180.0,h*.66))
    var bag_x: float=maxf(4.0,w-bag_w-18.0)
    var bag_y: float=maxf(4.0,minf(h-bag_h-10.0,147.0))
    _place(_inventory_panel,Rect2(
        origin+Vector2(bag_x,bag_y),Vector2(bag_w,bag_h)))
    _place(_incoming_hint,Rect2(origin+Vector2(w*.5-144,109),Vector2(288,28)))
    _place(_hit_confirm_label,Rect2(origin+Vector2(w*.5+65,h*.35),Vector2(132,28)))
    _place(_zone_warning_label,Rect2(origin+Vector2(w*.5-160,139),Vector2(320,28)))
    _place(_real_grenade_warning_label,
        Rect2(origin+Vector2(w*.5-145,111),Vector2(290,25)))
    _place(_combat_feed_label,Rect2(origin+Vector2(w*.5-160,168),Vector2(320,74)))
    _place(_hint,Rect2(origin+Vector2(w*.5-210,h-32),Vector2(420,24)))
    _hint.add_theme_font_size_override("font_size",11)
    _place(_hit,Rect2(origin+Vector2(w*.5-300,128),Vector2(600,50)))
    _hit.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    _place(root.get_node("MovePad"),Rect2(origin+Vector2(40,h-235),Vector2(210,210)))
    _place(_run_button,Rect2(origin+Vector2(190,h-321),Vector2(78,78)))
    _place(_vehicle_action_button,Rect2(
        origin+Vector2(w*.5-40,h-159),Vector2(88,80)))
    _place(_vehicle_speed_label,Rect2(
        origin+Vector2(w*.5-67,h-195),Vector2(135,29)))
    _place(root.get_node("DirectionalFirePad"),Rect2(origin+Vector2(w-172,h-257),Vector2(144,144)))
    _place(_aim_button,Rect2(origin+Vector2(w-310,h-285),Vector2(86,86)))
    _place(root.get_node("RECARGA"),Rect2(origin+Vector2(w-314,h-186),Vector2(76,76)))
    _place(root.get_node("ARMA"),Rect2(origin+Vector2(w-230,h-106),Vector2(76,76)))
    _place(_crouch_button,Rect2(origin+Vector2(w-421,h-190),Vector2(78,78)))
    _place(_medkit_button,Rect2(origin+Vector2(280,h-105),Vector2(74,74)))
    _place(_cover_button,Rect2(origin+Vector2(w-421,h-284),Vector2(78,78)))
    _place(_grenade_button,Rect2(origin+Vector2(280,h-190),Vector2(74,74)))
    _jump_button.custom_minimum_size=Vector2.ZERO
    var jump_rect:=Rect2(origin+Vector2(w-121,h-112),Vector2(92,92))
    if air_stage!="ground":
        jump_rect=Rect2(origin+Vector2(w-220,h-118),Vector2(190,64))
    _place(_jump_button,jump_rect)
    # Always reset to the factory coordinates before applying persisted
    # normalized overrides, including on every display/orientation resize.
    for id in HUD_LAYOUT.IDS:
        var control: Control=(_training_radar if id=="MAPA" else
            root.get_node_or_null(id)) as Control
        if control==null:
            continue
        control.scale=Vector2.ONE
        control.modulate.a=1.0
    if air_stage=="ground":
        for id in HUD_LAYOUT.IDS:
            var target: Control=(_training_radar if id=="MAPA" else
                root.get_node_or_null(id)) as Control
            var item: Dictionary=_hud_layout.get_item(id)
            if target==null or item.is_empty():
                continue
            var factor: float=float(item["scale"])
            var new_size: Vector2=target.size*factor
            var norm: Vector2=item["center"]
            var target_center: Vector2=origin+norm*safe.size
            target_center=target_center.clamp(origin+new_size*.5,
                safe.end-new_size*.5)
            target.position=target_center-new_size*.5
            target.scale=Vector2.ONE*factor
            target.modulate.a=float(item["alpha"])
    # Match the minimap hitbox AFTER applying any saved minimap size/position.
    # The hitbox never creates a second control beside the radar.
    var radar_bounds: Rect2=_training_radar.get_global_rect()
    _place(_map_button,Rect2(
        radar_bounds.position-root.global_position,radar_bounds.size))
    if _hud_editing and _hud_editor:
        _hud_editor.queue_redraw()



## Touch HUD personalization is a real paused 3D training session, not a
## fake settings preview. Weapon, movement, camera and audio are not replaced.
func _build_hud_editor(root: Control) -> void:
    _hud_editor=HUD_EDITOR.new()
    _hud_editor.set("hud",self)
    _hud_editor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _hud_editor.visible=false
    root.add_child(_hud_editor)
    var toolbar:=PanelContainer.new()
    toolbar.name="HudEditorToolbar"
    toolbar.anchor_left=.16
    toolbar.anchor_right=.84
    toolbar.anchor_top=.025
    toolbar.anchor_bottom=.025
    toolbar.offset_bottom=130
    var style:=StyleBoxFlat.new()
    style.bg_color=Color(.015,.07,.12,.98)
    style.border_color=Color(.25,.77,.93)
    style.set_border_width_all(2)
    style.set_corner_radius_all(10)
    toolbar.add_theme_stylebox_override("panel",style)
    _hud_editor.add_child(toolbar)
    var vbox:=VBoxContainer.new()
    vbox.add_theme_constant_override("separation",4)
    toolbar.add_child(vbox)
    _hud_editor_label=Label.new()
    _hud_editor_label.name="SelectedHudControl"
    _hud_editor_label.text="EDITAR HUD  •  Toca y arrastra un control"
    _hud_editor_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    _hud_editor_label.add_theme_font_size_override("font_size",15)
    vbox.add_child(_hud_editor_label)
    var row:=GridContainer.new()
    row.columns=4
    row.add_theme_constant_override("h_separation",5)
    row.add_theme_constant_override("v_separation",3)
    vbox.add_child(row)
    _hud_editor_button(row,"TAMAÑO -",_hud_edit_adjust.bind(-.08,0.0))
    _hud_editor_button(row,"TAMAÑO +",_hud_edit_adjust.bind(.08,0.0))
    _hud_editor_button(row,"OPACIDAD -",_hud_edit_adjust.bind(0.0,-.10))
    _hud_editor_button(row,"OPACIDAD +",_hud_edit_adjust.bind(0.0,.10))
    _hud_editor_button(row,"GUARDAR",_hud_edit_save)
    _hud_editor_button(row,"RESTAURAR",_hud_edit_restore)
    _hud_editor_button(row,"CERRAR",_hud_edit_close)
    _hud_editor_button(row,"AYUDA",_hud_edit_help)


func _hud_editor_button(parent: Control,title: String,handler: Callable) -> void:
    var button:=Button.new()
    button.name="Editor"+title
    button.text=title
    button.focus_mode=Control.FOCUS_NONE
    button.custom_minimum_size=Vector2(111,35)
    button.add_theme_font_size_override("font_size",12)
    parent.add_child(button)
    button.pressed.connect(handler)


func open_hud_editor() -> void:
    if air_stage!="ground" or _hud_editing:
        return
    reset_controls()
    if _map_overlay:
        _map_overlay.visible=false
    _hud_editing=true
    _refresh_grenade_button()
    _refresh_quick_weapons()
    _hud_selected=""
    _hud_editor.visible=true
    _hud_editor.call("reset_pointer")
    _hud_editor_label.text="EDITAR HUD  •  Toca y arrastra un control"
    process_mode=Node.PROCESS_MODE_ALWAYS
    get_tree().paused=true
    _hud_editor.queue_redraw()


func hud_editor_target(id: String) -> Control:
    if not HUD_LAYOUT.IDS.has(id):
        return null
    if id=="MAPA":
        return _training_radar
    return get_node_or_null("AuroraTacticalOverlay/"+id) as Control


func hud_editor_selected(id: String) -> void:
    _hud_selected=id
    if _hud_editor_label:
        _hud_editor_label.text=("CONTROL: "+id+"  •  Arrastra / ajusta" if id!="" else
            "EDITAR HUD  •  Toca un control para seleccionarlo")


func _hud_edit_value(id: String) -> Dictionary:
    var current: Dictionary=_hud_layout.get_item(id)
    if not current.is_empty():
        return current
    var target: Control=hud_editor_target(id)
    var safe: Rect2=SAFE_SCREEN.rect(get_viewport())
    return {
        "center":(target.get_global_rect().get_center()-safe.position)/safe.size,
        "scale":target.scale.x,
        "alpha":target.modulate.a
    }


func hud_editor_move(id: String,canvas_center: Vector2) -> void:
    if not _hud_editing:
        return
    var item: Dictionary=_hud_edit_value(id)
    var safe: Rect2=SAFE_SCREEN.rect(get_viewport())
    var control: Control=hud_editor_target(id)
    if control==null:
        return
    var scaled: Vector2=control.size*float(item["scale"])
    var center: Vector2=canvas_center.clamp(safe.position+scaled*.5,
        safe.end-scaled*.5)
    var norm: Vector2=(center-safe.position)/safe.size
    if _hud_layout.set_item(id,norm,float(item["scale"]),
            float(item["alpha"]))==OK:
        _layout()


func _hud_edit_adjust(scale_step: float,alpha_step: float) -> void:
    if _hud_selected=="":
        return
    var item: Dictionary=_hud_edit_value(_hud_selected)
    var factor: float=clampf(float(item["scale"])+scale_step,
        HUD_LAYOUT.MIN_SCALE,HUD_LAYOUT.MAX_SCALE)
    var alpha: float=clampf(float(item["alpha"])+alpha_step,
        HUD_LAYOUT.MIN_ALPHA,1.0)
    if _hud_layout.set_item(_hud_selected,item["center"],factor,alpha)==OK:
        _layout()


func _hud_edit_help() -> void:
    _hud_editor_label.text="Arrastra, ajusta, GUARDA y luego CIERRA"


func _hud_edit_save() -> void:
    var result: Error=_hud_layout.save()
    if result!=OK:
        _hud_editor_label.text="ERROR AL GUARDAR HUD: "+str(result)
        return
    if return_to_lobby_on_save:
        # Closing emits hud_editor_closed; AuroraFrontend performs the safe,
        # deferred return after the paused editor releases all touch input.
        _hud_edit_close()
        return
    _hud_editor_label.text="HUD GUARDADO  •  Cerrar para volver"


func _hud_edit_restore() -> void:
    var result: Error=_hud_layout.restore_defaults()
    if result!=OK:
        _hud_editor_label.text="ERROR AL RESTAURAR: "+str(result)
        return
    _hud_selected=""
    _hud_editor.call("reset_pointer")
    _hud_editor_label.text="HUD ORIGINAL RESTAURADO"
    _layout()


func _hud_edit_close() -> void:
    if not _hud_editing:
        return
    _hud_editing=false
    _refresh_grenade_button()
    _refresh_quick_weapons()
    _hud_selected=""
    _hud_editor.visible=false
    _hud_editor.call("reset_pointer")
    # Discard only unsaved edits, preserve the last validated disk layout.
    _hud_layout=HUD_LAYOUT.new()
    _layout()
    get_tree().paused=false
    process_mode=Node.PROCESS_MODE_INHERIT
    hud_editor_closed.emit()


func _exit_tree() -> void:
    if _hud_editing:
        get_tree().paused=false
        _hud_editing=false


func is_action_at(point: Vector2) -> bool:
    var root: Control=get_node("AuroraTacticalOverlay")
    for control in root.get_children():
        if control is Control and control.is_visible_in_tree() and control.mouse_filter!=Control.MOUSE_FILTER_IGNORE and control.get_global_rect().has_point(point):
            return true
    return false


func reset_controls() -> void:
    set_vehicle_context(false,false,0.0)
    var root: Control=get_node("AuroraTacticalOverlay")
    set_reload_state(false,0.0,0.0)
    set_zone_threat(false,0.0)
    _lila_ability_seconds=0.0
    _lila_ability_displayed=-1
    _refresh_lila_ability()
    root.get_node("MovePad").reset()
    root.get_node("DirectionalFirePad").reset()
    if _inventory_panel:
        _inventory_panel.visible=false
    cancel_sprint()
    if _run_button:
        _run_button.text="CORRER"


func set_match_controls(enabled: bool) -> void:
    _grenade_controls_enabled=enabled
    if not enabled:
        set_vehicle_context(false,false,0.0)
    var root: Control=get_node("AuroraTacticalOverlay")
    for control in root.get_children():
        if control is Button and control!=_battle_button and control!=_exit_button and control!=_settings_button and control!=_map_button:
            control.disabled=not enabled
    # Map access must remain available during aircraft, jump, and canopy.
    _map_button.disabled=false
    root.get_node("MovePad").visible=enabled
    root.get_node("DirectionalFirePad").visible=enabled
    _cover_button.visible=enabled and air_stage=="ground"
    _cover_button.disabled=not enabled or _cover_charges<=0 or _cover_cooldown>0.0
    if _inventory_button:
        _inventory_button.disabled=not enabled or air_stage!="ground"
    _refresh_grenade_button()
    _refresh_quick_weapons()
    if not enabled and _inventory_panel:
        _inventory_panel.visible=false
    if not enabled:
        set_supply_interaction("",false)


func _notification(what: int) -> void:
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
        reset_controls()
