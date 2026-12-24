extends GdUnitTestSuite
## 끝까지 헛패 없음 (패 v4, 12-24): 네 영웅의 모든 일반 패를, 기술 모습 단계 0~4마다 한 장씩 쌓을 수 있는 끝까지 켜 보면
## 매 장이 보이는 값을 바꾼다 (읽는 글 줄이 있다 — 끝에 닿은 값은 "가장 넓음"으로 줄이 남는다).
## 줄이 하나도 없는 장 = 눌러도 아무 일도 없는 헛패.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func before_test() -> void:
	SkillGrowthData.mode = -1


func _build(hero: String) -> RunBuild:
	var b := RunBuild.new()
	b.hero = (load("res://data/heroes/%s.tres" % hero) as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	return b


func _set_stage(b: RunBuild, u: UpgradeDef, stage: int) -> void:
	var g := SkillGrowthData.get_default()
	for m in u.mods:
		var sk := b.target_of(m.target) as SkillDef
		if sk:
			# 그 단계에 맞는 장수까지 (4단계 = 7장): 모습만 올리면 다음 한 장에 문턱으로 잘려 단계가 내려간다 — 게임에 없는 상태라
			# 정복자·매화 넓게가 "커진 몫 = 내려간 배율"로 +0%가 됐다 (12-25). 진짜 4단계에서는 +8%쯤.
			sk.set_meta(&"cards", g.card_gate[stage])
			sk.set_meta(&"raw_vfx", g.stage_from[stage])
			sk.vfx_level = g.stage_from[stage]
			return


func test_every_card_step_changes_something_at_every_stage() -> void:
	var g := SkillGrowthData.get_default()
	for h in HEROES:
		for stage in g.stage_from.size():
			var b := _build(h)
			for u in b.hero.upgrade_pool.upgrades:
				if u == null or u.weight <= 0.0 or u.mods.is_empty() or u.form_of != &"":
					continue
				_set_stage(b, u, stage)
				for k in u.max_stacks:
					var n := UpgradeReadout.lines(u, b, 1).size()
					assert_int(n).override_failure_message("%s %s 단계 %d, %d장째: 헛패 (값 줄 없음)" % [h, u.id, stage, k + 1]).is_greater(0)
					b.apply(u)
