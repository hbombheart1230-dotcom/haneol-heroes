extends "res://tools/sim/pilsal_accident.gd"
## 답을 푼 뒤 (12-23 사용자 "기꺾일 때 너무 멀리 있어서 가기 힘든 케이스 · 이만주랑 소다가 기꺾 조건이 발동을 안 하는 것 같네"):
## 답을 아는 손(know)으로 큰 필살을 풀게 하고, 풀린 순간부터 잰다 — 기꺾(그로기)이 열렸나 · 그때 영웅과 대장 사이 · 첫 타까지 몇 초 · 그로기 길이.
## 풀린 뒤에는 REACT초 가만히 있다가 붙어 패는 손(mash: 걸어가며 곧장 내닫기 한 번)으로 대장에게 간다. 대장 체력은 늘 가득.
## env는 pilsal_accident와 같다 (HH_ACC_STAGE · HH_ACC_HERO · HH_ACC_SCENES · HH_ACC_TRIES · HH_ACC_MODE), 손은 늘 know.
## 줄: [gr] stage hero boss solved open groggy dist0 dist_open dist_04 len first last hits reach speed dash  (표: tools/sim/groggy_reach_table.py)

const REACT := 0.25  # 풀린 것을 알아채는 시간 (HH_GR_REACT로 바꿈)
## HH_GR_STAND=1: 사람처럼 — 답 물체를 다 깬 뒤 보상 장면(사냥개·불길) 동안 그 자리에 서서 본다 (know 손은 그동안 이미 대장에게 걸어간다).

var _stage := ""


func _run() -> void:
	OS.set_environment("HH_ACC_HAND", "know")
	super()


func _scene(stage: StringName, hero: StringName, hand: String, tries: int, mode: int, seed_value: int) -> Dictionary:
	_stage = String(stage)
	return await super(stage, hero, hand, tries, mode, seed_value)


func _play(e: Enemy, p: Player, c: SkillCaster, hand: String, f: int) -> void:
	if OS.get_environment("HH_GR_STAND") == "1" and (e.has_meta(PilsalFireRun.AT) or e.has_meta(PilsalFinishRush.AT)):
		p.set_move_input(Vector2.ZERO)
		return
	super(e, p, c, hand, f)


func _oks(e: Enemy) -> int:
	return super(e) + int(e.get_meta(PilsalCounterAnswer.OKS, 0))


func _one(main: Node, e: Enemy, p: Player, c: SkillCaster, hand: String) -> Dictionary:
	var r: Dictionary = await super(main, e, p, c, hand)
	if r.is_empty():
		return r
	var head := "[gr] stage %s hero %s boss %s" % [_stage, p.hero.id, e.data.id]
	if not r["ok"]:
		print("%s solved 0" % head)
		return r
	var got := {"hits": 0, "first": -1.0, "last": -1.0, "open": -1.0}  # 람다는 값을 베껴 가므로 표에 담는다
	var t0 := EnemyAttack.now_sec()
	var opened := -1.0
	var on_hit := func(_n: Node, _t: int, _a: int, _i: int, _m: float, applied: int) -> void:
		if applied > 0 and float(got["open"]) >= 0.0:
			got["hits"] += 1
			got["last"] = EnemyAttack.now_sec() - t0 - float(got["open"])
			if float(got["first"]) < 0.0:
				got["first"] = got["last"]
	e.health.damaged.connect(on_hit)
	var dist0 := p.global_position.distance_to(e.global_position)
	var dist_open := -1.0
	var dist_04 := -1.0
	var length := 0.0
	var groggy := 0
	_dash_in = 0.0
	for f in 900:
		if not is_instance_valid(e) or not is_instance_valid(p) or p.is_dead():
			break
		if main.call("is_choosing"):
			(main.get("seal_choice") as SealChoice).pick(0)
		var now := EnemyAttack.now_sec() - t0
		var d := p.global_position.distance_to(e.global_position)
		if opened < 0.0 and BossBreak.broken(e):
			opened = now
			got["open"] = now
			groggy = int(e.has_meta(BossFrame.GROGGY))
			length = float(e.get_meta(BossBreak.UNTIL, t0 + now)) - t0 - now
			dist_open = d
		elif opened >= 0.0 and not BossBreak.broken(e):
			break
		elif opened < 0.0 and now > 2.0:
			break
		if opened >= 0.0 and dist_04 < 0.0 and now - opened >= 0.4:
			dist_04 = d
		e.health.current = e.health.max
		p.health.current = p.health.max
		if now < float(_env("HH_GR_REACT", str(REACT))):
			p.set_move_input(Vector2.ZERO)
		else:
			_play(e, p, c, "mash", f)
		await process_frame
	if is_instance_valid(e) and e.health.damaged.is_connected(on_hit):
		e.health.damaged.disconnect(on_hit)
	var aa := c.auto_attack()
	var reach := (aa.stats().melee_range if aa and aa.stats().use_melee else 160.0) + (e.body_radius * e.size_mult if is_instance_valid(e) else 0.0)
	print("%s solved 1 open %.2f groggy %d dist0 %.0f dist_open %.0f dist_04 %.0f len %.2f first %.2f last %.2f hits %d reach %.0f speed %.0f dash %.0f" % [head, opened, groggy, dist0, dist_open, dist_04, length,
		float(got["first"]), float(got["last"]), int(got["hits"]), reach, p.hero.move_speed, p.hero.dash_distance])
	return r
