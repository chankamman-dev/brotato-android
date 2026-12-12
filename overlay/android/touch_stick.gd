extends Node2D

# The PC pack uses a 1920 x 1080 viewport with aspect kept. ScreenTouch and
# ScreenDrag already arrive in that space, even on letterboxed displays.
const RADIUS := 128.0
const DEAD_ZONE := 0.12
const ACTIONS := ["analog_move_left", "analog_move_right", "analog_move_up", "analog_move_down"]

var wave_timer: Timer
var _finger := -1
var _center := Vector2.ZERO
var _offset := Vector2.ZERO
var _held := []


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	hide()


func _active() -> bool:
	return is_instance_valid(wave_timer) and not wave_timer.is_stopped() and not wave_timer.paused \
			and not get_tree().paused and not ProgressData.settings.mouse_only


func _process(_delta: float) -> void:
	if not _active():
		_release()
		hide()
	else:
		visible = _finger >= 0 or Input.get_connected_joypads().empty()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed:
			if event.index == _finger:
				_release()
			return
		if _finger >= 0 or not _active() or event.position.x > get_viewport_rect().size.x * 0.5:
			return
		_finger = event.index
		_center = event.position
		update()
	elif event is InputEventScreenDrag and event.index == _finger and _active():
		_offset = (event.position - _center).limit_length(RADIUS)
		var amount = _offset.length() / RADIUS
		var input = Vector2.ZERO
		if amount > DEAD_ZONE:
			# Input.get_vector applies the pack's circular dead zone to raw strengths.
			var deadzone = InputMap.action_get_deadzone(ACTIONS[0])
			input = _offset.normalized() * range_lerp(amount, DEAD_ZONE, 1.0, deadzone, 1.0)
		var strengths = [-input.x, input.x, -input.y, input.y]
		for i in ACTIONS.size():
			var action = ACTIONS[i]
			if strengths[i] > 0.0:
				Input.action_press(action, strengths[i])
				if not _held.has(action):
					_held.append(action)
			elif _held.has(action):
				Input.action_release(action)
				_held.erase(action)
		update()


func _release() -> void:
	if _finger < 0:
		return
	for action in _held:
		Input.action_release(action)
	_held.clear()
	_finger = -1
	_offset = Vector2.ZERO
	update()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		_release()


func _draw() -> void:
	var idle = _finger < 0
	var center = Vector2(220, get_viewport_rect().size.y - 220) if idle else _center
	var alpha = 0.32 if idle else 0.7
	draw_circle(center, RADIUS, Color(0.06, 0.06, 0.09, alpha * 0.6))
	draw_arc(center, RADIUS, 0.0, TAU, 64, Color(1, 1, 1, alpha), 5.0, true)
	draw_circle(center + _offset, 54.0, Color(1, 1, 1, alpha))
