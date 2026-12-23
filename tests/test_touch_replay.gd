extends GdUnitTestSuite
## 내닫기·기 모으기 재생 시험대 (touch_feel_1223): 만든 손짓(touch_strokes.gd)을 진짜 TouchController·SkillGesture에 넣어
## 놓침(내닫기·모으기가 안 됨)과 헛나감(걷기가 내닫기로 샘) 비율을 화면 셋 × 프레임 셋 × 끊김 × 마찰 셋 × 감도로 센다.
## 만든 손짓은 진짜 엄지가 아니다: 비율 자체가 아니라 앞뒤 차이만 본다. 표는 [touch-cell] 줄 (HH_TOUCH_N = 칸마다 손짓 수).

const Strokes := preload("res://tests/touch_strokes.gd")
const DATA := preload("res://data/input/touch_move.tres")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")
## 뷰포트 px/mm (720x1280, expand): S20 6.2형 20:9 = 720/64.6mm, 폴드 7 바깥 6.5형 21:9 = 720/65.0mm, 안쪽 8.0형 2184x1968 = 1280/150.8mm.
const SCREENS := {"S20": 11.15, "폴드 밖": 11.08, "폴드 안": 8.49}
## 화면마다 뷰포트 크기 (TouchUnit이 모양을 본다).
const VIEW := {"S20": Vector2(720, 1600), "폴드 밖": Vector2(720, 1680), "폴드 안": Vector2(1153, 1280)}
const FPS := [30.0, 60.0, 120.0]
const LEVELS := [1, 2, 3]

class ScreenCtrl extends TouchController:
	var view := Vector2(720, 1280)
	func viewport_size() -> Vector2:
		return view


var caster: SkillCaster
var ctrl: ScreenCtrl
var _old_path := ""
var _keep: Array = []
var _sets := {}
var _sense := {}  # 감도 표의 처음 값
## HH_TOUCH_SEED: 값을 고를 때 안 쓴 손짓으로 다시 재기.
var _seed := int(OS.get_environment("HH_TOUCH_SEED"))


func before_test() -> void:
	_old_path = GameSettings.settings_path
	GameSettings.settings_path = GameSettings.test_path()
	InputSensitivity.pin_normal()
	InputSensitivity.unpin()
	var player: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	caster = auto_free(SkillCaster.new())
	caster.player = player
	caster.kit = HERO.kit
	caster.world = self
	caster.projectile_scene = preload("res://scenes/projectile.tscn")
	caster.enemy_source = func() -> Array: return []
	add_child(caster)
	caster.set_physics_process(false)
	ctrl = auto_free(ScreenCtrl.new())  # 나무에 안 넣음 (설정 파일 안 읽음). player 없음 = 내닫기 판정만 센다
	ctrl.skill_caster = caster
	_keep = get_children()
	for k: StringName in [&"rest_speed_scale", &"regrip_speed_scale"]:
		_sense[k] = InputSensitivity.DATA.get(k)


func after_test() -> void:
	for k: StringName in _sense:
		InputSensitivity.DATA.set(k, _sense[k])
	GameSettings.settings_path = _old_path
	InputSensitivity.pin_normal()


## 견주기: HH_TOUCH_SETS = 묶음을 "__"로, 묶음 안 값을 ".."로 나눔 (예: base__onset_judge-1..walk_push_radius-36). TouchMoveData·TouchMoveInput의
## 같은 이름 값을 바꿔 잰다. 비우면 게임 값 한 묶음.
func _use_set(line: String) -> void:
	_sets = {}
	for kv in line.split("..", false):
		if "-" in kv:
			_sets[kv.get_slice("-", 0)] = float(kv.get_slice("-", 1))
	for k: StringName in [&"rest_speed_scale", &"regrip_speed_scale"]:  # 아주 민감 칸만: rest3-0.85, regrip3-1.1
		var row: PackedFloat32Array = _sense[k].duplicate()
		row[3] = _sets.get(String(k).get_slice("_", 0) + "3", row[3])
		InputSensitivity.DATA.set(k, row)
	ctrl.move_data = DATA.duplicate()
	_poke(ctrl.move_data)


func _poke(o: Object) -> void:
	for k: String in _sets:
		if k in o:
			o.set(k, bool(_sets[k]) if o.get(k) is bool else _sets[k])


func _reset() -> void:
	ctrl.cancel_all()
	for c in get_children():  # 나간 기술이 남긴 것
		if c not in _keep:
			c.free()
	ctrl.touch_input = TouchMoveInput.new()
	ctrl.touch_input.apply(ctrl.move_data)
	_poke(ctrl.touch_input)
	ctrl.last_flick_time = -INF
	if ctrl.has_method(&"note_frame"):
		ctrl.call(&"note_frame", -INF)
	caster.gesture.last_tap = -INF


## 손짓 하나를 넣는다. 반환: {"dash" 수, "tap", "charge", "at" 내닫기 [[시각, 방향], ...]}.
func _play(frames: Array) -> Dictionary:
	var out := {"dash": 0, "tap": 0, "charge": 0, "at": []}
	var last_up := 0.0
	for f: Array in frames:
		for e: Array in f[1]:
			if e[0] == 2:
				last_up = f[0]
	var held := 0.0
	var prev: float = frames[0][0]
	for f: Array in frames:
		var t: float = f[0]
		if t == last_up:  # 마지막 뗌 앞: 그때까지 이어 모으고 있었나
			out["charge"] = int(caster.is_gesture_charging() and held >= 0.8 - caster.gesture.threshold(caster, 0.0) - 0.2)
		for i in (f[1] as Array).size():
			var e: Array = f[1][i]
			var now := t + i * 0.00002
			var flick := ctrl.last_flick_time
			var tap := caster.gesture.last_tap
			ctrl.handle_event(_event(e[0], e[1]), now)
			if ctrl.last_flick_time != flick:
				out["dash"] += 1
				out["at"].append([now, ctrl.last_flick_dir])
			out["tap"] += int(caster.gesture.last_tap != tap)
		caster.input.update(t)
		if ctrl.has_method(&"note_frame"):
			ctrl.call(&"note_frame", t)
		held = held + t - prev if caster.is_gesture_charging() else 0.0
		prev = t
	return out


func _event(kind: int, pos: Vector2) -> InputEvent:
	if kind == 1:
		var d := InputEventScreenDrag.new()
		d.position = pos
		return d
	var e := InputEventScreenTouch.new()
	e.position = pos
	e.pressed = kind == 0
	return e


## 튕김마다: 시작된 뒤(다음 튕김 앞까지) 그 방향 45도 안으로 꼭 한 번 나갔나. 앞선 걷기가 낸 내닫기를 맞힘으로 세지 않는다 (12-23 채점 고침).
static func _missed(at: Array) -> bool:
	for i in Strokes.flicks.size():
		var f: Array = Strokes.flicks[i]
		var until: float = Strokes.flicks[i + 1][0] if i + 1 < Strokes.flicks.size() else INF
		var mine := at.filter(func(d: Array) -> bool: return d[0] >= f[0] and d[0] < until)
		if mine.size() != 1 or absf((mine[0][1] as Vector2).angle_to(f[1])) > PI / 4:
			return true
	return false


static func _bad(want: Dictionary, got: Dictionary) -> bool:
	if want.has("extra"):
		return got["dash"] > 1
	if want.has("dash") and (_missed(got["at"]) if want["dash"] > 0 else got["dash"] > 0):
		return true
	return (want.has("tap") and got["tap"] != want["tap"]) or (want.has("charge") and got["charge"] != 1)


func _cell(kind: String, screen: String, fps: float, hitch: bool, friction: int, n: int) -> int:
	var bad := 0
	for i in n:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([kind, friction, i + _seed])  # 같은 손짓을 화면·프레임·감도마다 그대로
		var stroke := Strokes.make(kind, friction, rng)
		rng.seed = hash([kind, friction, i + _seed, 7])
		_reset()
		ctrl.view = VIEW[screen]
		bad += int(_bad(Strokes.KINDS[kind], _play(Strokes.deliver(stroke, fps, hitch, SCREENS[screen], rng))))
	return bad


## 같은 mm 손짓은 화면이 달라도 같은 걷기 값·같은 내닫기 판정 (전화기 화면은 값이 예전 그대로 = 단위 1).
func test_same_thumb_travel_reads_the_same_on_every_screen() -> void:
	assert_float(TouchUnit.of(VIEW["S20"])).is_equal(1.0)
	assert_float(TouchUnit.of(VIEW["폴드 밖"])).is_equal(1.0)
	assert_float(TouchUnit.of(Vector2(720, 1280))).is_equal(1.0)
	for mm: float in [3.0, 6.5, 7.5]:  # 7.5mm를 0.1초에: 예전 안쪽 화면은 64px이라 내닫지 못했다
		var got: Array = []
		for screen: String in SCREENS:
			_reset()
			ctrl.view = VIEW[screen]
			var at := Vector2(300, 700)
			ctrl.handle_event(_event(0, at), 1.0)
			ctrl.handle_event(_event(1, at + Vector2(mm * 0.5 * SCREENS[screen], 0)), 1.05)
			var push := ctrl.touch_input.get_move_vector().x
			ctrl.handle_event(_event(1, at + Vector2(mm * SCREENS[screen], 0)), 1.095)
			got.append([push, ctrl.last_flick_time > 0.0])
		for g: Array in got:
			assert_float(g[0]).is_equal_approx(got[0][0], 0.02)
			assert_bool(g[1]).is_equal(mm > 6.4)


func test_bench(timeout := 1800000) -> void:
	var n := int(OS.get_environment("HH_TOUCH_N")) if OS.has_environment("HH_TOUCH_N") else 2
	var lines := OS.get_environment("HH_TOUCH_SETS").split("__", false)
	if lines.is_empty():
		lines = PackedStringArray(["게임"])
	for line in lines:
		_use_set(line)
		var total := _table(line, n)
		# 쓸 만한 바닥: 60 프레임·끊김 없음·S20·보통에서 톡·톡톡은 늘 톡이고 내닫기가 아니다.
		for kind: String in ["톡", "톡톡", "꾹"]:
			for level: int in _levels():
				assert_int(total[[level, kind, "S20", 60.0, false]]).override_failure_message("%s 감도 %d" % [kind, level]).is_equal(0)


## HH_TOUCH_LEVELS=3 · HH_TOUCH_FPS=60: 여러 묶음을 견줄 때 줄여서 잰다 (비우면 전부).
static func _levels() -> Array:
	return [int(OS.get_environment("HH_TOUCH_LEVELS"))] if OS.has_environment("HH_TOUCH_LEVELS") else LEVELS


static func _fps() -> Array:
	return [float(OS.get_environment("HH_TOUCH_FPS"))] if OS.has_environment("HH_TOUCH_FPS") else FPS


## 칸마다 [touch-cell] 묶음|감도|손짓|화면|fps|끊김|마찰|나쁜 수|손짓 수. 반환: 마찰을 합친 나쁜 수.
func _table(line: String, n: int) -> Dictionary:
	var total := {}
	for level: int in _levels():
		GameSettings.dash_sense = level
		GameSettings.charge_start = level
		for kind: String in Strokes.KINDS:
			for screen: String in SCREENS:
				for fps: float in _fps():
					for hitch: bool in [false, true]:
						for fr in 3:
							var bad := _cell(kind, screen, fps, hitch, fr, n)
							print("[touch-cell] %s|%s|%s|%s|%d|%d|%s|%d|%d" % [line, InputSensitivity.label(level), kind, screen, fps, int(hitch), Strokes.FRICTION[fr]["name"], bad, n])
							var key := [level, kind, screen, fps, hitch]
							total[key] = int(total.get(key, 0)) + bad
	return total
