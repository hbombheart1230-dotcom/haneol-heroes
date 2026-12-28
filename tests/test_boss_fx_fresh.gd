extends GdUnitTestSuite
## 대장 효과 새로 (메인 12-17, 빛 허용): 밝은 심 · 바닥 밝기별 빛/먹 · 빛 상한 · 예고 자리 자국. 틀 fresh가 거짓(정예·중간 틀)이면 예전 그대로.

const SETS := ["waki_fx", "kurushima_fx", "shimazu_fx", "tsushima_fx", "galohan_fx", "galdahap_fx", "murongxi_fx",
	"limanju_fx", "oshiwake_fx", "oidang_fx", "jungnim_fx", "mukpo_fx"]
const K := EnemyAttackData.Kind

var _was := true


func before_test() -> void:
	_was = BossFxFrame.data().fresh


func after_test() -> void:
	BossFxFrame.data().fresh = _was
	SkillGrowthData.mode = -1


func _fx(n: String) -> EnemyFxSet:
	return load("res://data/vfx/enemy/%s.tres" % n) as EnemyFxSet


func _art(fx: EnemyFxSet) -> SkillVfxData:
	for src: EnemyFxSet in [fx.hero, fx]:
		if src == null:
			continue
		for v: SkillVfxData in src.strike + src.impact:
			if v and v.has_decal() and v.stack == null:
				return v
	return null


## 열두 대장 모두 진영빛(빨강·금·보라 아님)과 자국 그림이 있다 — 소다(대마도)만 바닥 그을음 없음 (12-22 사용자 '아예 빼').
const NO_MARK := ["tsushima_fx"]


## 한산도 바닥 밝기 (게임 화면에서 잰 빈 바닥: 가운데 0.302, 밝은 5% 0.435). 와키의 먹잿빛은 사용자가 고른 색이라 절대 밝기 대신 바닥·몸과의 차이로 본다.
const HANSAN_FLOOR := 0.302
const HANSAN_FLOOR_BRIGHT := 0.435


func _ash_core_reads(c: Color) -> void:
	var body := (load("res://data/vfx/band/waki.tres") as BandPieceData).body
	assert_float(c.get_luminance() - body.get_luminance()).override_failure_message("와키 심이 몸에 묻힘").is_greater(0.2)
	assert_float(c.get_luminance() - HANSAN_FLOOR).override_failure_message("와키 심이 바닥에 묻힘").is_greater(0.2)
	assert_float(c.get_luminance() - HANSAN_FLOOR_BRIGHT).override_failure_message("와키 심이 밝은 널에 묻힘").is_greater(0.1)
	assert_float(c.s).is_less(0.1)  # 먹잿빛


func test_every_boss_has_core_colour_and_mark() -> void:
	for n in SETS:
		var fx := _fx(n)
		if n in NO_MARK:
			assert_object(fx.mark_art).override_failure_message(n).is_null()
		else:
			assert_object(fx.mark_art).override_failure_message(n).is_not_null()
		var c := fx.core_color
		if n == "waki_fx":
			_ash_core_reads(c)
		else:
			assert_bool(c.r > 0.75 and c.g > 0.7 and c.b > 0.4).override_failure_message(n + " 밝은 심은 밝은 색").is_true()
		assert_bool(c.r - c.b > 0.5 and c.g < 0.6).override_failure_message(n + " 빨강 아님").is_false()


## 새로: 본 그림 겹 = 밝은 심(0초) → 잔향. 밝은 심 빛은 바닥이 어두울수록 크다. 지금: 잔향 → 바닥 먹 (예전 그대로).
func test_fresh_core_then_echo_and_now_keeps_old() -> void:
	var f := BossFxFrame.data()
	var dark := _fx("murongxi_fx")
	var bright := _fx("mukpo_fx")
	f.fresh = true
	var vd := EnemyAttackFx.framed(_art(dark), dark, 3)
	var vb := EnemyAttackFx.framed(_art(bright), bright, 3)
	assert_float(vd.stack.delays[0]).is_equal(0.0)
	assert_float(vd.stack.layers[0].decal_time).is_equal_approx(f.core_time, 0.001)
	assert_float(vd.stack.layers[0].glow).is_greater(vb.stack.layers[0].glow)
	assert_object(vd.stack.layers[0].glow_color).is_equal(dark.core_color)
	f.fresh = false
	var old := EnemyAttackFx.framed(_art(dark), dark, 3)
	assert_int(old.stack.layers.size()).is_equal(2)
	assert_float(old.stack.layers[1].ground_time).is_equal_approx(f.ground_time, 0.001)
	assert_object(f.mark_vfx(dark)).is_null()
	assert_float(old.glow).is_less_equal(f.glow_cap)


## 빛 상한: 새로 0.35, 어두운 바닥 4단계 급 0.6, 지금 0.25. 어두운 바닥 새로는 frame_ramp 대신 lit_ramp(비면 그림 제 색).
func test_glow_cap_and_ramp_by_ground() -> void:
	var f := BossFxFrame.data()
	var dark := _fx("murongxi_fx")
	var bright := _fx("galohan_fx")
	f.fresh = true
	assert_float(f.cap_for(3, bright)).is_equal_approx(f.fresh_glow_cap, 0.001)
	assert_float(f.cap_for(4, dark)).is_equal_approx(f.fresh_glow_cap_dark, 0.001)
	assert_float(f.cap_for(4, bright)).is_equal_approx(f.fresh_glow_cap, 0.001)
	var v := _art(dark)
	assert_object(EnemyAttackFx.framed(v, dark, 3).ramp).is_same(v.ramp)  # 모용희: 띠 없이 얼음 제 색
	var vb := _art(bright)
	assert_object(EnemyAttackFx.framed(vb, bright, 3).ramp).is_same(vb.ramp if vb.ramp else bright.frame_ramp)
	var w := _fx("waki_fx")
	var plain := SkillVfxData.new()
	plain.decal = dark.mark_art
	assert_object(EnemyAttackFx.framed(plain, w, 3).ramp).is_same(w.lit_ramp)  # 와키: 보라 그림 제 색 대신 lit_ramp (보라 = 사임당 몫)
	f.fresh = false
	assert_float(f.cap_for(4, dark)).is_equal_approx(f.glow_cap, 0.001)


## 예고 자리 자국: 내려찍기 = 예고 자리, 충격파 = 몸, 부채꼴 = 부채꼴 가운데, 직선 = 길 따라 (≤6장).
func test_mark_spots_follow_the_telegraph() -> void:
	var d := EnemyAttackData.new()
	d.kind = K.SLAM
	d.radius = 150.0
	var o := Vector2(0, 0)
	var t := Vector2(0, 300)
	assert_object(EnemyAttackFx.mark_spots(d, o, t, Vector2.DOWN)[0]["pos"]).is_equal(t)
	d.kind = K.SHOCKWAVE
	assert_object(EnemyAttackFx.mark_spots(d, o, t, Vector2.DOWN)[0]["pos"]).is_equal(o)
	d.kind = K.CONE
	d.radius = 200.0
	assert_object(EnemyAttackFx.mark_spots(d, o, t, Vector2.DOWN)[0]["pos"]).is_equal(Vector2(0, 100))
	d.kind = K.CHARGE
	d.length = 900.0
	d.width = 60.0
	var line := EnemyAttackFx.mark_spots(d, o, t, Vector2.RIGHT)
	assert_int(line.size()).is_equal(EnemyAttackFx.MARK_LINE_MAX)
	assert_float(float(line[-1]["pos"].x)).is_less(900.0)
	for w in [60.0, 90.0, 110.0]:  # 띠 자국 지름 = 맞는 폭의 1.0~1.1배 (12-22: 1.7배로 넘치던 것)
		d.width = w
		for s: Dictionary in EnemyAttackFx.mark_spots(d, o, t, Vector2.RIGHT):
			assert_float(float(s["r"]) * 2.0 * BossFxFrame.data().mark_k / w).is_between(1.0, 1.1)
	d.kind = K.SLAM
	d.radius = 0.0
	assert_array(EnemyAttackFx.mark_spots(d, o, t, Vector2.DOWN)).is_empty()


## 자국 자료: 벌 그림을 제 색 그대로, 틀 시간·진하기.
func test_mark_vfx_from_set() -> void:
	var f := BossFxFrame.data()
	f.fresh = true
	var fx := _fx("murongxi_fx")
	var m := f.mark_vfx(fx)
	assert_object(m.ground_art).is_same(fx.mark_art)
	assert_float(m.ground_time).is_equal_approx(f.mark_time, 0.001)
	assert_float(m.ground_color.a).is_equal_approx(f.mark_alpha, 0.001)
	assert_object(f.mark_vfx(fx)).is_same(m)


## 몸↔바닥 잇는 겹 (메인 12-17 5점 잣대 ③): 자국에서 위로 튀었다 떨어지는 붓 조각 — 어두운 바닥은 밝은 진영빛, 밝은 바닥은 먹.
func test_link_debris_rises_and_falls() -> void:
	var f := BossFxFrame.data()
	f.fresh = true
	var dark := _fx("murongxi_fx")
	var l := f.link_vfx(dark)
	assert_int(l.count).is_greater(0)
	assert_int(l.aim).is_equal(SkillVfxData.Aim.UP)
	assert_float(l.gravity).is_greater(0.0)
	assert_bool(l.part_art.is_empty()).is_false()
	assert_float(l.color.v).is_greater(0.8)
	assert_float(f.link_vfx(_fx("mukpo_fx")).color.v).is_less(0.3)
	f.fresh = false
	assert_object(f.link_vfx(dark)).is_null()


## 이름에 맞는 그림 바꿔 끼우기 (새로만): 오시와케 징 울림 = 땅 그림 → 징 울림 고리, 모용희 뒤 눈보라 고리 = 눈보라 그림.
func test_fresh_swap_name_matching_art() -> void:
	var f := BossFxFrame.data()
	var osh := _fx("oshiwake_fx")
	var ripple := load("res://data/vfx/enemy/oshiwake_ripple.tres") as SkillVfxData
	f.fresh = true
	assert_str(osh.swapped(ripple).resource_name).is_equal("oshiwake gong ring")
	var d := EnemyAttackData.new()
	d.kind = K.SHOCKWAVE
	d.strike_vfx = ripple
	assert_object(EnemyAttackFx.pick(d, osh, EnemyFxSet.Slot.STRIKE)).is_not_same(ripple)
	var mur := _fx("murongxi_fx")
	var follow := EnemyAttackData.new()
	follow.kind = K.SHOCKWAVE
	assert_str(EnemyAttackFx.pick(follow, mur, EnemyFxSet.Slot.IMPACT).resource_name).is_equal("murongxi snow ring")
	# 구루시마 화포: 영웅급 벌(hero)의 제 그림(V_scorch)도 바뀐다 — 포탄 구덩이 터짐
	var kur := _fx("kurushima_fx")
	var scorch: SkillVfxData = kur.hero.fresh_swap.keys()[0]
	assert_str(kur.swapped(scorch).resource_name).is_equal("kurushima cannon blast")
	f.fresh = false
	assert_object(osh.swapped(ripple)).is_same(ripple)
	assert_object(kur.swapped(scorch)).is_same(scorch)


func test_hollow_ring_keeps_body_inside_clear() -> void:
	var ink := BossInk.data()
	var body := PackedVector3Array([Vector3(0, 0, 40)])
	var t := ink.body_clear_time + ink.body_clear_fade + 0.1
	assert_float(BossClearView.body_alpha(Vector2.ZERO, 460.0, t, body, ink)).is_less(1.0)
	assert_float(BossClearView.body_alpha(Vector2.ZERO, 460.0, t, body, ink, 0.18)).is_equal(1.0)  # 몸이 빈 가운데 안
	var feet := PackedVector3Array([Vector3(0, 0, 60)])
	var tf := ink.foot_clear_time + ink.foot_clear_fade + 0.1
	assert_float(BossClearView.decal_alpha(Vector2.ZERO, 460.0, tf, feet, ink, 0.18)).is_equal(1.0)
	assert_float(BossClearView.decal_alpha(Vector2.ZERO, 460.0, tf, feet, ink)).is_less(1.0)


## 금빛은 무력화·기꺾 몫 (메인 12-17): 새로의 심·조각·바꿔 끼운 그림 빛은 BossFxFrame.is_gold 밖 — 틀의 glow_tint가 못 덮는 자리라 데이터로 지킨다.
func test_fresh_colours_are_not_gold() -> void:
	for n in ["murongxi_fx", "shimazu_fx", "kurushima_fx", "jungnim_fx", "waki_fx", "oidang_fx", "oshiwake_fx",
			"galdahap_fx", "galohan_fx", "mukpo_fx", "limanju_fx", "tsushima_fx"]:
		var fx := _fx(n)
		assert_bool(BossFxFrame.is_gold(fx.core_color)).override_failure_message("%s core gold" % n).is_false()
		assert_bool(BossFxFrame.is_gold(fx.link_color)).override_failure_message("%s link gold" % n).is_false()
		for v in fx.fresh_swap.values() + (fx.hero.fresh_swap.values() if fx.hero else []):
			# 본 그림 빛 색은 staged()가 심 색(core_color)으로 덮는다 — 겹 그림은 그대로 그려지니 빛이 있는 겹만 본다
			for l in (Array(v.stack.layers) if v.stack else []):
				if l.glow <= 0.0:
					continue
				assert_bool(BossFxFrame.is_gold(l.glow_color)).override_failure_message("%s swap %s gold" % [n, v.resource_name]).is_false()
