extends "res://tests/test_hero_dps_probe.gd"
## 대장 앞 빌드가 고르기 방식마다 얼마나 다른가 (보고용, HH_PICK_PROBE=1일 때만, 수치를 바꾸지 않는다 — docs/research/upgrade_cards_12-13.md).
## 영웅마다 자기 전장을 GrownHeroes(우두머리가 나오는 순간)로 방식(HH_PICK_POLICY)마다 씨앗 여럿 돌린다:
##   first = 게임과 같은 가중치 뽑기 3장 중 늘 첫 장 (무작위), a / b = 3장 중 갈래 0 / 1 패가 있으면 그것 (한 갈래 몰기).
## 판마다 찍는 것 ([pick-build] 한 줄 JSON): 경지, 고른 패, 기술마다 패 수·모습 단계·판정 크기 배율·주요 수치,
## 그리고 허수아비(한 놈 초당 피해)·떼(초당 처치)를 기술 칸 하나씩만 써서 잰 값 (피해 분포).
## 재기: tap = 부모와 같은 30초 탭 연타 + 자동 공격, dash/charge/counter = 그 기술만 (3초·6초 가득·5초마다).
## 겹침 셈은 tools 밖 파이썬으로 (문서에 식).

const POLICIES := ["first", "a", "b"]
const SLOTS := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE,
	"counter": SkillCaster.Slot.COUNTER}
const GAP := {SkillCaster.Slot.DASH: 3.0, SkillCaster.Slot.CHARGE: 6.0, SkillCaster.Slot.COUNTER: 5.0}
## 기술 모습을 보는 수치 (있는 것만 찍는다).
const LOOK := ["radius", "outer_radius", "width", "length", "beats", "hit_count", "count", "bites", "max_bolts", "max_stars",
	"radial_blades", "extra_waves", "whirl_time", "path_time", "end_burst_radius", "field_time", "chain_count",
	"star_burst_radius", "extra_stars", "extra_butterflies", "petal_time", "max_radius", "duration", "lifetime",
	"cone_deg", "cuts", "counter_follow_ratio", "leave_path_time", "finish_blades"]

var _slot: int = SkillCaster.Slot.TAP


func _loop(p: Player, atk: AutoAttack, caster: SkillCaster, list: Array, refill: Callable) -> void:
	if OS.get_environment("HH_PICK_PROBE") != "1" or _slot == SkillCaster.Slot.TAP:
		super._loop(p, atk, caster, list, refill)
		return
	p.facing = Vector2.UP  # 허수아비·떼 쪽
	var t0 := _t
	var next := 0.5
	while _t - t0 < TIME:
		_t += DT
		Engine.time_scale = 1.0
		p._physics_process(DT)
		caster.tick(DT, _t)
		if _t - t0 >= next and caster.is_ready(_slot):
			next = _t - t0 + float(GAP[_slot])
			caster.cast(_slot, 1.0 if _slot == SkillCaster.Slot.CHARGE else 0.0)
		for c in get_children():
			if c is Projectile and not c.is_queued_for_deletion():
				var pr := c as Projectile
				pr._physics_process(DT)
				if pr.is_queued_for_deletion() or pr.ignore_collisions:
					continue
				for e in list:
					if is_instance_valid(e) and not e.health.is_dead() and not pr.has_meta(&"hit_%d" % e.get_instance_id()) \
							and pr.hit_reach(e.global_position) <= BossSim.HURT_R:
						pr.set_meta(&"hit_%d" % e.get_instance_id(), true)
						pr._on_area_entered(e.get_node("HurtBox2D"))
						if pr.ignore_collisions:
							break
		for e in list:
			if is_instance_valid(e) and not e.health.is_dead():
				e._physics_process(DT)
		refill.call()


func _look(h: HeroData, level: int) -> Dictionary:
	var g := SkillGrowthData.get_default()
	var out := {}
	for name: String in SLOTS:
		var sk := h.kit.get(name) as SkillDef
		if sk == null:
			continue
		var row := {"cards": RunBuild.cards_of(sk), "vfx": sk.vfx_level, "stage": g.stage_of(sk.vfx_level), "size": g.size_at(sk.vfx_level)}
		for prop: String in LOOK:
			if prop in sk and typeof(sk.get(prop)) in [TYPE_INT, TYPE_FLOAT]:
				row[prop] = snappedf(float(sk.get(prop)), 0.01)
		out[name] = row
	out["level"] = level
	return out


func test_pick_policy_report(timeout := 14400000) -> void:
	if OS.get_environment("HH_PICK_PROBE") != "1":
		assert_bool(true).is_true()
		return
	var seeds := int(OS.get_environment("HH_SEEDS")) if OS.get_environment("HH_SEEDS") != "" else 6
	var pick := OS.get_environment("HH_PICK_HEROES")
	var old_size := get_tree().root.size
	get_tree().root.size = Vector2i(720, 1280)  # 세로 폰 (사람 봇 시뮬과 같게)
	for id: String in (HEROES if pick == "" else Array(pick.split("-"))):
		for policy: String in POLICIES:
			OS.set_environment("HH_PICK_POLICY", policy)
			for s in seeds:
				var g: Array = await GrownHeroes.take(self, id, s + 1, GrownHeroes.At.BOSS)
				SkillGrowthData.mode = 0  # 보통 (모습 단계 셈을 게임과 같게)
				SkillGrowthData.top_open = int(g[1]) >= 15
				var row := {"hero": id, "policy": policy, "seed": s + 1, "stacks": g[3], "look": _look(g[0], int(g[1]))}
				var dmg := {}
				for name: String in SLOTS:
					_slot = SLOTS[name]
					var r: Array = await _measure(g[0])
					dmg[name] = [snappedf(r[0], 0.1), snappedf(r[1], 0.01)]
				_slot = SkillCaster.Slot.TAP
				row["dmg"] = dmg
				print("[pick-build] " + JSON.stringify(row))
			GrownHeroes._cache.clear()  # 사본이 쌓이지 않게
	OS.set_environment("HH_PICK_POLICY", "")
	get_tree().root.size = old_size
	assert_bool(true).is_true()
