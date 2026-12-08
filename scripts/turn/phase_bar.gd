extends CanvasLayer
## Phase bar at the top middle of the screen. Layout is scenes/ui/phase_bar.tscn.
## Art is from assets/2D/Phase Inidcator_Assets. Swap any picture in the Inspector.
##
## Vase: icon on the left. Main: the orange Cmd, I-VI bar. Sub: the black Movement, Attack, Ramming, Boarding strip.
## Command, Setup, and Game Over show Cmd with no sub-phase. Execution shows its phase number and the current step.

@export var main_command: Texture2D
## Phase I to VI, in order.
@export var main_phases: Array[Texture2D] = []
@export var sub_none: Texture2D
@export var sub_movement: Texture2D
@export var sub_attack: Texture2D
@export var sub_ramming: Texture2D
@export var sub_boarding: Texture2D
@export var vase_command: Texture2D
@export var vase_movement: Texture2D
@export var vase_attack: Texture2D
@export var vase_ramming: Texture2D
@export var vase_boarding: Texture2D

const _TIP := "Where the game is in the turn.\nCmd is the Command phase: set speed, sail, and crew, then press Ready.\nI to VI are the six phases that play the orders out.\nThe black strip shows the step inside a phase: Movement, Attack (Long Range Fire), Ramming, Boarding."

@onready var _bar: Control = $Bar
@onready var _vase: TextureRect = %Vase
@onready var _main: TextureRect = %Main
@onready var _sub: TextureRect = %Sub


func _ready() -> void:
	## Pass lets the tooltip show. The screen_menu group stops clicks on the bar from selecting the map under it.
	_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	_bar.add_to_group("screen_menu")
	TurnController.phase_changed.connect(func(_phase, _step, _turn): _refresh())
	_refresh()


func _refresh() -> void:
	_bar.tooltip_text = "%s\n\nNow: %s" % [_TIP, TurnController.get_phase_label()]
	var step := TurnController.execution_step
	if TurnController.phase != TurnController.Phase.EXECUTION or step < 1 or step > main_phases.size():
		_show(main_command, sub_none, vase_command)
		return
	var main := main_phases[step - 1]
	match TurnController.action_step:
		TurnController.ActionStep.MOVE:
			_show(main, sub_movement, vase_movement)
		TurnController.ActionStep.LONG_RANGE_FIRE:
			_show(main, sub_attack, vase_attack)
		TurnController.ActionStep.BOARDING:
			_show(main, sub_boarding, vase_boarding)
		_:
			_show(main, sub_none, vase_command)


func _show(main: Texture2D, sub: Texture2D, vase: Texture2D) -> void:
	_main.texture = main
	_sub.texture = sub
	_vase.texture = vase
