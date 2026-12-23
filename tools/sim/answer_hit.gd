extends "res://tools/sim/pilsal_accident.gd"
## 답 물체를 '일부러 가서 칠 때' 무슨 일이 생기나 (사용자 12-23 "소다 화약통 겁나 안터져"): 답을 아는 손(know)으로, 졸병이 있는 채.
## 창이 열린 뒤 답 물체 곁(near_px)에 닿기까지 · 닿은 뒤 다 깰 때까지 · 답 물체가 맞은 것 가운데 센 것 / '팅'(멀어서 안 셈) ·
## 그동안 다른 적·대장이 맞은 수 (자동 겨눔이 딴 데로 간 몫) · 처음부터 다시 된 횟수 (타 수 규칙의 숨 돌림).
## env는 pilsal_accident와 같다, 손은 늘 know. HH_AH_CROWD=n: 창이 열릴 때 답 물체마다 둘레 70~110px에 졸병 n (HH_AH_MOB = 적 자료 이름, 기본 tsushima_wako). 줄: [ah] … (표: tools/sim/answer_hit_table.py)

const SEEN := &"answer_hit_seen"

var _b: Enemy
var _p: Player
var _stage := ""
var _c := {}


func _run() -> void:
	OS.set_environment("HH_ACC_HAND", "know")
	super()


func _scene(stage: StringName, hero: StringName, hand: String, tries: int, mode: int, seed_value: int) -> Dictionary:
	_stage = String(stage)
	return await super(stage, hero, hand, tries, mode, seed_value)


func _one(main: Node, e: Enemy, p: Player, c: SkillCaster, hand: String) -> Dictionary:
	_b = e
	_p = p
	_c = {"open": -1.0, "near": -1.0, "dead": -1.0, "count": 0, "ting": 0, "other": 0, "boss": 0, "resets": 0, "hits": {}, "mobs": 0, "n": 0}
	var r: Dictionary = await super(main, e, p, c, hand)
	if r.is_empty():
		return r
	var d := BossPilsalAnswer.data_of(e) if is_instance_valid(e) else null
	print("[ah] stage %s hero %s boss %s ok %d objs %d open_to_near %.2f near_to_dead %.2f counted %d ting %d other %d boss %d resets %d mobs %d near_px %.0f" % [_stage, p.hero.id, e.data.id, int(r["ok"]), int(_c["n"]),
		(float(_c["near"]) - float(_c["open"])) if float(_c["near"]) >= 0.0 else -1.0, (float(_c["dead"]) - float(_c["near"])) if float(_c["dead"]) >= 0.0 and float(_c["near"]) >= 0.0 else -1.0,
		int(_c["count"]), int(_c["ting"]), int(_c["other"]), int(_c["boss"]), int(_c["resets"]), int(_c["mobs"]), d.near_px if d else 0.0])
	return r


func _frame(armed: bool) -> void:
	if armed and is_instance_valid(_b) and is_instance_valid(_p) and BossPilsalAnswer.answering(_b) and not _b.has_meta(BossPilsalAnswer.SMALL):
		_watch()
	await super(armed)


func _watch() -> void:
	var now := EnemyAttack.now_sec()
	var d := BossPilsalAnswer.data_of(_b)
	var targets: Array = _b.get_meta(BossPilsalAnswer.TARGETS, [])
	if float(_c["open"]) < 0.0:
		_c["open"] = now
		_crowd(targets)
		for x in get_nodes_in_group(Enemy.GROUP):
			if x != _b and not targets.has(x):
				_c["mobs"] += 1
	for w: Variant in targets:
		if not is_instance_valid(w):
			continue
		var t := w as Enemy
		var id := t.get_instance_id()
		if not t.has_meta(SEEN):
			t.set_meta(SEEN, true)
			_c["n"] += 1
			t.health.damaged.connect(func(_n: Node, _ty: int, _a: int, _i: int, _m: float, _applied: int) -> void:
				_c["count" if PilsalChainGauge.close_enough(d, t, _p) else "ting"] += 1)
			t.health.died.connect(func(_n: Node) -> void: _c["dead"] = EnemyAttack.now_sec())
		if float(_c["near"]) < 0.0 and not t.health.is_dead() and PilsalChainGauge.close_enough(d, t, _p) and d.near_px > 0.0:
			_c["near"] = now
		var h := int(t.get_meta(PilsalTargetRules.HITS, 0))
		if h > int(_c["hits"].get(id, h)):
			_c["resets"] += 1
		_c["hits"][id] = h
	for x in get_nodes_in_group(Enemy.GROUP):
		var en := x as Enemy
		if en == null or targets.has(en) or en.has_meta(SEEN) or en.health == null:
			continue
		en.set_meta(SEEN, true)
		var key := "boss" if en == _b else "other"
		en.health.damaged.connect(func(_n: Node, _ty: int, _a: int, _i: int, _m: float, applied: int) -> void:
			if applied > 0 and is_instance_valid(_b) and BossPilsalAnswer.answering(_b):
				_c[key] += 1)


## 졸병이 한창인 판: 답 물체 둘레에 세운다 (난수 없음).
func _crowd(targets: Array) -> void:
	var n := int(_env("HH_AH_CROWD", "0"))
	var sp := _b.get_parent() as EnemySpawner
	var mob := load("res://data/enemies/%s.tres" % _env("HH_AH_MOB", "tsushima_wako")) as EnemyData
	if n <= 0 or sp == null or mob == null:
		return
	for w: Variant in targets:
		if is_instance_valid(w):
			for i in n:
				sp.spawn_at(mob, (w as Enemy).global_position + Vector2.from_angle(TAU * i / n + 0.4) * (70.0 + 40.0 * (i % 2)))
