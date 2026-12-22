extends GdUnitTestSuite
## 그림 속 대장 영웅급 기술 효과 (메인 12-13·12-14): 오이당·죽림공·묵포공. 묵직함 우선 (짙은 먹, 빛 아껴).
## 색은 boss_colors_12-13 (오이당 연못 연두 · 죽림공 대나무 짙은 초록 · 묵포공 먹 포도빛). 빨강(예고)·금색(무력화) 없음.
## 기본 영웅급, 지금·강하게는 시험 스위치 '<대장> 효과' 선택지. 겉모습만 (판정·시간은 기술 4개 시험 몫).

const SLOT := EnemyFxSet.Slot
const KIND := EnemyAttackData.Kind
const BOSSES := {
	"oidang": "res://data/enemies/cc_frog.tres",
	"jungnim": "res://data/enemies/chochungdo2_mantis.tres",
	"mukpo": "res://data/enemies/mukpodo_squirrel.tres",
}
## 대장마다 영웅급 벌 칸: [칸, 꼴]
const HERO_SLOTS := {
	"oidang": [[SLOT.STRIKE, KIND.CONE], [SLOT.STRIKE, KIND.PULL], [SLOT.IMPACT, KIND.SLAM]],
	"jungnim": [[SLOT.STRIKE, KIND.CONE], [SLOT.STRIKE, KIND.CHARGE], [SLOT.STRIKE, KIND.THRUST]],  # 맞닿음 칸은 일부러 비움: 죽림공 SLAM은 받아치기 자세(피해 0)뿐
	"mukpo": [[SLOT.STRIKE, KIND.CONE], [SLOT.IMPACT, KIND.SLAM]],
}
## 공격 제 칸 (간판·필살): [공격 id, 속성, 그림 파일] — 영웅급에서만
const OWN := {
	"jungnim": [["T_reap", "strike_vfx", "jungnim_reap"]],
}
## 표시(BossMark)로 터지는 기술 (연못 넘치기·그림 폭 접기·도토리 벼락): 터짐은 공격 칸이 아니라 표시 그림(top_vfx)이 그린다.
## 벌의 hero_mark는 대장마다 하나라서 표시마다 제 그림을 단다 (모든 단계에 보임 — 영웅급만으로 묶으려면 공용 EnemyAttackFx.mark 손질, 메인에 알림).
const MARKS := {
	"oidang": [["Beat_flood_marks", "oidang_flood"]],
	"mukpo": [["Fold", "mukpo_fold"], ["Acorns", "mukpo_acorn"], ["Beat_acorn_marks", "mukpo_acorn"]],
}
## 영웅급에서 실제로 그려지는 그림 (12-22 대장 원소 늘 켬: 제 칸 그림을 원소 그림으로 갈아 끼운 사본).
const DRAWN := {
	"jungnim_reap": "res://assets/vfx/enemy/jungnim/leaves/leaf_reap.png",
}
const ART := {
	"oidang": ["swipe", "spit", "tongue", "flood", "ground"],
	"jungnim": ["slash", "pounce", "reap", "grab", "ground"],
	"mukpo": ["claw", "fold", "acorn", "burst", "ground"],
}
## 가운데가 비어야 하는 그림 (영웅 자리에서 터짐)
const HOLLOW := ["spit", "flood", "reap", "fold", "acorn", "burst"]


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
	var jn := _fx("jungnim").hero  # 죽림공 맞닿음 칸은 일부러 비움 (SLAM = 받아치기 자세, 피해 0)
	for kind in 7:
		assert_object(jn.get_slot(SLOT.IMPACT, kind)).is_null()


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
			assert_str(EnemyAttackFx.pick(d, fx, slot).decal.resource_path).override_failure_message(o[0]).is_equal(DRAWN[o[2]])
			fx.grade = EnemyFxSet.Grade.STRONG
		fx.grade = EnemyFxSet.Grade.HERO


func test_mark_attacks_burst_with_their_own_art() -> void:
	for b: String in MARKS:
		var d := load(BOSSES[b]) as EnemyData
		for m: Array in MARKS[b]:
			var mk: BossMarkData = null
			for r: Resource in _subs(d):
				if r is BossMarkData and r.resource_path.ends_with("::" + String(m[0])):
					mk = r
			assert_object(mk).override_failure_message(m[0]).is_not_null()
			var art := load("res://data/vfx/enemy/%s.tres" % m[1])
			# 20.1 통합 (메인 12-14): 그림은 hero_top_vfx 칸 (구루시마와 같은 길) — '지금·강하게'에선 안 보이고 영웅급에서만
			assert_object(mk.top_vfx).override_failure_message(m[0]).is_null()
			assert_object(mk.hero_top_vfx).override_failure_message(m[0]).is_same(art)
			var fx := _fx(b).duplicate() as EnemyFxSet
			fx.grade = EnemyFxSet.Grade.HERO
			assert_object(fx.mark_vfx(mk.top_vfx, mk.hero_top_vfx)).override_failure_message(m[0]).is_same(art)  # 벌 hero_mark가 덮지 않음
			fx.grade = EnemyFxSet.Grade.NOW
			assert_object(fx.mark_vfx(mk.top_vfx, mk.hero_top_vfx)).override_failure_message(m[0]).is_null()


func _subs(root: Resource) -> Array:
	var seen := {}
	var todo: Array = [root]
	var out: Array = []
	while not todo.is_empty():
		var r: Variant = todo.pop_back()
		if r is Array:
			todo.append_array(r)
			continue
		if not (r is Resource) or seen.has(r):
			continue
		seen[r] = true
		out.append(r)
		for pr in (r as Resource).get_property_list():
			if pr["usage"] & PROPERTY_USAGE_STORAGE:
				var v: Variant = (r as Resource).get(pr["name"])
				if v is Resource or v is Array:
					todo.append(v)
	return out


func test_art_colours_and_hollow_centres() -> void:
	for b: String in ART:
		for n: String in ART[b]:
			var img := (load("res://assets/vfx/enemy/%s_hero/%s.png" % [b, n]) as Texture2D).get_image()
			img.decompress()
			var sq := img.get_height() == img.get_width()
			img.resize(96, 96 if sq else 26)
			var bad := 0
			var in_band := 0
			var tinted := 0
			var want: Vector2 = {"oidang": Vector2(85, 170), "jungnim": Vector2(85, 170), "mukpo": Vector2(15, 40)}[b]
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
						tinted += 1
						in_band += 1 if c.h * 360.0 >= want.x and c.h * 360.0 <= want.y else 0
			assert_int(bad).override_failure_message("%s/%s" % [b, n]).is_equal(0)
			# 대장 고유색 (boss_colors_12-13): 연못 연두·대나무 초록은 노랑(60°) 쪽이 아니라 푸른 초록 쪽, 묵포공은 먹 밤빛 (12-15 사용자 '적장 보라 바꿔': 보라는 사임당 몫).
			# 색 화소가 있어야 하고 (먹만은 아님), 그 대부분이 제 색 띠 안 (평균이 아니라 비율: 0°/360° 둘레에서 안 틀어짐)
			assert_int(tinted).override_failure_message("%s/%s" % [b, n]).is_greater(0)
			assert_float(float(in_band) / tinted).override_failure_message("%s/%s" % [b, n]).is_greater_equal(0.8)
			if HOLLOW.has(n):
				assert_float(img.get_pixel(48, 48).a).override_failure_message("%s/%s" % [b, n]).is_less(0.05)


## 파일 값 = 영웅급 (사용자 "전부 영웅급", 12-14 시험 스위치 접음).
func test_files_are_hero_grade() -> void:
	for b: String in BOSSES:
		var fx := load("res://data/vfx/enemy/%s_fx.tres" % b) as EnemyFxSet
		assert_object(fx).override_failure_message(b).is_not_null()
		assert_int(fx.grade).override_failure_message(b).is_equal(EnemyFxSet.Grade.HERO)
