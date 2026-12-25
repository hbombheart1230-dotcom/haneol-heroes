extends "res://tools/sim/game_autopilot.gd"
## 맞은 순간이 내 공격 신호에 묻히나 (12-25 사용자 "언제 맞았는지를 잘 모르겠어"): 봇이 진짜 판을 도는 동안 진동 부탁·멈춤·흔들림·
## 적이 맞은 번쩍·큰 순간·맞음을 판 시각(ms)으로 하나도 빠짐없이 [ho] 줄로. 셈은 tools/audit/hurt_overlap.py.
## 돌리기: gdunit.yml scripts=res://tools/audit/hurt_overlap_trace.gd
##   hh_env=HH_AP_STAGE=manchuria_395,HH_AP_HERO=gwanggaeto,HH_AP_SEEDS=11_18_25,HH_AP_MISS=0.2,HH_AP_PORTRAIT=1,HH_BOT=v17human,HH_FIXED_FPS=240

var _hooked: Object = null
var _serial := 0
var _trauma := 0.0
var _stops := 0
var _from := ""


func _initialize() -> void:
	Haptics.probe = _on_haptic
	FeedbackAudio.probe = _on_sound
	physics_frame.connect(_poll)
	super()


func _ev(s: String) -> void:
	print("[ho] %d %s" % [_wall_ms(), s])


## 부른 곳: 맞음(hurt)·가벼운 맞음(light)·그 밖(mine: 내 공격·내닫기·처치).
func _on_haptic(ms: int, amp: float) -> void:
	var who := "mine"
	var at := "-"
	for f: Dictionary in get_stack():
		var fn := String(f["function"])
		if fn == "player_hurt" or fn.begins_with("hurt"):
			who = "hurt"
		elif fn == "player_light_hurt":
			who = "light"
		var file := String(f["source"]).get_file()
		if at == "-" and not file in ["haptic_player.gd", "feedback.gd", "hurt_overlap_trace.gd", "big_moment.gd"]:
			at = "%s:%d" % [file, int(f["line"])]
	_ev("hap %s %d %.2f %s" % [who, ms, amp, at])


func _on_sound(kind: StringName, _gap: float, _pitch: float, db: float, _key: bool) -> void:
	_ev("snd %s %.1f" % [kind, db])


func _hook() -> void:
	var fb := Feedback.instance
	if fb == null or fb == _hooked or fb.player == null:
		return
	_hooked = fb
	_trauma = fb.trauma
	_serial = Feedback.hit_serial
	fb.player.hurt.connect(func(a: int) -> void: _ev("hurt %d %d %s" % [a, fb.player.health.max, _cause(fb.player)]))
	fb.player.light_hurt.connect(func(a: int) -> void: _ev("light %d" % a))
	_ev("game %s" % fb.player.hero.id)


func _cause(p: Player) -> String:
	var e := p.hit_log.src as Enemy if is_instance_valid(p.hit_log.src) else null
	return "%s %s" % [p.hit_log.last, e.data.id if e and e.data else "-"]


func _poll() -> void:
	if not GameTime.tracing:
		GameTime.tracing = true
		_stops = 0
	_hook()
	var fb := Feedback.instance
	if fb == null:
		return
	if Feedback.hit_serial != _serial:
		_ev("flash %d" % (Feedback.hit_serial - _serial))
		_serial = Feedback.hit_serial
	if fb.trauma > _trauma + 0.002:
		_ev("shake %.3f" % (fb.trauma - _trauma))
	_trauma = fb.trauma
	if GameTime.trace.size() < _stops:
		_stops = 0
	for i in range(_stops, GameTime.trace.size()):
		var t: Array = GameTime.trace[i]
		if float(t[1]) > 0.0 and not bool(t[4]):
			print("[ho] %d stop %.3f %s" % [int(t[0]), float(t[1]), t[5]])
	_stops = GameTime.trace.size()
	if _stops >= GameTime.TRACE_MAX - 32:
		GameTime.trace.clear()
		_stops = 0
