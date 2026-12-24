class_name AimTally
extends RefCounted
## 평타가 빈 데를 치나 (자동 조작 전용, 읽기만 — 사용자 12-23 "세종이 사정거리에 적이 없으면 엄한 데다 쏜다").
## 쏜 순간(근접은 휘두르기 시작)마다 손·자동 / 연타 번호 / 까닭:
##   ok 눈에 보이고 맞는 적이 탄 길 쪽에 있음 · edge 겨눈 적이 지금 화면에 안 보임(발·몸 가운데가 다 밖) · hidden 땅속·뛴 몸 · rise 솟는 중
##   · invuln 무적 · none 사거리 안에 아무도 없음(근접) · free 겨눈 적 없이 앞으로(탄). 그리고 그 탄이 끝날 때까지 맞힌 수.
## dry = 던지는 동작만 하고 손에서 아무것도 안 나간 탭. 판마다 [aim-tally] 한 줄 (JSON).

var rows := {}
var out_px: Array[float] = []  # edge: 화면 밖으로 나간 거리
var miss_px: Array[float] = []  # ok인데 못 맞힌 탄: 겨눈 적과 탄 길 거리 (쏜 순간)
var taps := 0
var dry := 0
## 겨눔 셈 (12-23 붙잡기 전후): 대장·중간 우두머리가 산 동안 [타 수, 그를 겨눈 타 수, 맞은 탄, 대장에 맞은 탄], 겨눔이 산 적에서 다른 적으로 바뀐 수, 모든 타.
var boss_n := [0, 0, 0, 0]
var switches := 0
## 보이는 적을 겨눈 탄 (12-23 빈 탄 까닭): 거리 칸(200px마다) → [쏨, 빗맞음, 그 가운데 나는 동안 겨눈 적이 죽음].
var far := {}
var aims := 0
## 겨눔 규칙 견주기 (12-24 세종 27.1): 졸병을 겨눈 타 / 그 가운데 가장 가까운 적이 아님 · 코앞(NEAR px)에 적이 있던 타 / 먼 졸병에게 / 먼 큰 적에게
## · 큰 적(정예부터)이 보이던 타 / 큰 적을 겨눔 · 맞은 수(탄·휘두름) · 물러나던(코앞 적에게서 걸어 나감) 타 / 그때 코앞 적을 침.
var pick_n := {"trash": 0, "trash_far": 0, "close": 0, "close_trash": 0, "close_big": 0, "big": 0, "big_on": 0, "hits": 0, "back": 0, "back_near": 0}
const NEAR := 120.0
var _last: Enemy
var _a: AutoAttack
var _p: Player
var _windup := false
var _man := false  # 마지막 던지기가 손이었나


func start(p: Player) -> void:
	_p = p
	_a = p.get_node("AutoAttack") as AutoAttack
	_a.projectile_fired.connect(_on_fired)
	_a.ranged_windup.connect(_on_windup)
	_a.melee_windup.connect(_on_melee)
	_a.melee_swung.connect(_on_swung)


func _on_windup(_d: Vector2) -> void:
	if _windup:
		dry += 1
	_windup = _a.last_manual
	_man = _a.last_manual
	if _a.last_manual:
		taps += 1


func _row(manual: bool, why: String) -> Dictionary:
	var k := ("tap" if manual else "auto") + "_" + why
	if not rows.has(k):
		rows[k] = {"n": 0, "miss": 0}
	return rows[k]


## 방향 dir로 reach 안에서 겨눈 것으로 보이는 적과 까닭.
func judge(from: Vector2, dir: Vector2, reach: float) -> Array:
	var best: Enemy = null
	var best_s := INF
	for n in _a.enemies():
		var e := n as Enemy
		if e == null or not is_instance_valid(e) or e.health == null or e.health.is_dead():
			continue
		var to := e.global_position - from
		if to.length() > reach:
			continue
		var s := absf(dir.angle_to(to)) * 400.0 + to.length() * 0.2  # 쏜 쪽에 가장 가까운 것
		if s < best_s:
			best_s = s
			best = e
	return why_of(best) if best else [null, "none"]


func why_of(best: Enemy) -> Array:
	if EnemyLeap.is_hidden(best):
		return [best, "hidden"]
	if SpawnEntry.rising(best):
		return [best, "rise"]
	if best.phase_invuln > 0.0:
		return [best, "invuln"]
	var v := CameraView.rect(_p.get_viewport())
	var mid := best.global_position + best.data.sprite_offset * EnemySprite.look(best)
	if v.has_area() and not v.has_point(best.global_position) and not v.has_point(mid):
		var g := best.global_position
		out_px.append(maxf(maxf(v.position.x - g.x, g.x - v.end.x), maxf(v.position.y - g.y, g.y - v.end.y)))
		return [best, "edge"]
	return [best, "ok"]


func _on_fired(pr: Projectile) -> void:
	_windup = false
	var d := _a.stats()
	pr.action_applied.connect(func(hb: HurtBox2D) -> void:
		if _boss_alive() and hb and hb.get_parent() is Enemy:
			boss_n[2] += 1
			boss_n[3] += 1 if AimKeep.rank(hb.get_parent() as Enemy) >= 2 else 0)
	var aim := RangedAim.target(_a, _a.enemies(), d.manual_aim_far if _man else 0.0) as Enemy  # 게임이 고르는 그 적 (놓는 순간과 같은 식)
	_note(aim)
	var j := why_of(aim) if aim else [null, "free"]  # free = 겨눈 적 없이 앞으로 (탭만)
	var row := _row(_man, j[1])
	row["n"] += 1
	var off := -1.0
	if j[0] != null:
		var to: Vector2 = (j[0] as Enemy).global_position - pr.global_position
		off = absf(to.cross(pr.direction))
	var ok: bool = j[1] == "ok"
	var bin: String = "%d" % (int(aim.global_position.distance_to(pr.global_position) / 200.0) * 200) if ok else ""
	var ref: WeakRef = weakref(aim) if ok else null
	if ok:
		if not far.has(bin):
			far[bin] = [0, 0, 0]
		far[bin][0] += 1
	pr.tree_exiting.connect(func() -> void:
		pick_n["hits"] += pr.hits
		if pr.hits == 0:
			row["miss"] += 1
			if ok:
				miss_px.append(off)
				far[bin][1] += 1
				var t := ref.get_ref() as Enemy
				if t == null or t.health.is_dead():
					far[bin][2] += 1)


## 이번 타의 겨눔을 그 순간 보이는 적들과 견준다.
func _picks(aim: Enemy) -> void:
	if AimKeep.is_thing(aim):
		return
	var from := _p.global_position
	var view := AimKeep.view_of(_p, _a.stats())
	var near: Enemy = null
	var near_d := INF
	var big := false
	for n in _a.enemies():
		var e := n as Enemy
		if e == null or not is_instance_valid(e) or AimKeep.is_thing(e) or not AimKeep.seen(e, from, view):
			continue
		big = big or AimKeep.rank(e) >= 1
		var d := e.global_position.distance_to(from)
		if d < near_d:
			near_d = d
			near = e
	if near == null:
		return
	var trash := AimKeep.rank(aim) == 0
	var far_aim := aim.global_position.distance_to(from) > NEAR
	pick_n["trash"] += int(trash)
	pick_n["trash_far"] += int(trash and aim != near)
	pick_n["big"] += int(big)
	pick_n["big_on"] += int(big and not trash)
	if near_d <= NEAR:
		pick_n["close"] += 1
		pick_n["close_trash"] += int(far_aim and trash)
		pick_n["close_big"] += int(far_aim and not trash)
		if _p.move_input.dot(near.global_position - from) < 0.0:
			pick_n["back"] += 1
			pick_n["back_near"] += int(not far_aim)


var _melee_row: Dictionary


func _boss_alive() -> bool:
	for b in _p.get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		if b is Enemy and AimKeep.rank(b as Enemy) >= 2 and not (b as Enemy).health.is_dead() and not EnemyLeap.is_hidden(b as Enemy):
			return true
	return false


func _note(aim: Enemy) -> void:
	if aim == null:
		return
	aims += 1
	_picks(aim)
	if is_instance_valid(_last) and _last != aim and _last.health and not _last.health.is_dead() and not EnemyLeap.is_hidden(_last):
		switches += 1
	_last = aim
	if _boss_alive():
		boss_n[0] += 1
		boss_n[1] += 1 if AimKeep.rank(aim) >= 2 else 0


func _on_melee(dir: Vector2) -> void:
	var on := RangedAim.target(_a, _a.enemies()) as Enemy
	if on and on.global_position.distance_to(_p.global_position) <= _a.stats().melee_range + 40.0:
		_note(on)
	_melee_row = _row(_a.last_manual, judge(_p.global_position, dir, _a.stats().ranged_range)[1])
	_melee_row["n"] += 1


func _on_swung(_dir: Vector2, hits: int) -> void:
	pick_n["hits"] += hits
	if hits == 0 and not _melee_row.is_empty():
		_melee_row["miss"] += 1


static func mid_of(a: Array[float]) -> float:
	if a.is_empty():
		return -1.0
	var b := a.duplicate()
	b.sort()
	return snappedf(b[b.size() / 2], 0.1)


func line() -> String:
	var keys := rows.keys()
	keys.sort()
	var o := {}
	for k: String in keys:
		o[k] = [rows[k]["n"], rows[k]["miss"]]
	o["taps"] = taps
	o["boss_aim"] = boss_n
	o["switches"] = switches
	o["pick"] = pick_n
	o["aims"] = aims
	o["far"] = far
	o["dry"] = dry
	o["edge_px"] = [mid_of(out_px), snappedf(out_px.max(), 0.1) if not out_px.is_empty() else -1.0]
	o["ok_miss_off_px"] = mid_of(miss_px)
	return JSON.stringify(o)
