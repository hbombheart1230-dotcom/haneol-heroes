class_name FeelProbe
extends RefCounted
## 손맛·제어 측정 (측정 전용, HH_AP_FEEL=1일 때 game_autopilot이 틱마다 부른다). 게임 코드는 안 바꾸고 상태만 읽는다.
## A: 멈춰 있는 몫·공격 중 느림 몫·명중/연타/멈춤/흔들림/소리 빈도·기술 칸별 횟수·내닫기 수·물결 처치 속도.
## B: 영웅이 당한 제어(끌림·밀림·묶임·느려짐) 횟수·총 시간·출처.

const STILL_PX := 12.0  # 이 속도(px/s) 밑이면 멈춰 있음

var _t := 0.0
var _t_wave := 0.0
var _still := 0.0
var _slow := 0.0
var _dist := 0.0
var _hit0 := -1
var _hits := 0
var _combo := 0
var _stops := 0
var _stop_s := 0.0
var _shakes := 0
var _sounds := 0
var _last_snd := {}
var _trauma := 0.0
var _casts := {}  # 칸 이름 → 횟수
var _dashes := 0
var _was_dash := false
var _kills_wave := 0
var _cc_left := 0.0
var _cc_src := 0
var _cc := {}  # 종류 → [횟수, 초]
var _cc_by := {}  # "종류 출처" → 횟수
var _cc_kind := ""
var _root_freed := 0
var _was_root := false


func attach(c: SkillCaster) -> void:
	GameTime.tracing = true
	GameTime.trace.clear()
	c.skill_cast.connect(func(slot: SkillCaster.Slot, _h: int) -> void:
		var k: String = SkillCaster.Slot.keys()[slot]
		_casts[k] = int(_casts.get(k, 0)) + 1)
	c.combo_count.connect(func(_n: int) -> void: _combo += 1)


func tick(m: Node, p: Player, dt: float, wave: String) -> void:
	if p == null or not is_instance_valid(p) or p.is_dead():
		return
	_t += dt
	if wave != "boss":
		_t_wave += dt
		_kills_wave = m.state.kills
	var d := p.is_dashing()
	if d and not _was_dash:
		_dashes += 1
	_was_dash = d
	if not d and p.velocity.length() < STILL_PX:
		_still += dt
	_dist += p.velocity.length() * dt
	if p._swing_left > 0.0 and p._swing_mult < 1.0:
		_slow += dt
	if _hit0 < 0:
		_hit0 = Feedback.hit_serial
	_hits = Feedback.hit_serial - _hit0
	for e: Array in GameTime.trace:
		if not bool(e[4]):
			_stops += 1
			_stop_s += float(e[1])
	GameTime.trace.clear()
	var f := Feedback.instance
	if f:
		if f.trauma > _trauma + 0.01:
			_shakes += 1
		_trauma = f.trauma
		for k in f._last_played:
			if _last_snd.get(k) != f._last_played[k]:
				_sounds += 1
				_last_snd[k] = f._last_played[k]
	_cc_tick(p, dt)


func _cc_tick(p: Player, dt: float) -> void:
	var g := p.cc_guard
	var rooted := g.rooted()
	if _was_root and not rooted and p.is_dashing():
		_root_freed += 1
	_was_root = rooted
	var started := g._left > _cc_left + 0.001 or (g._left > 0.0 and g._source != _cc_src)
	_cc_left = g._left
	if started:
		_cc_src = g._source
		var src := instance_from_id(g._source) if g._source != 0 else null
		var en := src as Enemy
		var who := String(en.data.id) if en and en.data else "?"
		if rooted:
			_cc_kind = "root"
		elif g._pull_left > 0.0:
			var toward := en.global_position - p.global_position if en else Vector2.ZERO
			_cc_kind = "pull" if g._pull_vel.dot(toward) > 0.0 else "push"
		else:
			_cc_kind = "slow"
		_add(_cc_kind, 1, 0.0)
		_cc_by["%s %s" % [_cc_kind, who]] = int(_cc_by.get("%s %s" % [_cc_kind, who], 0)) + 1
	if rooted:
		_add("root", 0, dt)
	if g._pull_left > 0.0:
		_add("move", 0, dt)  # 끌림·밀림 움직이는 시간
	if _cc_kind == "slow" and p._swing_left > 0.0 and p._swing_mult < 1.0 and g._left > 0.0:
		_add("slow", 0, dt)


func _add(k: String, n: int, s: float) -> void:
	var a: Array = _cc.get(k, [0, 0.0])
	_cc[k] = [int(a[0]) + n, float(a[1]) + s]


## 한 줄: [feel] kind lab miss seed: key=val ...
func line(kind: String, lab: String, miss: float, s: int) -> String:
	var t := maxf(_t, 0.001)
	var parts := PackedStringArray([
		"t=%.1f" % _t, "tw=%.1f" % _t_wave, "still=%.3f" % (_still / t), "slow=%.3f" % (_slow / t), "spd=%.0f" % (_dist / t),
		"hits=%d" % _hits, "combo=%d" % _combo, "stops=%d" % _stops, "stop_s=%.2f" % _stop_s, "shakes=%d" % _shakes,
		"sounds=%d" % _sounds, "dashes=%d" % _dashes, "kw=%d" % _kills_wave, "freed=%d" % _root_freed])
	for k in _casts:
		parts.append("c_%s=%d" % [k, _casts[k]])
	for k in _cc:
		parts.append("cc_%s=%d/%.2f" % [k, _cc[k][0], _cc[k][1]])
	var by := PackedStringArray()
	for k in _cc_by:
		by.append("%s:%d" % [k.replace(" ", "@"), _cc_by[k]])
	return "[feel] %s %s miss %d%% seed %d: %s | by %s" % [kind, lab, roundi(miss * 100.0), s, " ".join(parts), ",".join(by)]
