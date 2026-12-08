extends CanvasLayer
## Phase sequence panel. Layout is scenes/ui/phase_hud.tscn (drag nodes there, not in this script).
## %Name nodes are unique names in that scene. MenuFrame still lets you drag and scale in play.

const _DESERT_TILE := preload("res://Resources/Tiles/Desert.tres")
const _WATER_MATERIAL := preload("res://assets/Materials/Shaders/water_shader.tres")
const _MenuFrame := preload("res://scripts/turn/menu_frame.gd")
const _TurnPathPreview := preload("res://scripts/turn/turn_path_preview.gd")

@onready var _host: Control = %Host
@onready var _panel: PanelContainer = %Panel
@onready var _status: Label = %Status
@onready var _hint: Label = %Hint
@onready var _advance: Button = %Advance
@onready var _turn_label: Label = %TurnLabel
@onready var _end_match: Button = %EndMatch
@onready var _legacy: CheckButton = %Legacy
@onready var _legacy_row: HBoxContainer = %LegacyRow
@onready var _mode: Label = %Mode
@onready var _water: CheckButton = %WaterToggle
var _flat_tiles: StandardMaterial3D


func _ready() -> void:
	_flat_tiles = StandardMaterial3D.new()
	_flat_tiles.albedo_color = _DESERT_TILE.color
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_to_group("screen_menu")
	_advance.pressed.connect(TurnController.advance)
	_end_match.pressed.connect(TurnController.end_match)
	_legacy.button_pressed = not TurnController.use_phase_movement
	_legacy.toggled.connect(_on_legacy_toggled)
	_water.toggled.connect(_on_water_toggled)
	## Bottom-left start corner, 16px from the screen edge. Same helper as the ship card.
	_MenuFrame.new().setup(_host, _panel, Vector2.ZERO, 16.0, null, true)
	get_tree().root.add_child.call_deferred(_TurnPathPreview.new())
	TurnController.phase_changed.connect(_refresh)
	TurnController.mode_changed.connect(_on_mode_changed)
	_refresh(TurnController.phase, TurnController.execution_step, TurnController.turn_number)
	_lock_layout.call_deferred()


func _lock_layout() -> void:
	## The paper art is 468x301. Wide enough for the longest button text plus the paper's side margins, at that shape.
	var width := maxf(300.0, _widest_button() + 140.0)
	_panel.custom_minimum_size = Vector2(width, width * 301.0 / 468.0)
	var inner := width - 28.0
	_status.custom_minimum_size = Vector2(inner, _wrapped_height(_status, "Execution 6 of 6 - Long Range Fire - turn 999", inner))
	var mode_height := maxf(_wrapped_height(_mode, _mode_text(false), inner), _wrapped_height(_mode, _mode_text(true), inner))
	_mode.custom_minimum_size = Vector2(inner, mode_height)
	_mode.text = _mode_text(TurnController.test_mode)
	var hint_height := 0.0
	for text in _every_hint():
		hint_height = maxf(hint_height, _wrapped_height(_hint, text, inner))
	_hint.custom_minimum_size = Vector2(inner, hint_height)


func _widest_button() -> float:
	var font := _advance.get_theme_font("font")
	var font_size := _advance.get_theme_font_size("font_size")
	var widest := 0.0
	for label in ["Begin Match", "Lock Command", "Ready", "Finish Move", "Finish Long Range Fire", "Finish Boarding", "End Match"]:
		widest = maxf(widest, font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return widest


func _wrapped_height(label: Label, text: String, width: float) -> float:
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size).y


func _every_hint() -> Array[String]:
	return [
		"Test Movement: left click a ship, then right click any highlighted hex within 2 tiles.",
		"Begin Match opens Command. Set speed and facing on a ship before locking.",
		"Lock Command starts execution phase 1 at the Move step.",
		"Set each ship's crew, speed, mast, and facing. Ready locks your orders until next turn.",
		"Orders locked. Waiting for the other players.",
		"Begin Match starts a new match.",
		"Finish Move steps every ship the chart allows. Entering an occupied hex opens Boarding before Long Range Fire.",
		"Test Movement: left click a ship and right click a highlighted hex.",
		"Finish Long Range Fire resolves archery, then opens the next execution phase.",
		"Select a shooter and a target. Finish Long Range Fire resolves archery, then opens Boarding.",
		"Boarding already started for the ships that share a hex. Finish Boarding opens Long Range Fire.",
		"Finish Boarding resolves ships sharing a hex, then opens the next execution phase.",
	]


func _refresh(_phase: TurnController.Phase, _execution_step: int, _turn_number: int) -> void:
	_status.text = TurnController.get_phase_label()
	_advance.text = TurnController.get_advance_button_text()
	_end_match.disabled = TurnController.phase == TurnController.Phase.GAME_OVER
	_advance.disabled = TurnController.phase == TurnController.Phase.COMMAND and TurnController.local_ready
	_hint.text = _hint_for(TurnController.phase, TurnController.action_step)
	_advance.tooltip_text = _advance_tip()
	_turn_label.text = _turn_text()


## Line above the button. Command names whose orders are being set. The phases show the turn number.
func _turn_text() -> String:
	match TurnController.phase:
		TurnController.Phase.COMMAND:
			return "%s's Turn" % _local_player_name()
		TurnController.Phase.EXECUTION:
			return "Turn %d" % TurnController.turn_number
		TurnController.Phase.GAME_OVER:
			return "Game Over"
	return "New Match"
	_mode.text = _mode_text(TurnController.test_mode)
	_legacy.set_pressed_no_signal(not TurnController.use_phase_movement)


func _on_mode_changed(_test_mode: bool) -> void:
	_refresh(TurnController.phase, TurnController.execution_step, TurnController.turn_number)


func _mode_text(test_mode: bool) -> String:
	if test_mode:
		return "Mode: Test. Shift+T to switch."
	return "Mode: Normal (%s). Shift+T to switch." % _local_player_name()


func _local_player_name() -> String:
	return _player_name(TurnController.local_player_id)


func _player_name(id: int) -> String:
	for node in get_tree().get_nodes_in_group("players"):
		if node is Player and node.getPlayerId() == id:
			return node.getName()
	return "Player %d" % id


## Hover text for the top-left button. Says what this press does, and in Command whose orders it locks and who goes next.
func _advance_tip() -> String:
	var humans := Global.humanPlayers
	match TurnController.phase:
		TurnController.Phase.SETUP:
			var who := "%d players take turns giving orders, starting with %s." % [humans, _player_name(1)]
			if humans <= 1:
				who = "You give orders for %s. The computer plays the other fleets." % _player_name(1)
			return "Begin Match\nStarts the game and opens the first Command phase.\n%s" % who
		TurnController.Phase.GAME_OVER:
			return "Begin Match\nThe match is over. Press to start a new one."
		TurnController.Phase.COMMAND:
			if TurnController.test_mode:
				return "Lock Command (test mode)\nSkips the player order and starts phase I right away."
			return _ready_tip(humans)
		TurnController.Phase.EXECUTION:
			if TurnController.action_step == TurnController.ActionStep.LONG_RANGE_FIRE:
				return _fire_tip()
			return "%s\n%s" % [TurnController.get_advance_button_text(), _hint.text]
	return ""


func _fire_tip() -> String:
	var next := "the next phase" if TurnController.boarding_before_fire else "Boarding"
	return ("Finish Long Range Fire\n"
		+ "Before pressing: left click one of your ships, pick Archers or its siege weapon on the card,\n"
		+ "then right click an enemy inside the highlighted range.\n"
		+ "Pressing fires every ship that has a target, all at once, then opens %s.\n\n" % next
		+ "Archers: 1 hex. D6 per archer, a 6 kills one crew.\n"
		+ "Ballista: 1-4 hexes. D4 at or under the range kills one crew. Reloads 2 phases.\n"
		+ "Catapult: 2-6 hexes. D6 at or under the range rolls the catapult table. Reloads 1 phase.\n"
		+ "Ships in a boarding action cannot fire. A siege weapon that does not fire keeps reloading.")


func _ready_tip(humans: int) -> String:
	var current := TurnController.local_player_id
	var tip := "Ready\nNow choosing: %s.\nSet speed, sail, and crew for your ships, then press Ready to lock them in." % _player_name(current)
	if humans <= 1:
		return tip + "\nPressing Ready plays the turn out over phases I to VI."
	var order: Array[String] = []
	for id in range(1, humans + 1):
		order.append(_player_name(id))
	tip += "\nTurn order: %s." % " > ".join(order)
	if current < humans:
		return tip + "\nNext to choose: %s. Hand them the seat after you press Ready." % _player_name(current + 1)
	return tip + "\n%s chooses last. Pressing Ready plays the turn out over phases I to VI." % _player_name(current)


func _on_legacy_toggled(on: bool) -> void:
	TurnController.use_phase_movement = not on
	_refresh(TurnController.phase, TurnController.execution_step, TurnController.turn_number)


func _on_water_toggled(on: bool) -> void:
	var surface = _WATER_MATERIAL if on else _flat_tiles
	for node in get_tree().get_nodes_in_group("tiles"):
		if node is Tile and node.mesh_data and node.mesh_data.type == Tile.biome_type.Ocean:
			var mesh := node.get_child(0) as MeshInstance3D
			if mesh:
				mesh.material_override = surface


func _hint_for(phase: TurnController.Phase, step: TurnController.ActionStep) -> String:
	if not TurnController.use_phase_movement:
		return "Test Movement: left click a ship, then right click any highlighted hex within 2 tiles."
	if phase == TurnController.Phase.SETUP:
		return "Begin Match opens Command. Set speed and facing on a ship before locking."
	if phase == TurnController.Phase.COMMAND:
		if TurnController.test_mode:
			return "Lock Command starts execution phase 1 at the Move step."
		if TurnController.local_ready:
			return "Orders locked. Waiting for the other players."
		return "Set each ship's crew, speed, mast, and facing. Ready locks your orders until next turn."
	if phase == TurnController.Phase.GAME_OVER:
		return "Begin Match starts a new match."
	match step:
		TurnController.ActionStep.MOVE:
			if TurnController.use_phase_movement:
				return "Finish Move steps every ship the chart allows. Entering an occupied hex opens Boarding before Long Range Fire."
			return "Test Movement: left click a ship and right click a highlighted hex."
		TurnController.ActionStep.LONG_RANGE_FIRE:
			if TurnController.boarding_before_fire:
				return "Finish Long Range Fire resolves archery, then opens the next execution phase."
			return "Select a shooter and a target. Finish Long Range Fire resolves archery, then opens Boarding."
		TurnController.ActionStep.BOARDING:
			if TurnController.boarding_before_fire:
				return "Boarding already started for the ships that share a hex. Finish Boarding opens Long Range Fire."
			return "Finish Boarding resolves ships sharing a hex, then opens the next execution phase."
	return ""
