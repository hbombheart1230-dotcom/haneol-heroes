extends GdUnitTestSuite
## 다 채우고 변형을 고르기 전 (32, 사용자 12-27): 마지막 장이 앞 장보다 약해지는 값이 없다. 표 줄 [six-power].

const SLOTS: Array[StringName] = [&"tap", &"dash", &"charge", &"counter"]
## 줄어드는 것이 좋거나 힘과 무관한 값: 칼바람 부채 각(넓게 갈수록 좁고 길다) · 도는 글자가 다시 치는 틈 · 내려오는 별 그림 크기.
const OK_DOWN := ["cone_deg", "hit_interval", "fall_size"]


func after_test() -> void:
	SkillGrowthData.mode = -1
	SynergyState.reset()


## last 줄의 마지막 한 장만 남긴 기술(five)과 다 채운 기술(six).
func _pair(hero: String, slot: StringName, last: StringName) -> Array[SkillDef]:
	var out: Array[SkillDef] = []
	for left in [1, 0]:
		var b := RunBuild.new()
		b.own = false
		b.hero = (load("res://data/heroes/%s.tres" % hero) as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
		for row: StringName in [&"wide", &"many"]:
			var u: UpgradeDef = b.hero.upgrade_pool.upgrades.filter(func(x: UpgradeDef) -> bool: return x.row == row and x.weight > 0.0 and x.mods[0].target == slot)[0]
			for i in SkillRows.full() - (left if row == last else 0):
				b.apply(u)
		out.append(SkillGrowthData.get_default().scaled_def(b.hero.kit.get(slot)))
	return out


## 한 번에 실리는 피해 배 (충전 단계 배율, 졸병 채움, 칼바람 졸병 몫까지).
func _hit(d: SkillDef, crowd: bool) -> float:
	var base := 0.0
	for p: String in ["max_damage", "damage", "damage_per_hit"]:
		if p in d:
			base = float(d.get(p))
			break
	if d.charge_scaling:
		base *= d.charge_scaling.damage_mult(1.0, d.vfx_level)
	if crowd:
		base = d.soldier_fill[mini(SkillGrowthData.get_default().wide_cards(d.vfx_level), d.soldier_fill.size() - 1)] * base if not d.soldier_fill.is_empty() else base
		base *= float(d.get("crowd_k")) if "crowd_k" in d else 1.0
	return base


func test_the_last_card_never_lowers_a_value() -> void:
	var bad := []
	for mode in 3:
		SkillGrowthData.mode = mode
		for hero: String in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
			for slot in SLOTS:
				for last: StringName in [&"wide", &"many"]:
					var two := _pair(hero, slot, last)
					var down := []
					for p in two[0].get_property_list():
						if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or not p.type in [TYPE_INT, TYPE_FLOAT] or p.name in OK_DOWN:
							continue
						var was := float(two[0].get(p.name))
						var now := float(two[1].get(p.name))
						if now < was - 0.0001:
							down.append("%s %.2f→%.2f" % [p.name, was, now])
					var boss := _hit(two[1], false) / maxf(_hit(two[0], false), 0.001)
					var crowd := _hit(two[1], true) / maxf(_hit(two[0], true), 0.001)
					print("[six-power] %d %s %s 마지막=%s 한 방 대장 ×%.3f 졸병 ×%.3f 내려간 값 %s" % [mode, hero, slot, last, boss, crowd, down])
					var fill := last == &"wide" and not two[0].soldier_fill.is_empty()  # 졸병 채움은 넓어진 만큼 내려간다: 떼에 준 합으로 본다 (test_form_wait_dealt)
					if boss < 0.995 or (crowd < 0.995 and not fill) or not down.is_empty():
						bad.append("%d %s %s %s ×%.3f ×%.3f %s" % [mode, hero, slot, last, boss, crowd, down])
	assert_array(bad).override_failure_message("마지막 장이 약하게 함: %s" % "\n".join(bad)).is_empty()
