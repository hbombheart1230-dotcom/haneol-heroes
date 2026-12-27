extends CardsV4Rig
## 화폭: 완성의 작은 화폭이 떨어진 다른 무리에 펼쳐져도, 큰 화폭 안의 큰 적(정예부터)은 앞 장보다 약하게 맞지 않는다 (메인 12-27).
## 완성은 화폭 한 장의 피해를 낮추고 작은 화폭으로 돌려준다: 작은 화폭이 졸병 쪽으로 가면 대장은 낮춘 몫만 남아 151 → 128이었다.

const WHO := ["안쪽 대장", "가장자리 대장", "겹친 자리 대장", "가장자리 중장", "가장자리 정예", "비껴 겹친 대장"]
const STEPS := [[0, 3, 2, 3, 3], [0, 2, 3, 3, 3], [1, 4, 3, 4, 4], [1, 3, 4, 4, 4]]  ## 난이도, 앞 장, 완성


func _canvas(mode: int, wide: int, many: int) -> CanvasSkill:
	SkillGrowthData.mode = mode
	SkillGrowthData.top_open = true
	var rb := _build(SA)
	for row: Array in [[&"wide", wide], [&"many", many]]:
		var c := rb.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row[0] and u.weight > 0.0 and u.mods[0].target == &"charge")[0] as UpgradeDef
		for i in int(row[1]):
			rb.apply(c)
	if mini(wide, many) >= SkillRows.full():
		rb.apply(FormSides.base_of(rb.hero, &"charge"))  # 변형과 함께 얹히는 완성 (겹화폭)
	return SkillGrowthData.get_default().scaled_def(rb.hero.kit.charge) as CanvasSkill


## 큰 적 여섯(WHO)과 화폭 밖 위쪽에 모인 졸병 넷에게 한 번 펼친다. edge = 가장자리 적의 거리, far = 졸병 무리의 거리 (px). 반환: 여섯이 받은 피해.
## flip = 아래쪽에도 무리가 있고, 펼친 직후 위쪽 무리가 줄어 아래가 더 많아진다.
func _dealt(s: CanvasSkill, edge: float, far: float, flip := false) -> Array:
	enemies.clear()
	_foe(Vector2(0, 120), BOSS)
	_foe(Vector2(0, edge), BOSS)
	_foe(Vector2(0, -edge), BOSS)
	_foe(Vector2(edge, 0), MID)
	var elite: EnemyData = SOLDIER.duplicate()
	elite.is_elite = true
	_foe(Vector2(-edge, 0), elite)
	_foe(Vector2(0, -edge).rotated(PI / 6.0), BOSS)
	var top: Array[Enemy] = []
	for i in (5 if flip else 4):
		top.append(_foe(Vector2(-45 + 30 * i, -far), SOLDIER))
		if flip and i < 4:
			_foe(Vector2(-45 + 30 * i, far), SOLDIER)
	ctx.skill = s
	var run := s.cast(ctx, 1.0)
	for i in 300:
		if flip and i == 6:
			for k in 2:
				top[k].global_position = Vector2(4000, 0)
		await get_tree().physics_frame
		if run and not run.finished:
			run.tick(1.0 / 60.0)
	var out := enemies.slice(0, WHO.size()).map(func(e: Enemy) -> int: return int(e.get_meta(&"raw")))
	for e: Enemy in enemies:
		e.free()
	enemies.clear()
	for c in get_children():
		if c is DamageZone or c is CanvasSwirl or c is WaveRake:
			c.free()
	return out


@warning_ignore("unused_parameter")
func test_a_far_twin_never_weakens_a_big_foe(timeout := 300000) -> void:
	for st: Array in STEPS:
		var old := _canvas(st[0], st[1], st[2])
		var edge := old.radius_for(1.0) * 0.85
		var far := _canvas(st[0], st[3], st[4]).radius_for(1.0) * 1.22
		var was := await _dealt(_canvas(st[0], st[1], st[2]), edge, far)
		var now := await _dealt(_canvas(st[0], st[3], st[4]), edge, far)
		print("[form-dmg] 겹화폭 난이도 %d %dm%d → %dm%d (가장자리 %.0f, 무리 %.0f): %s → %s" % (st + [edge, far, was, now]))
		var moved := await _dealt(_canvas(st[0], st[3], st[4]), edge, far, true)
		print("[form-dmg]   무리가 바뀌면: %s" % [moved])
		for i in WHO.size():
			assert_int(int(moved[i])).override_failure_message("무리가 바뀜, %s: %d → %d" % [WHO[i], was[i], moved[i]]).is_greater_equal(floori(int(was[i]) * 0.98))
			assert_int(int(was[i])).is_greater(0)
			assert_int(int(now[i])).override_failure_message("난이도 %d %dm%d → 완성, %s: %d → %d" % [st[0], st[1], st[2], WHO[i], was[i], now[i]]).is_greater_equal(floori(int(was[i]) * 0.98))
		for i: int in [2, 5]:  # 작은 화폭까지 맞으니 덤이 없다
			assert_float(float(now[i]) / was[i]).override_failure_message("%s: %d → %d" % [WHO[i], was[i], now[i]]).is_less(1.15)


## 대장 하나만 있으면 '풀리는 화폭'은 완성의 덤을 잃는다: 쓸어버리기라 대장에게 약하되 0.7 아래로는 안 내려간다 (메인 12-27).
@warning_ignore("unused_parameter")
func test_the_unrolling_form_keeps_its_share_on_a_lone_boss(timeout := 300000) -> void:
	for st: Array in [[0, 3], [1, 4]]:
		for at: float in [60.0, 150.0, 300.0]:
			var got := []
			for form: float in [0.0, 1.02]:
				var s := _canvas(st[0], st[1], st[1])
				s.unroll_ratio = form
				enemies.clear()
				var e := _foe(Vector2(0, at), BOSS)
				ctx.skill = s
				var run := s.cast(ctx, 1.0)
				for i in 300:
					await get_tree().physics_frame
					if run and not run.finished:
						run.tick(1.0 / 60.0)
				got.append(int(e.get_meta(&"raw")))
				e.free()
				for c in get_children():
					if c is DamageZone or c is CanvasSwirl or c is WaveRake:
						c.free()
			print("[form-dmg] 풀리는 화폭, 대장 하나 (난이도 %d, %.0fpx): 완성 %d → 변형 %d (%.2f배)" % [st[0], at, got[0], got[1], float(got[1]) / got[0]])
			assert_float(float(got[1]) / got[0]).is_between(0.7, 0.9)
