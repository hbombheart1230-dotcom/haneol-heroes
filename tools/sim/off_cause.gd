class_name OffCause
extends RefCounted
## 화면 밖 원거리 원인 재기 (연구 전용, 읽기만 — 게임 값·meta는 바꾸지 않는다; 12-13 메인 요청).
## TellLog가 틱마다 부른다 (HH_AP_TELL=1). [vs-tell] 줄의 "oc" 칸.
## 원거리 적이 판정 화면(여유 24) 밖에 나간 '한 번'마다 시작 까닭: spawn(처음부터 밖) / hero(화면이 적에게서 멀어짐) / self(적이 스스로 나감).
## 밖에 있는 틱마다 상태: inelig(따라붙기 대상 아님) / formation / attack(공격 중) / stagger / delay(0.5초 기다림) /
##   blocked(걷는 속도가 기대의 절반 아래) / outrun(다가오지만 영웅이 더 빨리 멀어짐) / closing(좁혀 옴).
## 판 피해: 물결별, 무엇에 맞았나(HitLog.last)별.

var secs := {}
var ep := {}  # 까닭 → [횟수, 초]
var dist_sum := 0.0
var dist_n := 0
var wave_dmg := {}
var src_dmg := {}
var _ep := {}  # 적 → [시작 시각, 까닭]
var _prev := {}
var _cam_prev := Vector2.INF
var _hp := -1
var _src_prev := ""


func tick(now: float, dt: float, wave: String, list: Array, p: Player) -> void:
	var vp := p.get_viewport()
	var r := CameraView.rect(vp)
	if r.size == Vector2.ZERO:
		return
	var camc := r.get_center()
	var camd := camc - _cam_prev if _cam_prev != Vector2.INF else Vector2.ZERO
	_cam_prev = camc
	var seen := {}
	for x in list:
		if not is_instance_valid(x):
			continue
		var e := x as Enemy
		if e == null or e.health == null or e.health.is_dead() or not TellLog.is_ranged(e):
			continue
		seen[e] = true
		var pos := e.global_position
		var off := OffscreenCatchup.is_off(vp, pos, 24.0)
		if off:
			if not _ep.has(e):
				_ep[e] = [now, _cause(e, pos, camc, camd)]
			var b := _bucket(e, p, now)
			secs[b] = float(secs.get(b, 0.0)) + dt
			dist_sum += pos.distance_to(p.global_position)
			dist_n += 1
		elif _ep.has(e):
			_end(e, now)
		_prev[e] = pos
	for e in _ep.keys():
		if not seen.has(e):
			_end(e, now)
	for e in _prev.keys():
		if not seen.has(e):
			_prev.erase(e)
	_damage(wave, p)


func _cause(e: Enemy, pos: Vector2, camc: Vector2, camd: Vector2) -> String:
	if not _prev.has(e):
		return "spawn"
	var o := (pos - camc).normalized()
	var en_out := (pos - (_prev[e] as Vector2)).dot(o)
	var cam_out := -camd.dot(o)
	return "hero" if cam_out >= en_out else "self"


func _bucket(e: Enemy, p: Player, now: float) -> String:
	if not OffscreenCatchup.eligible(e):
		return "inelig"
	if e.formation:  # 대형: 단계 + 가운데가 화면 안쪽(hold_ready)인지 (12-13 A 측정)
		var fb := e.formation
		var ph := String(FormationCycle.Phase.keys()[fb.cycle.phase]).to_lower()
		var cin := fb.spawner != null and fb.spawner.is_inside_tree() and OffscreenCatchup.hold_ready(fb.spawner.get_viewport(), fb.anchor)
		return "f_%s_%s" % [ph, "cin" if cin else "cout"]
	if e.attack and e.attack.state != EnemyAttack.State.READY:
		return "attack"
	if e.is_stunned() or (e.reaction and (e.reaction.is_staggered() or e.reaction.is_down())):
		return "stagger"
	var d := OffscreenCatchup.get_default()
	var s: Variant = e.get_meta(OffscreenCatchup.SINCE, null)  # 읽기만 (mult()를 부르면 시각이 바뀐다)
	var k := 1.0
	if s is Vector2 and now - (s as Vector2).y <= OffscreenCatchup.GAP + 0.02 and now - (s as Vector2).x >= d.delay:
		k = OffscreenCatchup.mult_for(e, d)
	else:
		return "delay"
	var u := (p.global_position - e.global_position).normalized()
	if e.velocity.length() < e.move_speed * k * 0.5:
		return "blocked"
	return "closing" if (e.velocity - p.velocity).dot(u) > 0.0 else "outrun"


func _end(e: Variant, now: float) -> void:
	var a: Array = _ep[e]
	var c := String(a[1])
	var v: Array = ep.get(c, [0, 0.0])
	ep[c] = [int(v[0]) + 1, float(v[1]) + now - float(a[0])]
	_ep.erase(e)


func _damage(wave: String, p: Player) -> void:
	var hp := p.health.current
	if _hp >= 0 and hp < _hp:
		var src := String(p.hit_log.last) if p.hit_log else "?"
		wave_dmg[wave] = int(wave_dmg.get(wave, 0)) + _hp - hp
		src_dmg[src] = int(src_dmg.get(src, 0)) + _hp - hp
	_hp = hp


func summary() -> Dictionary:
	var s := {}
	for k in secs:
		s[k] = snappedf(float(secs[k]), 0.01)
	var e := {}
	for k in ep:
		e[k] = [ep[k][0], snappedf(float(ep[k][1]), 0.01)]
	return {"secs": s, "ep": e, "dist": snappedf(dist_sum / maxf(dist_n, 1), 1.0), "wave_dmg": wave_dmg, "src_dmg": src_dmg}
