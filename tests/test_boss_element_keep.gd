extends GdUnitTestSuite
## 대장 원소 '그림은 그대로' (12-21 사용자 '그림은 그대로 두고 효과만 사임당식'): 시마즈 불·갈로한 흙·오시와케 쇠·소다 화약.
## 지금 그림은 모양·색·크기·시간 그대로 두고 결(paint_*)만 받아 그어지며 나타나고, 원소 획은 그 위에 더해진다 (keep_art).
## 스위치 지금이면 아무것도 바뀌지 않는다. 등급은 획 수·가루 수로만 (보통 3단 < 어려움·지옥 4단).

const SETS := {
	"shimazu": ["fire", ""],
	"galohan": ["earth", ""],  # 12-21 2차: 남기는 그림 없음 (도끼·올가미도 새 그림)
	"oshiwake": ["iron", ""],
	"tsushima": ["powder", ""],  # 소다
}
const STROKES := ["element/fire_stroke", "element/earth_stroke", "element/earth_dust", "element/iron_stroke", "element/powder_stroke",
	"shimazu/fire/fire_stroke", "shimazu/fire/siege_ring", "shimazu/fire/planks_ring", "shimazu/fire/burst", "shimazu/fire/crescent",
	"shimazu/fire/aura", "galohan/earth/earth_stroke", "galohan/earth/earth_dust", "galohan/earth/hoof_ring", "galohan/earth/ground_burst", "galohan/earth/chop", "galohan/earth/lasso", "shimazu/fire/cut", "shimazu/fire/slash", "shimazu/fire/break_ring", "shimazu/fire/post", "oshiwake/iron/cut", "soda/powder/sweep", "soda/powder/sweep_mark",
	"oshiwake/iron/iron_stroke", "oshiwake/iron/gong_ring", "oshiwake/iron/ground_burst", "oshiwake/iron/arrow_ring", "oshiwake/iron/wall",
	"oshiwake/iron/burst", "oshiwake/iron/aura", "oshiwake/iron/crescent",
	"shimazu/fire/rush_band", "galohan/earth/ride", "shimazu/fire/scorch",
	"soda/powder/powder_stroke", "soda/powder/smoke_ring", "soda/powder/jar_ring", "soda/powder/burst", "soda/powder/crescent", "soda/powder/aura"]
## 새 그림 (12-21 사용자: 적장은 사임당식에 맞는 새 그림) — 원래 그림 → 새 그림.
const NEW_ART := {
	"shimazu": {
		"res://assets/vfx/enemy/shimazu_hero/siege.png": "res://assets/vfx/enemy/shimazu/fire/siege_ring.png",
		"res://assets/vfx/enemy/shimazu_hero/planks_ring.png": "res://assets/vfx/enemy/shimazu/fire/planks_ring.png",
		"res://assets/vfx/enemy/shimazu_hero/cut.png": "res://assets/vfx/enemy/shimazu/fire/cut.png",
		"res://assets/vfx/enemy/shimazu_hero/post.png": "res://assets/vfx/enemy/shimazu/fire/post.png",
	},
	"galohan": {
		"res://assets/vfx/enemy/galohan_hero/hoof.png": "res://assets/vfx/enemy/galohan/earth/hoof_ring.png",
		"res://assets/vfx/enemy/galohan_hero/ground.png": "res://assets/vfx/enemy/galohan/earth/ground_burst.png",
		"res://assets/vfx/enemy/galohan_hero/chop.png": "res://assets/vfx/enemy/galohan/earth/chop.png",
		"res://assets/vfx/enemy/galohan_hero/lasso.png": "res://assets/vfx/enemy/galohan/earth/lasso.png",
	},
	"oshiwake": {
		"res://assets/vfx/enemy/oshiwake_hero/gong_ring.png": "res://assets/vfx/enemy/oshiwake/iron/gong_ring.png",
		"res://assets/vfx/enemy/oshiwake_hero/ground.png": "res://assets/vfx/enemy/oshiwake/iron/ground_burst.png",
		"res://assets/vfx/enemy/oshiwake_hero/arrows.png": "res://assets/vfx/enemy/oshiwake/iron/arrow_ring.png",
		"res://assets/vfx/enemy/oshiwake_hero/wall.png": "res://assets/vfx/enemy/oshiwake/iron/wall.png",
	},
	"tsushima": {
		"res://assets/vfx/enemy/tsushima_hero/smoke_ring.png": "res://assets/vfx/enemy/soda/powder/smoke_ring.png",
		"res://assets/vfx/enemy/tsushima_hero/jar_ring.png": "res://assets/vfx/enemy/soda/powder/jar_ring.png",
	},
}

var _was := false


func before_test() -> void:
	_was = BossElementSwitch.is_on()


func after_test() -> void:
	BossElementSwitch.set_on(_was)


func _fx(boss: String) -> EnemyFxSet:
	return load("res://data/vfx/enemy/%s_fx.tres" % boss) as EnemyFxSet


func _vfx(tex: Texture2D) -> SkillVfxData:
	var v := SkillVfxData.new()
	v.ramp = VfxRamp.new()  # 원래 그림 띠 (새 그림이면 비워져야 함)
	v.decal = tex
	v.decal_size = 333.0
	v.decal_time = 0.77
	v.glow = 0.4
	return v


func test_sets_keep_art() -> void:
	for boss: String in SETS:
		var fx := _fx(boss)
		assert_object(fx.element).override_failure_message(boss).is_not_null()
		assert_str(String(fx.element.element)).is_equal(SETS[boss][0])
		assert_bool(fx.element.keep_art).override_failure_message(boss).is_true()
		assert_object(fx.element.gather).is_not_null()
		BossElementSwitch.set_on(true)
		assert_bool(BossElementFx.keeps_art(fx)).is_true()


## 남기는 그림: 같은 텍스처·크기·시간·빛, 결만 더해짐. 사본은 한 번만.
func test_kept_art_only_gains_grain() -> void:
	BossElementSwitch.set_on(true)
	for boss: String in SETS:
		if SETS[boss][1] == "":
			continue
		var fx := _fx(boss)
		var tex := load(SETS[boss][1]) as Texture2D
		var src := _vfx(tex)
		var v := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, src)
		assert_object(v).override_failure_message(boss).is_not_same(src)
		assert_object(v.decal).is_same(tex)
		assert_float(v.decal_size).is_equal(333.0)
		assert_float(v.decal_time).is_equal(0.77)
		assert_float(v.glow).is_equal(0.4)
		assert_object(v.ramp).is_not_null()  # 그림 그대로면 띠도 그대로
		assert_float(v.paint_sweep).override_failure_message(boss).is_greater(0.0)
		assert_object(BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, src)).is_same(v)


## 새 그림: 텍스처만 바뀌고 크기·시간은 원래 그림 것, 결이 있다.
func test_new_art_swaps_texture_only() -> void:
	BossElementSwitch.set_on(true)
	for boss: String in NEW_ART:
		var fx := _fx(boss)
		for old: String in NEW_ART[boss]:
			var v := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, _vfx(load(old) as Texture2D))
			assert_object(v.decal).override_failure_message(old).is_same(load(NEW_ART[boss][old]))
			assert_float(v.decal_size).is_equal(333.0)
			assert_float(v.decal_time).is_equal(0.77)
			assert_float(v.paint_sweep).is_greater(0.0)
			assert_object(v.ramp).is_null()  # 제 색 (벌 틀 띠로 다시 칠하지 않음)
			assert_bool(v.has_meta(BossElementSet.OWN_COLOUR)).is_true()


## 시마즈 사지 고리 (12-21 art_layers): 원래 6조각으로 흩어져 끝 칸에 통째 사라지던 것 → 새 고리는 조각 없이 꼬리부터 마름. 겹 수·먹 그림자는 원래와 같음.
func test_shimazu_siege_pieces() -> void:
	BossElementSwitch.set_on(true)
	var src := _vfx(load("res://assets/vfx/enemy/shimazu_hero/siege.png") as Texture2D)
	src.piece_count = 6
	var v := BossElementFx.swap(_fx("shimazu"), EnemyFxSet.Slot.STRIKE, src)
	assert_int(v.piece_count).is_equal(0)
	assert_int(v.decal_layers).is_equal(src.decal_layers)
	assert_bool(v.has_ink_shadow()).is_false()


## 12-22 효과 볼륨: 본에 적은 오래 남기기·겹은 그림 있는 본에만 옮기고, 안 적으면 원래 그림 크기·시간 그대로.
func test_swap_copies_linger_and_ground_only_when_set() -> void:
	var set := BossElementSet.new()
	var plain := SkillVfxData.new()
	plain.decal = load("res://assets/vfx/brush_splat.png") as Texture2D
	var rich := plain.duplicate() as SkillVfxData
	rich.decal_time = 0.95
	rich.decal_layers = 2
	var src := SkillVfxData.new()
	src.decal_time = 0.77
	src.ground_time = 0.0
	var a := src.duplicate() as SkillVfxData
	var b := src.duplicate() as SkillVfxData
	var tex := load("res://assets/vfx/spawn_ink_bloom.png") as Texture2D
	a.decal = tex
	b.decal = tex
	set.art_swap = {tex: plain}
	assert_float(set.swap_art(a).decal_time).is_equal(0.77)  # 안 적었으면 원래 시간
	set.art_swap = {tex: rich}
	var r := set.swap_art(b)
	assert_float(r.decal_time).is_equal(0.95)
	assert_int(r.decal_layers).is_equal(2)
	var grain := SkillVfxData.new()  # 그림 없는 본(결만): 오래 남기기는 적었으면 옮기고 그림은 그대로
	grain.decal_time = 1.2
	var c := src.duplicate() as SkillVfxData
	c.decal = load("res://assets/vfx/brush_splat.png") as Texture2D
	set.art_swap = {c.decal: grain}
	var g := set.swap_art(c)
	assert_float(g.decal_time).is_equal(1.2)
	assert_object(g.decal).is_same(c.decal)


## 아틀라스 조각은 자리로 찾는다 (한 아틀라스에 초승달·터짐 고리 — 결이 다름).
func test_atlas_cut_key() -> void:
	BossElementSwitch.set_on(true)
	var fx := _fx("shimazu")
	var atlas := load("res://assets/vfx/enemy/shimazu_fx.png") as Texture2D
	var cres := AtlasTexture.new()
	cres.atlas = atlas
	cres.region = Rect2(0, 512, 512, 512)
	var ring := AtlasTexture.new()
	ring.atlas = atlas
	ring.region = Rect2(0, 0, 512, 512)
	var c := BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, _vfx(cres))
	var r := BossElementFx.swap(fx, EnemyFxSet.Slot.WINDUP, _vfx(ring))  # 그림 그대로면 예고 그림도 결을 받음
	assert_object(c.decal).is_same(load("res://assets/vfx/enemy/shimazu/fire/crescent.png"))  # 새 그림 (12-21 적장 새 그림)
	assert_float(c.decal_size).is_equal(333.0)  # 자리·크기·시간은 원래 그림 것
	assert_float(c.decal_time).is_equal(0.77)
	assert_bool(c.paint_out).is_false()  # 초승달: 한 끝 → 다른 끝
	assert_bool(r.paint_out).is_false()  # 고리: 둘레를 따라 한 끝이 돎 (안 → 밖이면 여러 곳 동시, astra 12-21)
	assert_float(r.paint_sweep).is_equal(1.0)
	var band := AtlasTexture.new()
	band.atlas = atlas
	band.region = Rect2(512, 512, 512, 128)
	var b := SkillVfxData.new()
	b.strip = band
	assert_object(BossElementFx.swap(fx, EnemyFxSet.Slot.STRIKE, b)).is_same(b)  # 띠는 칼질 띠 그대로


## 스위치 지금이면 그대로, 와키(그림 갈아 끼움)는 예고 그림을 건드리지 않음.
func test_off_untouched() -> void:
	BossElementSwitch.set_on(false)
	for boss: String in SETS:
		var src := _vfx(load(SETS[boss][1] if SETS[boss][1] != "" else "res://assets/vfx/enemy/galohan_hero/chop.png") as Texture2D)
		assert_object(BossElementFx.swap_any(_fx(boss), src)).is_same(src)
		assert_bool(BossElementFx.keeps_art(_fx(boss))).is_true()  # 값은 벌의 것 — 그리는 쪽이 on()을 먼저 본다
	BossElementSwitch.set_on(true)
	var waki := load("res://data/vfx/enemy/waki_fx.tres") as EnemyFxSet
	assert_bool(BossElementFx.keeps_art(waki)).is_false()


## 사임당 틀 값 + 등급은 획·가루 수로만.
func test_timing_and_tier() -> void:
	for boss: String in SETS:
		var e := _fx(boss).element
		for s: ElementStrokeData in [e.gather, e.cone, e.ring, e.slam, e.pull]:
			if s == null:
				continue
			assert_float(s.draw_on).is_equal_approx(0.24, 0.001)
			assert_int(s.strokes(4)).override_failure_message(boss).is_greater(s.strokes(3))


## 색: 원소 획 그림에 보라·빨강이 없다 (불투명한 칸의 3% 미만, 주황은 됨).
func test_palette() -> void:
	for n: String in STROKES:
		var img := (load("res://assets/vfx/enemy/%s.png" % n) as Texture2D).get_image()
		img.decompress()
		var bad := 0
		var seen := 0
		for y in range(0, img.get_height(), 4):
			for x in range(0, img.get_width(), 4):
				var c := img.get_pixel(x, y)
				if c.a < 0.3:
					continue
				seen += 1
				if c.s > 0.35 and c.v > 0.3 and (c.h < 0.025 or c.h > 0.7):
					bad += 1
		assert_float(float(bad) / maxf(seen, 1.0)).override_failure_message(n).is_less(0.03)
