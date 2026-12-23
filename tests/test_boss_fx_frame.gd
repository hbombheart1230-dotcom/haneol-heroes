extends GdUnitTestSuite
## 대장 기술 효과 공통 틀 (사용자 12-15 "적장 스킬 이펙트는 영웅 3단계 급, 어려움·지옥은 4단계 급"): BossFxFrame.
## 등급은 난이도에서, 4단계 비율은 영웅 성장 값에서. 겉모습만 (판정·시간은 대장 데이터 그대로).

const FRAME := "res://data/feel/boss_fx_frame.tres"
## 틀을 건 대장 벌 (묶음마다 늘린다).
const SETS := ["waki_fx", "kurushima_fx", "shimazu_fx",
	"tsushima_fx", "galohan_fx", "galdahap_fx", "murongxi_fx", "limanju_fx", "oshiwake_fx", "oidang_fx", "jungnim_fx", "mukpo_fx"]  # 12-16 아홉 더
const SLOT := EnemyFxSet.Slot


func after_test() -> void:
	SkillGrowthData.mode = -1


func _frame() -> BossFxFrame:
	return load(FRAME) as BossFxFrame


func _fxset(n: String) -> EnemyFxSet:
	return load("res://data/vfx/enemy/%s.tres" % n) as EnemyFxSet


## 벌이 쓰는 휘두름·맞닿음·단계 넘김 그림 (영웅급 칸 포함).
func _arts(fx: EnemyFxSet) -> Array[SkillVfxData]:
	var out: Array[SkillVfxData] = []
	for src: EnemyFxSet in [fx, fx.hero]:
		if src == null:
			continue
		for v: SkillVfxData in src.strike + src.impact + [src.phase, src.hero_mark]:
			if v and not out.has(v):
				out.append(v)
	return out


func test_tier_from_difficulty() -> void:
	var f := _frame()
	assert_int(f.tier(0)).is_equal(3)
	assert_int(f.tier(1)).is_equal(4)
	assert_int(f.tier(2)).is_equal(4)
	assert_int(f.tier(-1)).is_equal(3)  # 난이도 모름 (시험·도구) = 보통


func test_tier_four_ratios_come_from_hero_growth() -> void:
	var g := SkillGrowthData.get_default()
	var r := _frame().ratio(4)
	assert_float(float(r["size"])).is_equal_approx(g.size[4] / g.size[3], 0.0001)
	assert_float(float(r["glow"])).is_equal_approx(g.glow[4] / g.glow[3], 0.0001)
	assert_float(float(_frame().ratio(3)["size"])).is_equal_approx(1.0, 0.0001)
	assert_float(float(r["shake"])).is_equal_approx(g.cast_shake[4], 0.0001)


## 3단계 급 기준: 본 그림 ≥0.7초, 빛 = 틀 값(상한 안), 한 장, 시간 순서 두 단계 이상, 끝 1.4~2.0초.
func test_every_framed_art_meets_tier_three() -> void:
	var f := _frame()
	for n in SETS:
		var fx := _fxset(n)
		assert_object(fx.frame).override_failure_message(n).is_same(f)
		if n in ["waki_fx", "kurushima_fx", "shimazu_fx"]:  # 몸 위 (와키 안 A). 12-16 아홉은 제 큰 그림을 몸 아래로 둔 채 (적을 덮지 않게)
			assert_bool(fx.art_under_bodies).override_failure_message(n).is_false()
		for v in _arts(fx):
			var d := f.staged(v, 3, fx.frame_ramp, fx.ground_tint)
			var tag := "%s %s" % [n, v.resource_path]
			assert_float(d.glow).override_failure_message(tag).is_less_equal(f.glow_cap)
			if f.ink_shadow.a > 0.0:
				assert_bool(d.has_ink_shadow()).override_failure_message(tag).is_true()
			if not v.has_decal():
				continue
			assert_float(d.decal_time).override_failure_message(tag).is_greater_equal(f.main_time)
			assert_int(d.decal_layers).override_failure_message(tag).is_equal(1)
			assert_object(d.stack).override_failure_message(tag).is_not_null()
			if v.stack and v.stack.layers.is_empty():  # 시험 기준 변경 (12-23 덩어리 손질, 메인 확인): 사용자가 싫어한 "오래 남는 덩어리"가 이 잔향이라, 한 장이라고 적은 그림은 1초 안에 끝난다
				assert_float(BossFxFrame.end_time(d)).override_failure_message(tag).is_less(1.0)
				continue
			var last := 0.0
			for i in d.stack.layers.size():
				assert_float(d.stack.delays[i]).override_failure_message(tag).is_greater(last)
				last = d.stack.delays[i]
			assert_float(BossFxFrame.end_time(d)).override_failure_message(tag).is_between(1.4, 2.0)


## 4단계 급: 빛이 비율만큼 (상한 안), 판정 없는 그림 최소 크기도. 겹 크기는 본 반지름 비율이라 그대로 (등급 배율 한 번만, 판정 밖으로 안 번짐).
func test_tier_four_is_bigger_and_capped() -> void:
	var f := _frame()
	var fx := _fxset("kurushima_fx")
	for v in _arts(fx):
		if not v.has_decal():
			continue
		var a := f.staged(v, 3, fx.frame_ramp, fx.ground_tint)
		var b := f.staged(v, 4, fx.frame_ramp, fx.ground_tint)
		assert_float(b.glow).is_greater(a.glow)
		assert_float(b.glow).is_less_equal(f.glow_cap)
		assert_float(b.stack.sizes[0]).is_equal_approx(a.stack.sizes[0], 0.0001)
		assert_float(b.stack.sizes[0]).is_less_equal(1.0)  # 잔향이 판정 맞춤 초승달 밖으로 안 감
		assert_float(f.free_radius(b, 4)).is_greater(f.free_radius(a, 3))
		assert_object(f.staged(v, 4, fx.frame_ramp, fx.ground_tint)).is_same(b)  # 한 번 만들어 둠


func test_framed_follows_difficulty_and_skips_unframed_sets() -> void:
	var fx := _fxset("waki_fx")
	var v := fx.get_slot(SLOT.IMPACT, EnemyAttackData.Kind.CHARGE)  # 갈고리(PULL) 끝 소용돌이는 12-20 뺌
	SkillGrowthData.mode = 0
	var normal := EnemyAttackFx.framed(v, fx)
	SkillGrowthData.mode = 2
	var hell := EnemyAttackFx.framed(v, fx)
	assert_object(normal).is_not_same(hell)
	assert_float(hell.glow).is_greater(normal.glow)
	var plain := EnemyFxSet.new()
	assert_object(EnemyAttackFx.framed(v, plain)).is_same(v)


## 바닥 먹 색은 깊은 색 (빨강·금 아님, 밝지 않음).
func test_ground_tint_is_deep_not_red_or_gold() -> void:
	for n in SETS:
		var c := _fxset(n).ground_tint
		assert_float(c.v).override_failure_message(n).is_less(0.35)
		var red := c.s > 0.35 and (c.h < 25.0 / 360.0 or c.h > 335.0 / 360.0)
		var gold := c.h > 35.0 / 360.0 and c.h < 60.0 / 360.0 and c.s > 0.4
		assert_bool(red or gold).override_failure_message(n).is_false()


## 대장 열둘 모두 틀을 걸고, 어두운 색 띠는 안 씌운다 (12-23 사용자 '다 너무 시커멓지 않니': 그림을 원소색으로 물들임). 소다는 새 그림을 만드는 중이라 그대로.
func test_all_twelve_bosses_framed_without_dark_band() -> void:
	assert_int(SETS.size()).is_equal(12)
	for n in SETS:
		var fx := _fxset(n)
		assert_object(fx.frame).override_failure_message(n).is_not_null()
		if n != "tsushima_fx":
			assert_object(fx.frame_ramp).override_failure_message(n).is_null()


## 짙은 줄: 밝은 끝도 흰이 아니고, 빨강·금·짙은 보라가 없다 (사용자 12-14·12-15 색 규칙).
func test_deep_rows_heavy_not_bright() -> void:
	for p in ["res://data/vfx/ramp/army_waegun.tres", "res://data/vfx/ramp/army_north.tres", "res://data/vfx/ramp/army_garden.tres"]:
		var g := (load(p) as VfxRamp).deep
		assert_object(g).override_failure_message(p).is_not_null()
		for c: Color in g.colors:
			assert_float(c.v).override_failure_message(p).is_less(0.75)
			var red := c.s > 0.5 and c.v > 0.3 and (c.h < 25.0 / 360.0 or c.h > 335.0 / 360.0)  # 짙은 먹갈(와키)은 빨강 아님
			var gold := c.h > 35.0 / 360.0 and c.h < 60.0 / 360.0 and c.s > 0.4
			var purple := c.h > 260.0 / 360.0 and c.h < 330.0 / 360.0 and c.s > 0.3
			assert_bool(red or gold or purple).override_failure_message(p).is_false()


## 필살은 보통에서도 4단계 급, 어려움·지옥은 그대로 4 (12-16).
func test_pilsal_tier_is_four_on_every_mode() -> void:
	var f := _frame()
	for m in [-1, 0, 1, 2]:
		assert_int(f.tier(m, true)).is_equal(4)
	assert_int(f.tier(0, false)).is_equal(3)
	var fx := _fxset("galohan_fx")
	var v := fx.get_slot(SLOT.IMPACT, EnemyAttackData.Kind.SLAM)
	if v == null:
		v = _arts(fx)[0]
	SkillGrowthData.mode = 0
	var normal := EnemyAttackFx.framed(v, fx)
	var pilsal := EnemyAttackFx.framed(v, fx, f.tier(0, true))
	assert_object(pilsal).is_not_same(normal)
	assert_float(pilsal.glow).is_greater_equal(normal.glow)


## 필살 칸이나 큰 박자 사슬 안 공격만 필살.
func test_is_pilsal_rank_or_chain() -> void:
	var d := EnemyAttackData.new()
	assert_bool(EnemyAttackFx.is_pilsal(null, d)).is_false()
	d.move_rank = EnemyAttackData.MoveRank.PILSAL
	assert_bool(EnemyAttackFx.is_pilsal(null, d)).is_true()


## 필살 하늘·북·마지막 칼 흔들림 (12-16): 하늘 0.3~0.45 먹빛, 흔들림 = 영웅 4번 마지막 0.35.
func test_pilsal_sky_drum_and_shake() -> void:
	var l := BossPilsalLookData.data()
	assert_object(l.sky_art).is_not_null()
	assert_float(l.sky_max).is_between(0.3, 0.45)
	assert_float(l.sky_color.v).is_less(0.1)
	assert_str(String(l.drum)).is_not_empty()
	assert_float(PilsalCam.data().boss_trauma).is_equal_approx(0.35, 0.001)
	assert_bool(BossPilsalSky.wants(true, 0.0)).is_true()
	assert_bool(BossPilsalSky.wants(false, 0.5)).is_true()
	assert_bool(BossPilsalSky.wants(false, 0.0)).is_false()


## 검토 12-16: 하늘은 적의 부모(EnemySpawner)가 아니라 형제 Arena(바닥 층)에 — 적이 하늘 위에 그려지게.
func test_pilsal_sky_goes_on_arena_not_spawner() -> void:
	var main := auto_free(Node2D.new()) as Node2D
	var arena := Node2D.new()
	arena.name = "Arena"
	main.add_child(arena)
	var spawner := Node2D.new()
	spawner.name = "EnemySpawner"
	main.add_child(spawner)
	var e := Node2D.new()
	spawner.add_child(e)
	assert_object(BossPilsalSky.arena_for(e)).is_same(arena)
	var lone := auto_free(Node2D.new()) as Node2D
	assert_object(BossPilsalSky.arena_for(lone)).is_null()  # 바닥 층이 없으면 달지 않는다


## 검토 12-16: 걷히는 중 시작한 필살에도 북 — 새 하늘이거나 옅어지던 하늘일 때만, 차오르는 중 거듭 부름은 다시 치지 않음.
func test_pilsal_drum_on_new_or_fading_sky_only() -> void:
	assert_bool(BossPilsalSky.drums_on_rise(false, false)).is_true()
	assert_bool(BossPilsalSky.drums_on_rise(true, true)).is_true()
	assert_bool(BossPilsalSky.drums_on_rise(true, false)).is_false()


## 검토 12-16: 결과 화면으로 멈추면 하늘을 모두 걷는다 (멈춤 동안 하늘을 그대로 두므로).
func test_pilsal_sky_clear_all_frees_skies() -> void:
	var sky := BossPilsalSky.new()
	sky.data = BossPilsalLookData.data()  # 실제처럼 자료를 단다 (없으면 _process가 Nil에서 sky_max를 읽던 것, 12-17)
	add_child(sky)
	sky.add_to_group(BossPilsalSky.GROUP)
	BossPilsalSky.clear_all(get_tree())
	assert_bool(sky.is_queued_for_deletion()).is_true()
