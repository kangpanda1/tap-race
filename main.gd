extends Node2D
## Tap Race: balapan tap-tap lawan bot, offline. Tap cepat buat ngebut,
## gak ditap melemes pelan tapi tetap jalan. Mobile-first portrait.

const LANE_W: float = 150.0
const ROAD_W: float = 600.0
const TRACK_M: float = 1000.0
const PX_PER_M: float = 10.0
const BASE_SPEED: float = 9.0
const MAX_SPEED: float = 34.0
const TAP_BOOST: float = 2.2
const DECAY: float = 7.5
const PLAYER_LANE: int = 1
const BOT_LANES: Array[int] = [0, 2, 3]

const CAR_COLORS: Array[Color] = [
	Color(0.88, 0.22, 0.26), Color(0.22, 0.5, 0.92),
	Color(0.95, 0.72, 0.15), Color(0.3, 0.75, 0.4)
]
const BOT_NAMES: Array[String] = ["Rangga", "Sinta", "Bang Jo"]
const BOT_INITIALS: Array[String] = ["R", "S", "J"]

var speed: float = BASE_SPEED
var progress: float = 0.0
var bots: Array[float] = []
var bot_pace: Array[float] = []
var bot_phase: Array[float] = []
var bot_fin: Array[float] = []
var state: String = "countdown"
var count_t: float = 3.6
var race_t: float = 0.0
var taps: int = 0
var best_s: float = -1.0
var place: int = 0
var hint_t: float = 2.5
var last_tap_frame: int = -1

var pos_label: Label
var spd_label: Label
var dist_label: Label
var prog_bar: ProgressBar
var count_label: Label
var hint_label: Label
var over_root: Control
var res_label: Label
var best_label: Label


func _ready() -> void:
	randomize()
	_reset_bots()
	_build_ui()
	_load_best()


func _reset_bots() -> void:
	bots = []
	bot_pace = []
	bot_phase = []
	bot_fin = []
	for i in 3:
		bots.append(0.0)
		bot_pace.append(randf_range(13.5, 18.0))
		bot_phase.append(randf() * TAU)
		bot_fin.append(-1.0)


func _process(delta: float) -> void:
	if state == "countdown":
		count_t -= delta
		if count_t > 0.0:
			count_label.text = str(maxi(int(ceilf(count_t)), 1))
		else:
			state = "race"
			count_label.text = "GO!"
			var tw := create_tween()
			tw.tween_property(count_label, "modulate:a", 0.0, 0.7)
		queue_redraw()
		return
	if state != "race":
		return
	race_t += delta
	hint_t = maxf(hint_t - delta, 0.0)
	hint_label.visible = hint_t > 0.0 and taps < 4
	speed = maxf(BASE_SPEED, speed - DECAY * delta)
	progress += speed * delta
	for i in bots.size():
		if bot_fin[i] >= 0.0:
			continue
		var target: float = bot_pace[i] + sin(race_t * 0.7 + bot_phase[i]) * 3.0
		var gap: float = bots[i] - progress
		if gap > 50.0:
			target -= 3.0
		elif gap < -70.0:
			target += 3.5
		bots[i] += target * delta
		if bots[i] >= TRACK_M:
			bots[i] = TRACK_M
			bot_fin[i] = race_t
	if progress >= TRACK_M:
		progress = TRACK_M
		state = "finished"
		_finish()
	_update_hud()
	queue_redraw()


func _update_hud() -> void:
	var ahead: int = 0
	for p in bots:
		if p > progress:
			ahead += 1
	pos_label.text = "POS %d/4" % (ahead + 1)
	spd_label.text = "KEC %d km/j" % int(speed * 3.6)
	dist_label.text = "%dm / %dm" % [int(progress), int(TRACK_M)]
	prog_bar.value = progress / TRACK_M


func _unhandled_input(event: InputEvent) -> void:
	var hit: bool = false
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		hit = true
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		hit = true
	if hit:
		_tap()


func _tap() -> void:
	if state != "race":
		return
	if Engine.get_process_frames() == last_tap_frame:
		return
	last_tap_frame = Engine.get_process_frames()
	taps += 1
	speed = minf(speed + TAP_BOOST, MAX_SPEED)


func _finish() -> void:
	place = 1
	for i in bots.size():
		if bot_fin[i] >= 0.0:
			place += 1
	var is_new: bool = best_s < 0.0 or race_t < best_s
	if is_new:
		best_s = race_t
		_save_best(race_t)
	count_label.text = ""
	hint_label.visible = false
	res_label.text = "FINIS P%s\nWaktu: %.2f dtk\n%d tap" % [str(place), race_t, taps]
	best_label.text = "REKOR BARU!" if is_new else "Rekor: %.2f dtk" % best_s
	over_root.visible = true


func _restart() -> void:
	_reset_bots()
	progress = 0.0
	speed = BASE_SPEED
	race_t = 0.0
	taps = 0
	place = 0
	hint_t = 2.5
	last_tap_frame = -1
	over_root.visible = false
	count_label.modulate.a = 1.0
	count_label.text = "3"
	count_t = 3.6
	state = "countdown"
	queue_redraw()


func _lane_x(lane: int, road_l: float) -> float:
	return road_l + (float(lane) + 0.5) * LANE_W


func _draw() -> void:
	var vp := get_viewport_rect().size
	var w: float = vp.x
	var h: float = vp.y
	var road_l: float = (w - ROAD_W) * 0.5
	var pyp: float = h * 0.62
	draw_rect(Rect2(0, 0, w, h), Color(0.24, 0.42, 0.24))
	draw_rect(Rect2(road_l, 0, ROAD_W, h), Color(0.24, 0.26, 0.3))
	draw_rect(Rect2(road_l - 8, 0, 8, h), Color(0.85, 0.85, 0.85))
	draw_rect(Rect2(road_l + ROAD_W, 0, 8, h), Color(0.85, 0.85, 0.85))
	# garis lane putus-putus
	for l in range(1, 4):
		var x: float = road_l + float(l) * LANE_W
		var lo: float = progress - (h - pyp) / PX_PER_M
		var hi: float = progress + pyp / PX_PER_M
		var m: float = floorf(lo / 8.0) * 8.0
		while m < hi:
			var yy: float = pyp - (m - progress) * PX_PER_M
			if yy > -60.0 and yy < h + 60.0:
				draw_rect(Rect2(x - 3, yy, 6, 4.0 * PX_PER_M), Color(0.9, 0.9, 0.85))
			m += 8.0
	# garis start
	var ys: float = pyp - (0.0 - progress) * PX_PER_M
	if ys > -20.0 and ys < h + 20.0:
		draw_rect(Rect2(road_l, ys, ROAD_W, 14.0), Color(0.92, 0.92, 0.9))
	# garis finis kotak-kotak
	var yf: float = pyp - (TRACK_M - progress) * PX_PER_M
	if yf > -60.0 and yf < h + 60.0:
		for c in 20:
			for r in 2:
				var col: Color = Color(0.1, 0.1, 0.1) if (c + r) % 2 == 0 else Color(0.95, 0.95, 0.95)
				draw_rect(Rect2(road_l + float(c) * (ROAD_W / 20.0), yf - 30.0 + float(r) * 30.0, ROAD_W / 20.0, 30.0), col)
	# penanda jarak tiap 100m
	var font: Font = ThemeDB.fallback_font
	for k in range(1, 10):
		var mk: float = float(k) * 100.0
		var ym: float = pyp - (mk - progress) * PX_PER_M
		if ym > -30.0 and ym < h + 30.0:
			draw_string(font, Vector2(road_l - 96, ym + 8), "%dm" % int(mk), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 1, 1, 0.8))
	# mobil bot
	for i in bots.size():
		var bx: float = _lane_x(BOT_LANES[i], road_l)
		var by: float = pyp - (bots[i] - progress) * PX_PER_M
		if by > -140.0 and by < h + 140.0:
			_draw_car(bx, by, CAR_COLORS[i + 1], BOT_INITIALS[i])
		elif by <= -140.0:
			draw_colored_polygon(PackedVector2Array([Vector2(bx, 46), Vector2(bx - 20, 78), Vector2(bx + 20, 78)]), CAR_COLORS[i + 1])
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(bx, h - 46), Vector2(bx - 20, h - 78), Vector2(bx + 20, h - 78)]), CAR_COLORS[i + 1])
	# mobil pemain
	_draw_car(_lane_x(PLAYER_LANE, road_l), pyp, CAR_COLORS[0], "")


func _draw_car(x: float, y: float, col: Color, label: String) -> void:
	draw_rect(Rect2(x - 46, y - 70, 92, 150), Color(0, 0, 0, 0.25))
	draw_rect(Rect2(x - 58, y - 60, 14, 42), Color(0.08, 0.08, 0.08))
	draw_rect(Rect2(x + 44, y - 60, 14, 42), Color(0.08, 0.08, 0.08))
	draw_rect(Rect2(x - 58, y + 22, 14, 42), Color(0.08, 0.08, 0.08))
	draw_rect(Rect2(x + 44, y + 22, 14, 42), Color(0.08, 0.08, 0.08))
	draw_rect(Rect2(x - 48, y - 80, 96, 160), col)
	draw_rect(Rect2(x - 36, y - 52, 72, 34), Color(0.75, 0.88, 0.95))
	draw_rect(Rect2(x - 36, y + 18, 72, 26), Color(0.6, 0.72, 0.8))
	if label != "":
		draw_string(ThemeDB.fallback_font, Vector2(x - 48, y + 68), label, HORIZONTAL_ALIGNMENT_CENTER, 96, 28, Color(1, 1, 1, 0.85))


func _mk_label(txt: String, size: int, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = col
	ls.outline_size = 10
	ls.outline_color = Color(0, 0, 0, 0.85)
	l.label_settings = ls
	l.text = txt
	return l


func _build_ui() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	pos_label = _mk_label("POS 1/4", 34)
	pos_label.position = Vector2(20, 16)
	hud.add_child(pos_label)
	spd_label = _mk_label("KEC 0 km/j", 26)
	spd_label.position = Vector2(20, 62)
	hud.add_child(spd_label)
	dist_label = _mk_label("0m / 1000m", 26)
	dist_label.position = Vector2(20, 100)
	hud.add_child(dist_label)
	prog_bar = ProgressBar.new()
	prog_bar.position = Vector2(60, 1216)
	prog_bar.size = Vector2(600, 20)
	prog_bar.min_value = 0.0
	prog_bar.max_value = 1.0
	prog_bar.show_percentage = false
	hud.add_child(prog_bar)
	hint_label = _mk_label("TAP-TAP BUAT NGEBUT!", 34, Color(1, 0.92, 0.5))
	hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_label.position = Vector2(140, 1080)
	hint_label.visible = false
	hud.add_child(hint_label)
	count_label = _mk_label("3", 140, Color(1, 1, 1))
	count_label.set_anchors_preset(Control.PRESET_CENTER)
	count_label.position = Vector2(320, 480)
	hud.add_child(count_label)
	over_root = CenterContainer.new()
	over_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	over_root.visible = false
	var panel := PanelContainer.new()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	res_label = _mk_label("FINIS", 52)
	res_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	best_label = _mk_label("", 30, Color(1, 0.92, 0.5))
	best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var again := Button.new()
	again.text = "MAEN LAGI"
	again.add_theme_font_size_override("font_size", 40)
	again.pressed.connect(_restart)
	vb.add_child(res_label)
	vb.add_child(best_label)
	vb.add_child(again)
	panel.add_child(vb)
	over_root.add_child(panel)
	hud.add_child(over_root)


func _load_best() -> void:
	if not OS.has_feature("web"):
		return
	var v: Variant = JavaScriptBridge.eval("(function(){try{return localStorage.getItem('taprace_best')||''}catch(e){return ''}})()", true)
	var s := String(v)
	if s != "":
		best_s = s.to_float()


func _save_best(t: float) -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("(function(){try{localStorage.setItem('taprace_best','%.2f')}catch(e){}})()" % t, true)
