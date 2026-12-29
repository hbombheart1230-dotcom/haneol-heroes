extends "res://tools/sim/game_autopilot.gd"
## 소리 점검 (12-24, 측정만): 진짜 판 한 번을 봇이 도는 동안 소리 부탁을 하나도 빠짐없이 [snd] 줄로 남긴다.
## 거르기 전 부탁이라 (FeedbackAudio.probe) 실제 시각·기계 빠르기와 상관없다 — 간격·상한·목소리 다툼은 tools/audio/mix_trace.py가 게임 시각으로 다시 센다.
## 줄: [snd] 판 시각(초) 물리틱 종류 최소간격 음높이 더한dB 부른곳 중요(0·1)  ·  [snd-ev] 시각 일 (내닫기·피함·맞음·기술·쓰러뜨림)
## 돌리기: gdunit.yml scripts=res://tools/audit/sound_trace.gd hh_env=HH_AP_STAGE=…,HH_AP_SEEDS=11,HH_AP_MISS=0.2,HH_FIXED_FPS=240
## HH_AP_ALLCARDS=1: 판 시작에 모든 패를 끝까지 (tools/sim/all_cards.gd).
## 소리가 싸움을 바꾸는지: HH_SND_MUTE=1,HH_AP_DETCHECK=1 → 같은 기계에서 같은 씨앗을 두 번, 둘째 판은 효과음을 끄고 소리 난수도 다르게.
## [vs-det-check] same이면 (30틱마다 영웅·적 상태 해시까지 같음) 소리는 싸움에 닿지 않는다.

var _hooked: Object = null
var _games := 0
var _mute := OS.get_environment("HH_SND_MUTE") == "1"


func _initialize() -> void:
	FeedbackAudio.probe = _on_sound
	physics_frame.connect(_hook)
	if OS.get_environment("HH_AP_ALLCARDS") == "1":  # 패를 끝까지 익힌 판 (모든 타가 큰 명중이 되는 쪽)
		root.add_child.call_deferred((load("res://tools/sim/all_cards.gd") as GDScript).new())
	if OS.get_environment("HH_SND_TRAUMA0") == "1":  # 휘청·털기 흔들림을 0으로 (흔들림이 싸움에 새는 길인지 가르기)
		(load(Feedback.FEEL_PATH) as CombatFeelData).poise_trauma = 0.0
	super()


func _t() -> String:
	return "%.3f %d" % [Engine.get_physics_frames() / 60.0, Engine.get_physics_frames()]


func _on_sound(kind: StringName, gap: float, pitch: float, db: float, key: bool) -> void:
	print("[snd] %s %s %.3f %.3f %.1f %s %d" % [_t(), kind, gap, pitch, db, _caller(), int(key)])


## 소리 파일들(feedback*)을 뺀 첫 부른 곳.
func _caller() -> String:
	for s: Dictionary in get_stack():
		var f := String(s["source"]).get_file()
		if not f.begins_with("feedback") and f != "sound_trace.gd" and f != "big_moment.gd":
			return "%s:%d" % [f, int(s["line"])]
	return "-"


func _ev(s: String) -> void:
	print("[snd-ev] %s %s" % [_t(), s])


func _on_node_added(n: Node) -> void:
	super(n)
	if n is Feedback:
		_games += 1
		if _mute and _games % 2 == 0:
			(n as Feedback).sfx_enabled = false
			(n as Feedback)._rng.seed = 987654
			print("[snd-mute] game %d muted" % _games)
	if n is Enemy:
		var d := (n as Enemy).data
		(n as Enemy).killed.connect(func(e: Enemy) -> void: _ev("kill " + _tag(e.data)))
		_ev("spawn " + _tag(d))


func _tag(d: EnemyData) -> String:
	return "?" if d == null else "%s%s%s" % [d.id, " BOSS" if d.is_boss else "", " ELITE" if d.is_elite else ""]


func _hook() -> void:
	var fb := Feedback.instance
	if fb == null or fb == _hooked:
		return
	_hooked = fb
	if fb.player:
		fb.player.dash_started.connect(func(_d: Vector2) -> void: _ev("dash"))
		fb.player.evaded.connect(func() -> void: _ev("evade"))
		fb.player.hurt.connect(func(a: int) -> void: _ev("hurt %d" % a))
	if fb.skill_caster:
		fb.skill_caster.skill_started.connect(func(slot: int, d: SkillDef) -> void: _ev("press slot=%d %s" % [slot, d.display_name]))
		fb.skill_caster.skill_cast.connect(func(slot: int, hits: int) -> void: _ev("cast slot=%d hits=%d" % [slot, hits]))
