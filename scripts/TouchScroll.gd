extends Node
## Reliable finger scrolling for a ScrollContainer (Android + mobile web + desktop).
## It reads touches globally, so buttons inside the list never block scrolling,
## and a press that turns into a scroll is cancelled so buttons only fire on real taps.

const DEADZONE := 14.0

static var last_scroll_ms: int = -100000

var sc: ScrollContainer
var _touch: int = -1
var _start: Vector2 = Vector2.ZERO
var _start_scroll: float = 0.0
var _dragging: bool = false
var _vel: float = 0.0
var _last_y: float = 0.0
var _last_t: int = 0
var _fling: float = 0.0


func attach(s: ScrollContainer) -> void:
	sc = s
	sc.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _visible_rect_has(p: Vector2) -> bool:
	return sc != null and sc.is_visible_in_tree() and sc.get_global_rect().has_point(p)


func _blocked() -> bool:
	# Do not scroll a page list while a popup dialog is open on top of it.
	var main = sc.get_tree().current_scene if sc.is_inside_tree() else null
	if main != null and main.has_method("dialog_open") and main.call("dialog_open"):
		var dlg = main.get("dialog")
		if dlg != null and is_instance_valid(dlg) and not (dlg as Node).is_ancestor_of(sc):
			return true
	return false


func _input(event: InputEvent) -> void:
	if sc == null or not sc.is_inside_tree():
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if e.pressed:
			if _touch == -1 and _visible_rect_has(e.position) and not _blocked():
				_touch = e.index
				_start = e.position
				_start_scroll = float(sc.scroll_vertical)
				_dragging = false
				_fling = 0.0
				_vel = 0.0
				_last_y = e.position.y
				_last_t = Time.get_ticks_msec()
		elif e.index == _touch:
			if _dragging:
				_fling = clampf(_vel, -4000.0, 4000.0)
				last_scroll_ms = Time.get_ticks_msec()
			_touch = -1
			_dragging = false
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		if d.index != _touch:
			return
		var dy: float = d.position.y - _start.y
		if not _dragging and absf(dy) > DEADZONE and absf(dy) > absf(d.position.x - _start.x):
			_dragging = true
			_cancel_presses(sc)
		if _dragging:
			sc.scroll_vertical = int(_start_scroll - dy)
			var now: int = Time.get_ticks_msec()
			var dt: float = maxf(0.001, float(now - _last_t) / 1000.0)
			_vel = lerpf(_vel, -(d.position.y - _last_y) / dt, 0.35)
			_last_y = d.position.y
			_last_t = now
			last_scroll_ms = now
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			if _visible_rect_has(mb.position) and not _blocked():
				var step: float = 90.0 * mb.factor if mb.factor > 0.0 else 90.0
				sc.scroll_vertical += int(-step if mb.button_index == MOUSE_BUTTON_WHEEL_UP else step)


func _process(delta: float) -> void:
	if sc == null or _touch != -1 or absf(_fling) < 20.0:
		return
	sc.scroll_vertical += int(_fling * delta)
	_fling *= exp(-4.0 * delta)


func _cancel_presses(n: Node) -> void:
	for c in n.get_children():
		if c is BaseButton:
			var b: BaseButton = c
			if b.disabled:
				continue
			b.disabled = true
			b.disabled = false
		elif c.has_method("cancel_press"):
			c.call("cancel_press")
		_cancel_presses(c)
