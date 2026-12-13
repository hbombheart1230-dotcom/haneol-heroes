extends GdUnitTestSuite
## 북방1 대장 영웅급 기술 효과 (메인 12-13·12-14): 갈로한·모용희·이만주. 묵직함 우선 (짙은 먹, 빛 아껴 — 사용자 12-14 와키 판정).
## 색은 boss_colors_12-13 (갈로한 청록 · 모용희 얼음 하늘 · 이만주 흙빛 갈색, 금색 쪽 아님). 빨강(예고)·금색(무력화) 없음.
## 기본 영웅급 (사용자 12-14 "영웅급으로 올려 전부"), 지금·강하게는 시험 스위치 '<대장> 효과' 선택지. 겉모습만 (판정·시간은 test_*_four_skills 몫).

const SLOT := EnemyFxSet.Slot
const KIND := EnemyAttackData.Kind
const BOSSES := {
	"galohan": "res://data/enemies/boss_general.tres",
	"murongxi": "res://data/enemies/yodong_murongxi.tres",
	"limanju": "res://data/enemies/four_garrisons_chief.tres",
}
## 대장마다 영웅급 벌 칸: [칸, 꼴]
const HERO_SLOTS := {
	"galohan": [[SLOT.IMPACT, KIND.SLAM], [SLOT.STRIKE, KIND.CHARGE]],
	"murongxi": [[SLOT.STRIKE, KIND.CONE], [SLOT.STRIKE, KIND.CHARGE]],
	"limanju": [[SLOT.STRIKE, KIND.CONE], [SLOT.STRIKE, KIND.CHARGE]],
}
## 공격 제 칸 (간판·필살): [공격 id, 속성, 그림 파일]
const OWN := {
	"galohan": [["Gu_lasso", "impact_vfx", "galohan_lasso"], ["Beat_hoof", "strike_vfx", "galohan_hoof"]],
	"murongxi": [["M_wall", "impact_vfx", "murongxi_wall"]],
	"limanju": [["F_hunt_leap", "impact_vfx", "limanju_leap"], ["Beat_hunt_leap", "impact_vfx", "limanju_leap"],
		["Beat_hounds", "strike_vfx", "limanju_hounds"]],
}
const ART := {
	"galohan": ["chop", "ride", "lasso", "hoof", "ground"],
	"murongxi": ["spin", "charge", "wall", "storm", "ground"],
	"limanju": ["cut", "far", "leap", "hounds", "ground"],
}
## 가운데가 비어야 하는 그림 (영웅 자리에서 터짐)
const HOLLOW := ["hoof", "lasso", "wall", "storm", "hounds"]


func _attack(boss: String, id: String) -> EnemyAttackData:
	var seen := {}
	var todo: Array = [load(BOSSES[boss])]
	while not todo.is_empty():
		var r: Variant = todo.pop_back()
		if r is Array:
			todo.append_array(r)
			continue
		if not (r is Resource) or seen.has(r):
			continue
		seen[r] = true
		if r is EnemyAttackData and (r as Resource).resource_path.ends_with("::" + id):
			return r
		for pr in (r as Resource).get_property_list():
			if pr["usage"] & PROPERTY_USAGE_STORAGE:
				var v: Variant = (r as Resource).get(pr["name"])
				if v is Resource or v is Array:
					todo.append(v)
	return null


func _fx(boss: String) -> EnemyFxSet:
	return load("res://data/vfx/enemy/%s_fx.tres" % boss) as EnemyFxSet


func test_sets_wired_default_hero_strong_by_toggle() -> void:
	for b: String in BOSSES:
		var fx := _fx(b)
		assert_object((load(BOSSES[b]) as EnemyData).attack_fx).override_failure_message(b).is_same(fx)
		assert_int(fx.grade).override_failure_message(b).is_equal(EnemyFxSet.Grade.HERO)
		fx.grade = EnemyFxSet.Grade.STRONG
		assert_bool(fx.art_under_bodies).is_true()  # 큰 그림은 몸 아래 (영웅·대장 몸이 늘 위)
		for s: Array in HERO_SLOTS[b]:
			assert_object(fx.hero_slot(s[0], s[1])).is_null()
		fx.grade = EnemyFxSet.Grade.HERO
		for s: Array in HERO_SLOTS[b]:
			var v := fx.hero_slot(s[0], s[1])
			assert_object(v).override_failure_message("%s %s" % [b, s]).is_not_null()
			assert_bool(v.decal != null or v.strip != null).is_true()
			assert_float(v.glow).override_failure_message(b).is_less_equal(0.2)  # 묵직함: 빛 아껴


func test_own_signature_and_pilsal_art_only_at_hero_grade() -> void:
	for b: String in OWN:
		var fx := _fx(b)
		fx.grade = EnemyFxSet.Grade.STRONG
		for o: Array in OWN[b]:
			var d := _attack(b, o[0])
			assert_object(d).override_failure_message(o[0]).is_not_null()
			var v := d.get(o[1]) as SkillVfxData
			assert_object(v).is_same(load("res://data/vfx/enemy/%s.tres" % o[2]))
			assert_bool(fx.hero_only.has(v)).override_failure_message(o[2]).is_true()
			var slot := SLOT.IMPACT if o[1] == "impact_vfx" else SLOT.STRIKE
			assert_object(EnemyAttackFx.pick(d, fx, slot)).is_not_same(v)  # 강하게: 벌 칸으로
			fx.grade = EnemyFxSet.Grade.HERO
			assert_object(EnemyAttackFx.pick(d, fx, slot)).is_same(v)
			fx.grade = EnemyFxSet.Grade.STRONG
		fx.grade = EnemyFxSet.Grade.HERO
	var mur := _fx("murongxi")
	mur.grade = EnemyFxSet.Grade.STRONG  # 천왕 눈보라 표시 터짐 = 눈보라 소용돌이 (영웅급만)
	assert_object(mur.mark_vfx(null)).is_null()
	mur.grade = EnemyFxSet.Grade.HERO
	assert_object(mur.mark_vfx(null)).is_same(load("res://data/vfx/enemy/murongxi_storm.tres"))


func test_art_colours_and_hollow_centres() -> void:
	for b: String in ART:
		for n: String in ART[b]:
			var img := (load("res://assets/vfx/enemy/%s_hero/%s.png" % [b, n]) as Texture2D).get_image()
			img.decompress()
			var sq := img.get_height() == img.get_width()
			img.resize(96, 96 if sq else 26)
			var bad := 0
			var hue := 0.0
			var tinted := 0
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.a < 0.3:
						continue
					if c.r > 0.6 and c.r > c.g * 1.6 and c.r > c.b * 1.4:
						bad += 1  # 빨강
					elif c.r > 0.66 and c.g > 0.47 and c.b < 0.35:
						bad += 1  # 금색
					if c.s > 0.25 and c.v > 0.25:
						hue += c.h * 360.0
						tinted += 1
			assert_int(bad).override_failure_message("%s/%s" % [b, n]).is_equal(0)
			if b == "limanju" and tinted > 0:  # 흙빛 갈색: 금색(44°)으로 가지 않음
				assert_float(hue / tinted).override_failure_message(n).is_less(32.0)
			if HOLLOW.has(n):
				assert_float(img.get_pixel(48, 48).a).override_failure_message("%s/%s" % [b, n]).is_less(0.05)


func test_toggles_compare_three_grades() -> void:
	var tt := load("res://data/feel/test_toggles.tres") as TestTogglesData
	for b: String in BOSSES:
		var hit := tt.items.filter(func(it: Dictionary) -> bool: return it["id"] == StringName(b + "_fx"))
		assert_int(hit.size()).override_failure_message(b).is_equal(1)
		assert_array(hit[0]["names"]).contains_exactly(["지금", "강하게", "영웅급"])
		assert_str(hit[0]["prop"]).is_equal("grade")
		assert_int(hit[0]["default"]).is_equal(2)
