extends GdUnitTestSuite
## 사임당 장 대장 원소 (12-21): 오이당 이끼 · 죽림공 낙엽 · 묵포공 벌떼. 그림은 그대로 두고 (모양·색·크기·시간 같음)
## 나타나는 방식만 붓 결(paint_*)로, 원소 획은 더하기만. 스위치 지금이면 아무것도 바뀌지 않는다.

const SETS := {
	"oidang": "moss",
	"jungnim": "leaves",
	"mukpo": "bees",
}
## 남기는 그림: 결이 있어야 하는 그림 (벌 경로, 하위 자원 이름 또는 "" = 파일 자체).
const KEPT := [
	["res://data/vfx/enemy/oidang_hero_fx.tres", "strike", 3],
	["res://data/vfx/enemy/oidang_hero_fx.tres", "impact", 0],
	["res://data/vfx/enemy/oidang_flood.tres", "", 0],
	["res://data/vfx/enemy/oidang_phase.tres", "", 0],
	["res://data/vfx/enemy/jungnim_hero_fx.tres", "strike", 3],
	["res://data/vfx/enemy/jungnim_reap.tres", "", 0],
	["res://data/vfx/enemy/mukpo_hero_fx.tres", "strike", 3],
	["res://data/vfx/enemy/mukpo_hero_fx.tres", "impact", 0],
	["res://data/vfx/enemy/mukpo_acorn.tres", "", 0],
	["res://data/vfx/enemy/mukpo_fold.tres", "", 0],
]


func after_test() -> void:
	EnemyFxSet.stage_now = null


func _fx(boss: String) -> EnemyFxSet:
	return load("res://data/vfx/enemy/%s_fx.tres" % boss) as EnemyFxSet


func _kept(row: Array) -> SkillVfxData:
	var r := load(row[0])
	if row[1] == "":
		return r as SkillVfxData
	return ((r as EnemyFxSet).get(row[1]) as Array)[row[2]] as SkillVfxData


func test_sets() -> void:
	for boss in SETS:
		var e := _fx(boss).element
		assert_object(e).override_failure_message(boss).is_not_null()
		assert_str(String(e.element)).is_equal(SETS[boss])
		assert_object(e.gather).is_not_null()
		# 그림은 그대로: 부채꼴·둘레 획(그림을 갈아 끼움)·갈아 끼우기 없음
		assert_object(e.cone).is_null()
		if boss == "oidang":  # 배 튕기기만 둘레 이끼 획 (33): 그림이 없던 공격이라 갈아 끼운 것이 없다, 몸 아래로
			assert_bool(e.ring != null and e.ring.ring_under and e.ring_moves == PackedStringArray(["draw_belly_bump"])).is_true()
		else:
			assert_object(e.ring).is_null()
		assert_object(e.cone_art).is_null()
		assert_object(e.ring_art).is_null()
		# 새 그림 (12-21 enemy_art_rules): 갈아 끼우는 본은 모두 제 그림과 결이 있다 (그림 없는 본 = 결만)
		for k in e.art_swap:
			var v: SkillVfxData = e.art_swap[k]
			assert_object(v).override_failure_message("%s %s" % [boss, k]).is_not_null()
			if not v.whole_fade:  # 통째 사라짐 그림(묵포공 벌 할퀴기·접기 12-22)은 곧은 칠함 앞끝 없이 그림째 나옴
				assert_float(v.paint_sweep).is_greater(0.0)


## 오이당 새 이끼 그림 (12-21): 획 몸·침 터짐·착지 고리가 이끼 그림으로, 스위치 지금이면 원래 그림.
func test_oidang_moss_art() -> void:
	var e := _fx("oidang").element
	assert_str(e.slam.body_tex.resource_path).contains("oidang/moss/")
	var spit := load("res://assets/vfx/enemy/oidang_hero/spit.png") as Texture2D
	var v := SkillVfxData.new()
	v.decal = spit
	assert_str(e.swap_art(v).decal.resource_path).contains("moss_burst")
	var land := load("res://data/vfx/enemy/oidang_land_mud.tres") as SkillVfxData
	assert_str(BossElementFx.swap_any(_fx("oidang"), land).decal.resource_path).contains("moss_land")


## 등급: 보통(3단) ≤ 어려움·지옥(4단), 획 수·가루 수로만.
func test_tiers() -> void:
	for boss in SETS:
		var e := _fx(boss).element
		for s in [e.gather, e.pull, e.slam]:
			if s == null:
				continue
			assert_int(s.strokes_by_tier[4]).is_greater_equal(s.strokes_by_tier[3])
			assert_int(s.strokes_by_tier[4] + s.dust_by_tier[4]).is_greater(s.strokes_by_tier[3] + s.dust_by_tier[3])
			assert_float(s.draw_on).is_less_equal(0.24)  # 사임당 0.24 (당기기 0.2: 끝 → 몸이 먼저 닿게, 구루시마와 같음)


## 남기는 그림은 결이 있고 스위치 새로면 붓으로 들인다. 크기·시간은 그대로 (지금 값).
func test_kept_art_drawn_on() -> void:
	for row in KEPT:
		var v := _kept(row)
		assert_object(v).override_failure_message(str(row)).is_not_null()
		assert_float(v.paint_sweep).override_failure_message(str(row)).is_greater(0.0)
	var v := _kept(KEPT[0])
	var size := v.decal_size
	var time := v.decal_time
	assert_object(BossBrush.adopt(v, _fx("oidang"))).is_same(v)
	assert_bool(BossBrush.sweeps(v)).is_true()
	assert_float(v.decal_size).is_equal(size)
	assert_float(v.decal_time).is_equal(time)


## 예고 칸: 원소 예고 기운이 걸릴 빈 자리 (이 장 대장은 예고 그림이 없었다) — 지금이면 아무것도 그리지 않는다.
func test_quiet_windup() -> void:
	for boss in SETS:
		var fx := _fx(boss)
		assert_int(fx.windup.size()).is_equal(7)
		for v: SkillVfxData in fx.windup:
			assert_int(v.count).is_equal(0)
			assert_int(v.gather_count).is_equal(0)
			assert_int(v.piece_count).is_equal(0)
			assert_bool(v.gold_ring).is_false()
			assert_object(v.decal).is_null()
			assert_object(v.strip).is_null()
			assert_object(v.ground_art).is_null()
			assert_object(v.stack).is_null()


## 색: 원소 획·가루 물들임에 보라·빨강·맑은 풀빛(사임당 초충도)이 없다 — 탁한 녹·갈·호박 (채도 낮음).
func test_palette() -> void:
	for boss in SETS:
		var e := _fx(boss).element
		for s in [e.gather, e.pull, e.slam]:
			if s == null:
				continue
			for c: Color in [s.tint, s.dust_tint]:
				assert_float(c.s).override_failure_message("%s %s" % [boss, c]).is_less(0.65)
				var purple: bool = c.s > 0.12 and c.h > 0.7 and c.h < 0.95
				var red: bool = c.s > 0.12 and (c.h < 0.04 or c.h >= 0.95)
				assert_bool(purple or red).override_failure_message("%s %s" % [boss, c]).is_false()


## 무대 원소 (12-21 나안): 세 장 무대가 제 대장 원소를 갖고, 공용 정예·중장 벌은 그것을 빌린다.
func test_stage_element_borrowed() -> void:
	var pairs := {"chochungdo": &"moss", "chochungdo2_garden": &"leaves", "mukpodo_garden": &"bees"}
	for id: String in pairs:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		assert_object(st.element).is_not_null()
		assert_str(String(st.element.element)).is_equal(String(pairs[id]))
		EnemyFxSet.stage_now = st.element
		for p in ["res://data/vfx/enemy/garden_fx.tres", "res://data/vfx/enemy/garden_mid_fx.tres"]:
			var fx := load(p) as EnemyFxSet
			assert_bool(fx.stage_element).is_true()
			assert_object(fx.element_set()).is_same(st.element)
	EnemyFxSet.stage_now = null


## 착지 그림 (오이당 뛰어 찍기·깡충 쿵): 붓 결이 있어 BossBrush.adopt로 그어진다.
func test_landing_drawn_on() -> void:
	for p in ["res://data/vfx/enemy/oidang_land_mud.tres", "res://data/vfx/enemy/oidang_hop_thud.tres"]:
		var v := load(p) as SkillVfxData
		assert_float(v.paint_sweep).is_greater(0.0)
		assert_bool(v.paint_out).is_true()


## 죽림공 새 낙엽 그림 (12-21): 획 몸·잎 가루·낫 고리가 낙엽 그림으로.
func test_jungnim_leaf_art() -> void:
	var e := _fx("jungnim").element
	assert_str(e.gather.body_tex.resource_path).contains("jungnim/leaves/")
	assert_str(e.gather.dust_tex.resource_path).contains("leaf_dust")
	var v := SkillVfxData.new()
	v.decal = load("res://assets/vfx/enemy/jungnim_hero/reap.png") as Texture2D
	assert_str(e.swap_art(v).decal.resource_path).contains("leaf_reap")


## 묵포공 새 벌떼 그림 (12-21): 획 몸·붓 점 가루·할퀴기·터짐이 벌떼 그림으로.
func test_mukpo_bee_art() -> void:
	var e := _fx("mukpo").element
	assert_str(e.gather.body_tex.resource_path).contains("mukpo/bees/")
	assert_str(e.gather.dust_tex.resource_path).contains("bee_dust")
	for pair in [["claw.png", "bee_claw"], ["burst.png", "bee_burst"]]:
		var v := SkillVfxData.new()
		v.decal = load("res://assets/vfx/enemy/mukpo_hero/" + pair[0]) as Texture2D
		assert_str(e.swap_art(v).decal.resource_path).contains(pair[1])


## 정예·중장 (12-22): 무대 원소가 정원 아틀라스 조각(초승달·터짐·띠·착지 기운)을 제 원소 그림으로 바꾼다 — 크기·시간은 그대로.
func test_troop_garden_art_swapped() -> void:
	var dirs := {"chochungdo": "oidang/moss/", "chochungdo2_garden": "jungnim/leaves/", "mukpodo_garden": "mukpo/bees/"}
	var fx := load("res://data/vfx/enemy/garden_fx.tres") as EnemyFxSet
	var cuts: Array[SkillVfxData] = [fx.strike[3], fx.impact[0], fx.strike[4], fx.landing]
	for id: String in dirs:
		var el := (load("res://data/stages/%s.tres" % id) as StageTheme).element
		for v in cuts:
			var w := el.swap_art(v)
			var t: Texture2D = w.decal if w.decal else w.strip
			assert_str(t.resource_path).override_failure_message("%s %s" % [id, v.get_scene_unique_id()]).contains(dirs[id])
			assert_float(w.decal_size).is_equal(v.decal_size)
			assert_float(w.decal_time).is_equal(v.decal_time)


## 정예·중장 공용 기술 그림 (12-22): 무대 원소를 빌리는 벌은 원소 색 띠·시간 배율, 무대 원소 없음·대장 벌은 그대로.
func test_troop_move_art_takes_element_ramp() -> void:
	var st := load("res://data/stages/chochungdo.tres") as StageTheme
	var mid := load("res://data/vfx/enemy/garden_mid_fx.tres") as EnemyFxSet
	var d := EnemyAttackData.new()  # 쌍낫 낫 베기와 같은 서랍 (칼2)
	d.kind = EnemyAttackData.Kind.CONE
	d.move_tag = &"칼2"
	EnemyFxSet.stage_now = st.element
	EnemyAttackFx._tinted.clear()
	var base := MoveVfxTable.data().vfx(d.move_tag)
	var v := EnemyAttackFx.move_pick(d, mid, EnemyAttackFx.move_slot(d))
	assert_object(v.ramp).is_same(st.element.move_ramp)
	assert_float(v.decal_time).is_equal(base.decal_time)  # 색만 — 시간은 틀 뒤 BorrowedMoveLook.timed
	var fr := BossFxFrame.tier_frame(2)
	var sv := EnemyAttackFx.framed(v, mid, 2, fr)
	assert_float(BorrowedMoveLook.timed(mid, d, sv).decal_time).is_equal_approx(sv.decal_time * st.element.move_time_k(d.move_tag), 0.0001)
	assert_object(BorrowedMoveLook.move_ramp(_fx("oidang"))).is_same(_fx("oidang").move_ramp)  # 대장 벌은 제 원소: 빌리기 아님
	EnemyFxSet.stage_now = null  # 무대 원소 없음 = 군대 색 그대로 (12-22 스위치 없앰)
	EnemyAttackFx._tinted.clear()
	assert_object(EnemyAttackFx.move_pick(d, mid, EnemyAttackFx.move_slot(d)).ramp).is_same(mid.move_ramp)
	EnemyAttackFx._tinted.clear()


## 원소 색 띠: 원소 칸(군대 칸 뒤)이고 빨강·금으로 읽히는 색 없음 (따뜻한 색은 채도 0.3 아래).
func test_element_ramps_rows_and_colours() -> void:
	for n in ["moss", "leaves", "bees"]:
		var r := load("res://data/vfx/ramp/element_%s.tres" % n) as VfxRamp
		assert_bool(VfxRamp.ALL.has(r.resource_path)).is_true()
		assert_int(r.slot).is_greater_equal(VfxRamp.ARMY_SLOT + 3)
		for c in r.gradient.colors:
			var warm := c.s > 0.3 and c.v > 0.25 and (c.h < 70.0 / 360.0 or c.h > 335.0 / 360.0)
			assert_bool(warm).override_failure_message("%s %s" % [n, c]).is_false()


## 오이당 앞발 (30): 풀 터짐 대신 손가락 셋이 긁고 간 나란한 줄. 줄은 모두 판정 원 안 (양 끝 귀퉁이만 8% 안), 튀는 자리도 원 안.
func test_oidang_paw_is_three_mud_lines() -> void:
	var look := _fx("oidang").hits.get("앞발 후려치기") as ElementStrokeData
	assert_object(look).is_not_null()
	assert_object(_fx("oidang").hits.get("앞발 후려치기+")).is_instanceof(BossHitData)
	assert_int(look.strokes_by_tier[0]).is_equal(1)
	assert_int(look.dust_by_tier[0]).is_equal(0)
	var r := 130.0
	assert_int(PawSwipeFx.DEGS.size()).is_equal(3)
	for n in 3:
		var mid := Vector2.RIGHT * r * (PawSwipeFx.BACK + PawSwipeFx.GAP * n)  # 판정 원 가운데 (겨눈 쪽 = x축)
		var w := look.width_px * PawSwipeFx.W[n]
		var thin := w * PawSwipeFx.FILL  # 보이는 굵기
		assert_float(thin).is_less(r * PawSwipeFx.GAP)  # 줄 사이가 붙지 않는다
		for i in 21:
			var way := Vector2.from_angle(deg_to_rad(lerpf(-0.5, 0.5, i / 20.0) * PawSwipeFx.DEGS[n]))
			for out: float in [r * PawSwipeFx.OUT - (w - thin) * 0.5, r * PawSwipeFx.OUT - (w + thin) * 0.5]:
				assert_float((way * out).distance_to(mid)).is_less_equal(r * 1.08)
	for deg in [-PawSwipeFx.DEGS[2] * 0.5, 0.0, PawSwipeFx.DEGS[2] * 0.5]:  # 4단계 덧줄도 원 안
		var thick := look.width_px * PawSwipeFx.MORE.y * FxWeightData.data().line_k(4)
		var ink := Vector2.from_angle(deg_to_rad(deg)) * (r * PawSwipeFx.OUT - thick * (0.5 - PawSwipeFx.FILL * 0.5))
		assert_float((ink - Vector2.RIGHT * r * PawSwipeFx.back(3)).length()).is_less_equal(r * 1.08)
	assert_float(_paw_cover(look, r)).is_between(0.65, 0.85)  # 보이는 줄이 원의 4분의 3쯤 (37)
	assert_float(PawSwipeFx.OUT - PawSwipeFx.BACK - PawSwipeFx.GAP - look.width_px * 0.5 / r).is_between(-0.1, 0.1)  # 가운데 줄 = 원 한가운데
	assert_float(PawSwipeFx.head(Vector2.ZERO, Vector2.DOWN, r, 1.0).length()).is_less(r * 0.7)


## 판정 원에서 보이는 줄이 덮는 몫 (겨눈 쪽 = x축). 등급 굵기까지 센다.
func _paw_cover(look: ElementStrokeData, r: float) -> float:
	var inside := 0
	var hit := 0
	for ix in range(-20, 21):
		for iy in range(-20, 21):
			var at := Vector2(ix, iy) * r / 20.0
			if at.length() > r:
				continue
			inside += 1
			for n in 3:
				var way := at + Vector2.RIGHT * r * (PawSwipeFx.BACK + PawSwipeFx.GAP * n)
				var w := look.width_px * PawSwipeFx.W[n]
				if absf(rad_to_deg(way.angle())) <= PawSwipeFx.DEGS[n] * 0.5 and absf(way.length() - (r * PawSwipeFx.OUT - w * 0.5)) <= w * PawSwipeFx.FILL * 0.5 * 1.15:
					hit += 1
					break
	return float(hit) / inside


## 획은 대장의 자식이어도 전장 좌표에 머문다 (다음 손이 미끄러져 갈 때 끌려가지 않게).
func test_under_body_stays_put() -> void:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load("res://data/enemies/waegun_soldier.tres") as EnemyData
	add_child(e)
	e.set_physics_process(false)
	e.position = Vector2(300, 80)
	e.modulate = Color(0.5, 0.5, 0.5, 1.0)
	var n := UnderBody.of(e)
	assert_object(UnderBody.of(e)).is_same(n)
	assert_int(n.get_index()).is_equal(0)
	e.position = Vector2(500, 90)
	n._process(0.0)
	assert_vector(n.global_position).is_equal_approx(Vector2.ZERO, Vector2(0.01, 0.01))
	assert_float(n.modulate.r * e.modulate.r).is_equal_approx(1.0, 0.001)


func _boss(path: String) -> Enemy:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load(path) as EnemyData
	add_child(e)
	e.set_physics_process(false)
	return e


## 진짜 치는 길(BossHitFx.strike)로: 줄 셋이 대장 자식 칸(UnderBody)에, 왼손과 오른손은 서로 반대로. 튀는 덩이는 줄보다 위.
func test_paw_strike_draws_three_lines_from_the_hand_side() -> void:
	var was := Feedback.instance
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	add_child(fb)
	Feedback.instance = fb
	var e := _boss("res://data/enemies/cc_frog.tres")
	var paw: EnemyAttackData = null
	for a: EnemyAttackData in e.data.patterns:
		if a and a.move_name == "앞발 후려치기":
			paw = a
	assert_object(paw).is_not_null()
	var sides: Array[float] = []
	for a: EnemyAttackData in [paw, paw.follow_up]:
		e.attack.data = a
		e.attack.target_point = Vector2(0, 260)
		for c in UnderBody.of(e).get_children():
			c.free()
		assert_bool(BossHitFx.strike(e, a, e.data.attack_fx)).is_true()
		var lines := UnderBody.of(e).get_children().filter(func(c: Node) -> bool: return c is ElementStrokeFx)
		assert_int(lines.size()).is_equal(3)
		assert_bool(lines.all(func(c: Node2D) -> bool: return c.z_as_relative and c.z_index == 0)).is_true()  # 그늘 위
		sides.append((lines[0] as ElementStrokeFx).side)
		assert_float(sides[-1]).is_equal(signf(a.track.side_px))
	assert_float(sides[0] * sides[1]).is_equal(-1.0)
	var clods := BossHitFx.play(e.data.attack_fx.hits["앞발 후려치기+"], Vector2(0, 260), 70.0, 0.0, e)
	UnderBody.above(e, clods)
	assert_int(clods.get_index()).is_equal(UnderBody.of(e).get_index() + 1)
	Feedback.instance = was


## 묵포공이 솟아 내려치면 검은 금이 없고 (먹이 대신), 예고가 끊겨 나타나면 금이 남는다. 제 그림이 없는 땅굴 적은 늘 금.
func test_vine_landing_leaves_no_black_cracks() -> void:
	var count := func() -> int: return get_children().filter(func(c: Node) -> bool: return c is CrackMark).size()
	var hide: EnemyAttackData = (load("res://data/enemies/mukpodo_squirrel.tres") as EnemyData).boss_feel.big_beat.attack
	assert_str(BossElementFx.move_id(hide)).is_equal("beat_hide")
	for row: Array in [["res://data/enemies/mukpodo_squirrel.tres", true, false], ["res://data/enemies/mukpodo_squirrel.tres", false, true], ["res://data/enemies/waegun_soldier.tres", true, true]]:
		var e := _boss(row[0])
		e.attack.data = hide
		EnemyLeap.start(e)
		var s := EnemyLeap.of(e)
		assert_object(s).is_not_null()
		var before: int = count.call()
		s._restore(row[1])
		assert_bool(int(count.call()) > before).override_failure_message(str(row)).is_equal(row[2])
	EnemyLeap.live = 0


## 앞발 뒤 바로 뛰어도 진흙 줄은 숨지 않고 마저 마른다.
func test_mud_lines_survive_the_next_leap() -> void:
	var e := _boss("res://data/enemies/cc_frog.tres")
	var under := UnderBody.of(e)
	var leap := EnemyAttackData.new()
	leap.leap = true
	e.attack.data = leap
	EnemyLeap.start(e)
	assert_bool(under.visible).is_true()
	EnemyLeap.of(e)._restore()
	EnemyLeap.live = 0


## 오이당은 예고 때 초록 끈을 안 긋는다 (30) — 이끼를 빌리는 정예·중장은 그대로.
func test_oidang_windup_is_quiet() -> void:
	assert_bool(_fx("oidang").element.quiet_windup).is_true()
	assert_object(_fx("oidang").element.gather).is_not_null()
	for boss in ["jungnim", "mukpo"]:
		assert_bool(_fx(boss).element.quiet_windup).is_false()
	assert_bool(BossElementFx.gather(null, _fx("oidang"), 0, 1.0)).is_true()  # 획 없이 바로 끝
	var elite := load("res://data/vfx/enemy/garden_fx.tres") as EnemyFxSet  # 이끼를 빌리는 쪽은 제 원소가 비어 있어 이 스위치에 안 걸린다
	assert_object(elite.element).is_null()


## 이만주 필살의 사냥개는 다음 칸이 걸린 뒤에 세워진다 (fold_head): 얼음은 그 칸의 이름으로 찾아야 뜬다 (33 검토).
func test_limanju_finisher_hounds_find_their_ice() -> void:
	var d := load("res://data/enemies/four_garrisons_chief.tres") as EnemyData
	var beat := d.boss_feel.big_beat
	assert_bool(beat.fold_head).is_true()
	assert_object(beat.attack.spawn_on_strike).is_not_null()
	assert_object(BossHitFx.found(d.attack_fx, BossElementFx.move_id(beat.start_attack()) + BossPresence.PLANT)).is_not_null()
	for move in [BossElementFx.move_id(beat.start_attack()), "draw_hounds_slam"]:  # 발밑의 푸른 서리판
		var plate := BossHitFx.found(d.attack_fx, move + BossPresence.ICE) as RoadFxData
		assert_object(plate).is_not_null()
		assert_bool(plate.disc).is_true()
		assert_float(plate.solid).is_greater(0.5)
