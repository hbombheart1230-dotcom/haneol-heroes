extends GdUnitTestSuite
## 구루시마 영웅급 기술 4개 (12-14, 바닷물빛 Color(0.11, 0.53, 0.56) 먹 무게): ① 뱃칼 베기 물살 초승달 ② 화포 한 방 포탄 터짐
## 간판 뱃전 갈고리 쇠사슬 · 필살 물때 포격 물기둥. 겉모습만 (판정·시간·피해 그대로). 보라 혼불 없음.

const BOSS := "res://data/enemies/myeongnyang_kurushima.tres"
const POOL := "res://data/enemies/draw/kurushima_pool.tres"
const SET := "res://data/vfx/enemy/kurushima_fx.tres"
const HERO_CANNON := "res://data/vfx/enemy/kurushima_hero_cannon.tres"
const SEA := Color(0.11, 0.53, 0.56, 1)
const KIND := EnemyAttackData.Kind
const SLOT := EnemyFxSet.Slot


func _vfx_of(fx: EnemyFxSet) -> Array:
	var out: Array = []
	for arr in [fx.windup, fx.strike, fx.impact]:
		for v: SkillVfxData in arr:
			if v != null and not out.has(v):
				out.append(v)
	return out


## 기술 4개마다 영웅급 칸이 있다: 부채꼴(①)·끌기(간판) 휘두름, 내려찍기(②·필살) 맞닿음, 모든 꼴 예고는 0.18초 고리만.
func test_hero_slots_for_four_skills() -> void:
	var fx := load(SET) as EnemyFxSet
	var h := fx.hero
	assert_object(h.get_slot(SLOT.STRIKE, KIND.CONE)).is_not_null()
	assert_object(h.get_slot(SLOT.STRIKE, KIND.PULL)).is_not_null()
	assert_object(h.get_slot(SLOT.IMPACT, KIND.PULL)).is_not_null()
	assert_object(h.get_slot(SLOT.IMPACT, KIND.SLAM)).is_not_null()
	for k in KIND.values():
		var w := h.get_slot(SLOT.WINDUP, k)
		assert_object(w).is_not_null()
		assert_float(w.decal_time).is_less_equal(0.2)
		assert_bool(w.gold_ring).is_false()
	var cone := h.get_slot(SLOT.STRIKE, KIND.CONE)
	assert_float(cone.decal_time).is_between(0.4, 0.9)
	assert_int(cone.piece_count).is_between(0, 8)
	assert_int(cone.count).is_less_equal(4)


## 바닷물빛 (청록), 빛 번짐은 아껴 씀 (≤0.3, 사용자 12-14 "묵직하게"), 보라·빨강·금 없음.
func test_sea_colour_and_light_glow() -> void:
	var fx := load(SET) as EnemyFxSet
	var all := _vfx_of(fx.hero)
	all.append(fx.hero_mark)
	all.append(load(HERO_CANNON))
	for v: SkillVfxData in all:
		assert_float(v.glow).is_less_equal(0.3)
		if v.glow > 0.0:
			assert_bool(v.glow_color.is_equal_approx(SEA)).override_failure_message(str(v.glow_color)).is_true()
		assert_bool(v.gold_ring).is_false()
		for c: Color in [v.color, v.glow_color]:
			var purple := c.b > c.g + 0.2 and c.r > c.g + 0.2
			var redish := c.r > 0.6 and c.g < 0.35 and c.b < 0.35
			assert_bool(purple or redish).override_failure_message(str(c)).is_false()


## ② 화포 한 방·화포 네 발은 영웅급에서 포탄 터짐, 필살 물때 포격 표시는 물기둥 (벌의 hero_mark).
## 필살 Beat_tide_marks에는 hero_top_vfx를 일부러 비워 둔다 — 그래서 벌의 hero_mark(물기둥)를 쓴다.
func test_cannon_and_tide_marks_differ_at_hero_grade() -> void:
	var boss := load(BOSS) as EnemyData
	var fx := boss.attack_fx
	var cannon: EnemyAttackData = null
	for p in boss.patterns:
		if p and p.resource_name == "cannon":
			cannon = p
	var beat := boss.boss_feel.big_beat.attack
	var keep := fx.grade
	fx.grade = EnemyFxSet.Grade.HERO
	assert_object(fx.mark_vfx(cannon.marks.top_vfx, cannon.marks.hero_top_vfx)).is_same(load(HERO_CANNON))
	assert_object(fx.mark_vfx(beat.marks.top_vfx, beat.marks.hero_top_vfx)).is_same(fx.hero_mark)
	var three := false
	for s: EnemyAttackData in (load(POOL) as BossDrawPool).skills:
		if s.draw_name == "화포 네 발":
			three = true
			assert_object(fx.mark_vfx(s.marks.top_vfx, s.marks.hero_top_vfx)).is_same(load(HERO_CANNON))
	assert_bool(three).is_true()
	fx.grade = EnemyFxSet.Grade.STRONG  # 다른 단계는 표시 제 그림
	assert_object(fx.mark_vfx(cannon.marks.top_vfx, cannon.marks.hero_top_vfx)).is_same(cannon.marks.top_vfx)
	fx.grade = keep


## 영웅 자리에서 터지는 포탄 터짐·물기둥은 가운데가 비어 영웅을 덮지 않는다.
func test_bursts_on_hero_have_hollow_centre() -> void:
	for path in ["res://assets/vfx/enemy/kurushima_hero/cannon.png", "res://assets/vfx/enemy/kurushima_hero/geyser.png"]:
		var img := (load(path) as Texture2D).get_image()
		img.decompress()
		var c := img.get_width() / 2
		var r := int(img.get_width() * 0.12)
		var sum := 0.0
		var n := 0
		for y in range(c - r, c + r, 8):
			for x in range(c - r, c + r, 8):
				sum += img.get_pixel(x, y).a
				n += 1
		assert_float(sum / n).override_failure_message(path).is_less(0.08)


## 몸 위 층 그대로 (명량은 갑판이 바닥 층을 덮음): 영웅급 큰 그림도 위 층.
func test_art_stays_on_top_layer_on_deck_stage() -> void:
	var fx := load(SET) as EnemyFxSet
	assert_bool(fx.art_under_bodies).is_false()
	assert_bool(fx.slam_under_bodies).is_false()


## mark_vfx 우선순위: 영웅급 = 표시의 hero_own → 벌의 hero_mark → 표시 제 그림, 그 아래 단계 = 늘 표시 제 그림.
func test_mark_vfx_priority() -> void:
	var fx := EnemyFxSet.new()
	var own := SkillVfxData.new()
	var hero_own := SkillVfxData.new()
	var mark := SkillVfxData.new()
	fx.grade = EnemyFxSet.Grade.HERO
	assert_object(fx.mark_vfx(own, null)).is_same(own)  # hero_mark도 없으면 제 그림
	fx.hero_mark = mark
	assert_object(fx.mark_vfx(own, hero_own)).is_same(hero_own)
	assert_object(fx.mark_vfx(own, null)).is_same(mark)
	for g in [EnemyFxSet.Grade.NOW, EnemyFxSet.Grade.STRONG]:
		fx.grade = g
		assert_object(fx.mark_vfx(own, hero_own)).is_same(own)
		assert_object(fx.mark_vfx(own, null)).is_same(own)


## 39: 화포 네 발 — 떨어지는 수 = 이름 (가운데 하나 + 둘레 셋), 가운데도 둘레와 같은 터짐, 회오리 획은 안 겹친다.
## 그림의 붓 끝은 맞는 원의 0.95~1.15배, 커지지 않는다 (안 맞는 곳까지 터져 보이던 것).
func test_four_cannons_fit_their_circles() -> void:
	var fx := (load(BOSS) as EnemyData).attack_fx
	var keep := fx.grade
	fx.grade = EnemyFxSet.Grade.HERO
	var found: EnemyAttackData = null
	for s: EnemyAttackData in (load(POOL) as BossDrawPool).skills:
		if s.resource_name == "cannon_draw":
			found = s
	assert_str(found.draw_name).is_equal("화포 네 발")
	assert_int(found.marks.count + 1).is_equal(4)
	var centre := EnemyAttackFx.pick(found, fx, SLOT.IMPACT)
	var round_art := BossElementFx.swap_any(fx, fx.mark_vfx(found.marks.top_vfx, found.marks.hero_top_vfx))
	assert_object(centre).is_not_null()
	assert_object(centre.decal).is_same(round_art.decal)
	assert_bool(fx.element.no_stroke.has(BossElementFx.move_id(found))).is_true()
	assert_bool(round_art.fit_exact and round_art.fit_uncapped).is_true()  # 붓 부풂 없음
	var reach := _reach(round_art.decal) * round_art.fitted_size(1.0) * 0.5 * fx.boost()
	assert_float(reach).is_between(0.95, 1.15)
	fx.grade = keep


## 그림 한가운데에서 붓이 닿는 끝 (먹의 97%가 드는 반지름, 그림 반폭 = 1).
func _reach(t: Texture2D) -> float:
	var img := t.get_image()
	img.decompress()
	var half := img.get_width() * 0.5
	var bins := PackedFloat32Array()
	bins.resize(151)
	var all := 0.0
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			var a := img.get_pixel(x, y).a
			bins[int(Vector2(x - half, y - half).length() / half * 100.0)] += a
			all += a
	var sum := 0.0
	for i in bins.size():
		sum += bins[i]
		if sum >= all * 0.97:
			return i / 100.0
	return 1.5
