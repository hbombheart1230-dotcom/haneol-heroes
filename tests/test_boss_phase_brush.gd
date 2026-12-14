extends GdUnitTestSuite
## 단계 넘김 붓 그림 (사용자 12-14 '빨간 인장 덩어리'): 옛 붉은 인장(boss_phase_seal.png)을 쓰던 대장·중장 18명이
## 모두 제 그림 벌에서 붓 그림을 얻는다 (EnemyAttackFx.phase_vfx) — 인장은 그림 벌 없는 적에게만 남는다.

const SEAL := "res://assets/vfx/boss_phase_seal.png"
const USERS := [  # 대장 12 + 소환 중장 6 (seal_art가 걸린 데이터 전부)
	"waegun_commander", "myeongnyang_kurushima", "noryang_shimazu", "tsushima_pirate_chief",
	"boss_general", "yodong_murongxi", "four_garrisons_chief", "jurchen_chieftain",
	"silla_relief_chief", "chochungdo2_mantis", "mukpodo_squirrel", "cc_frog",
	"my_vice_admiral", "ny_flagship_captain", "fg_clan_chief", "gu_khitan_chief", "mk_mantis_chief", "cc2_old_frog",
]


func test_every_seal_user_gets_own_brush_art() -> void:
	for i in USERS.size():
		var id: String = USERS[i]
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_object(d).is_not_null()
		var v := EnemyAttackFx.phase_vfx(d.attack_fx)
		if i < 12:  # 대장 12명은 제 영웅급 고리를 데이터로 정해 둔다 (자동 고르기 아님)
			var fx := d.attack_fx
			var own := fx.phase if fx.phase else (fx.hero.phase if fx.hero else null)
			assert_object(own).override_failure_message("%s: phase 칸 없음" % id).is_not_null()
			assert_object(v).is_same(own)
			assert_object(v.decal if v else null).override_failure_message("%s: 고리 그림 없음" % id).is_not_null()
		assert_object(v).override_failure_message("%s: 단계 넘김 붓 그림 없음" % id).is_not_null()
		if v:
			var path := v.decal.resource_path if v.decal else "(띠 그림)"
			print("[phase-brush] %s -> %s" % [id, path])
			assert_str(path).is_not_equal(SEAL)


func test_hero_grade_wins_over_army_slot() -> void:
	var hero_v := SkillVfxData.new()
	var army_v := SkillVfxData.new()
	var hero := EnemyFxSet.new()
	hero.impact = [null, null, hero_v]  # SHOCKWAVE = 2
	var fx := EnemyFxSet.new()
	fx.impact = [army_v]  # SLAM = 0
	fx.hero = hero
	assert_object(EnemyAttackFx.phase_vfx(fx)).is_same(hero_v)
	fx.grade = EnemyFxSet.Grade.NOW
	assert_object(EnemyAttackFx.phase_vfx(fx)).is_same(army_v)
	assert_object(EnemyAttackFx.phase_vfx(null)).is_null()
	var own_v := SkillVfxData.new()
	hero.phase = own_v
	assert_object(EnemyAttackFx.phase_vfx(fx)).is_same(army_v)  # '지금' 단계면 영웅급 벌의 고리도 안 씀
	fx.grade = EnemyFxSet.Grade.HERO
	assert_object(EnemyAttackFx.phase_vfx(fx)).is_same(own_v)
	fx.phase = army_v
	assert_object(EnemyAttackFx.phase_vfx(fx)).is_same(army_v)  # 벌 제 phase가 먼저
