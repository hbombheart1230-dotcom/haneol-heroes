extends CardsV4Rig
## 광개토 변형의 자리 (메인 12-25): 센 적 하나에서는 몰아치기가, 떼에서는 완성과 쓸어버리기가 낫다. 진짜로 쳐서 총 피해를 견준다 (방어·받아치기 배율 없음).

const DT := 1.0 / 60.0
const QUAKE := {&"quake_heavy": 3, &"quake_wide": 3}
const QUAKE_HARD := {&"quake_heavy": 3, &"quake_wide": 4}  # 어려움: 원이 340까지
const TRAIL := {&"trail_power": 3, &"trail_wide": 3}
const CONQ := {&"conq_power": 3, &"conq_wide": 3}

var _dealt := 0


func _total(slot: StringName, cards: Dictionary, form: StringName, foes: Array) -> int:
	enemies.clear()
	var all := cards.duplicate()
	if form != &"":
		all[form] = 1
	var rb := _build(GW, all)
	if slot == &"tap" and (rb.hero.kit.tap as QuakeSkill).aftershock_delay <= 0.0:
		rb.apply(_card(rb.hero, &"major_aftershock"))
	if slot == &"dash" and (rb.hero.kit.dash as ThunderTrailSkill).field_time <= 0.0:
		rb.apply(_card(rb.hero, &"major_field"))
	_dealt = 0
	for f in foes:
		var e := _foe(f[0], f[1])
		if e.data.is_boss:  # 대장은 진짜로 움직인다 (다가오고 예고하고 떨쳐낸다)
			e.target = player
			e.set_physics_process(true)
		e.health.damaged.connect(func(_a: Variant, _b: Variant, _c: Variant, _d: Variant, _e: Variant, applied: int) -> void: _dealt += applied)
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	var d := SkillGrowthData.get_default().scaled_def(rb.hero.kit.get(slot) as SkillDef)  # 싸움에서 쓰는 그대로 (경지 배율까지)
	ctx.skill = d
	VfxRng.seed_for_test(3)
	seed(3)
	var run := d.cast(ctx, 1.0)
	for i in (250 if slot == &"dash" else 130):
		await get_tree().physics_frame
		if run and not run.finished:
			run.tick(DT)
		for e: Enemy in enemies:
			BossShake.tick(e)  # 떨쳐내기도 켠 채로
	VfxRng.reset()
	return _dealt


func test_focus_wins_on_one_and_the_rest_win_on_a_crowd() -> void:
	SkillGrowthData.mode = 0
	var one := [[Vector2(90, 0), BOSS]]  # 진짜 대장 (보스 틀 · 떨쳐내기)
	var few := one + [[Vector2(-70, 40), SOLDIER], [Vector2(40, 90), SOLDIER]]
	var many := []
	for i in 10:
		many.append([Vector2.from_angle(TAU * i / 10.0) * (80.0 + 25.0 * (i % 3)), SOLDIER])
	var broad := []  # 원 밖까지 흩어진 떼
	for i in 10:
		broad.append([Vector2.from_angle(TAU * i / 10.0) * (120.0 + 50.0 * (i % 4)), SOLDIER])
	for row: Array in [[&"tap", QUAKE, &"quake_rock"], [&"counter", CONQ, &"conq_seal"], [&"counter", CONQ, &"conq_spread"], [&"tap", QUAKE, &"earth_split"], [&"tap", QUAKE_HARD, &"earth_split", 1], [&"dash", TRAIL, &"trail_spread"]]:
		SkillGrowthData.mode = row[3] if row.size() > 3 else 0
		var got := {}
		var sets := {"하나": one, "하나와 졸병 둘": few, "떼 열": many}
		if row.size() > 3:
			sets.erase("하나와 졸병 둘")
		elif row[2] in [&"earth_split", &"trail_spread"]:
			sets.merge({"넓은 떼 열": broad, "대장과 떼": one + many})
		for name: String in sets:
			var foes: Array = sets[name]
			var turns := 1 if name == "떼 열" and row[0] != &"dash" else 4  # 움직이는 대장은 네 방향의 합으로
			got[name] = [0, 0]
			for k in turns:
				var placed := foes.map(func(f: Array) -> Array: return [(f[0] as Vector2).rotated(TAU * k / turns) * (1.0 + 0.2 * k), f[1]])
				got[name][0] += await _total(row[0], row[1], &"", placed)
				got[name][1] += await _total(row[0], row[1], row[2], placed)
			print("[form-dmg] %s%s %s 완성 %d 변형 %d (%.2f배)" % [row[2], " 어려움" if row.size() > 3 else "", name, got[name][0], got[name][1], float(got[name][1]) / maxi(got[name][0], 1)])
		assert_int(got["하나"][0]).is_greater(0)
		if row[2] == &"trail_spread":  # 흩어진 떼를 찾아가 친다. 뭉친 떼는 완성보다 약해도 된다 (메인 12-26: 0.8 이상)
			assert_float(float(got["넓은 떼 열"][1]) / got["넓은 떼 열"][0]).is_between(1.2, 1.3)
			assert_float(float(got["떼 열"][1]) / got["떼 열"][0]).is_between(0.8, 1.3)
			assert_float(float(got["하나"][1]) / got["하나"][0]).is_between(0.7, 0.85)
			continue
		if row[2] in [&"conq_spread", &"earth_split"]:  # 떼에 쓰는 쪽
			assert_float(float(got["떼 열"][1]) / got["떼 열"][0]).is_between(1.2, 1.3)
			assert_float(float(got["하나"][1]) / got["하나"][0]).is_between(0.7, 0.85)
			if got.has("넓은 떼 열"):
				assert_float(float(got["넓은 떼 열"][1]) / got["넓은 떼 열"][0]).is_between(1.15, 1.35)
			continue
		assert_float(float(got["하나"][1]) / got["하나"][0]).is_between(1.17, 1.45)  # 대장에게 확실히 낫게 (메인 12-26: 1.2배)
		assert_float(float(got["떼 열"][1]) / got["떼 열"][0]).is_between(0.7, 0.85)
