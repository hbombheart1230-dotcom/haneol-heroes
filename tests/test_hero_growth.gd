extends GdUnitTestSuite
## 판 밖 영웅 성장 ('나' 안, 2026-11-24): 처음 깬 전장마다 체력·피해 +8%, 3전장마다 기술 시작 단계 +1 (2단계까지),
## 시작 1단계부터 기술 맨 위(5) 단계가 열림. 점수는 깬 전장 목록 크기.
## 적은 영웅 성장을 따라가지 않는다 (사용자 2026-12-01, 강해지는 맛): 적 수치 단계는 전장의 지도 차례 (RunPick.map_step).
## [의도 바뀜 2026-12-01] 사용자 "판 밖 성장 없애고 스킬 이펙트만 가져가게": 데이터(hero_growth.tres)에서 체력·피해 %와 기술 시작
## 단계를 0으로 껐다 (test_meta_growth_is_off). 아래 틀 시험들은 코드 기본값(옛 성장 0.08·0.08·2)을 직접 넣어 틀이 그대로 도는지만 본다
## (다시 켤 때를 위해). 기술 맨 위 단계도 판 밖으로는 안 열린다 (판 안 경지 15에서만, 사용자 2026-12-01).
## [은퇴 2026-12-16, 메인 승인] test_veteran_run_length_stays_close (한산 씨앗 하나로 성장 4단 판 길이 비): 꺼진 판 밖 성장을
## 우두머리 손맛 조정 판 하나로 재서 보상 패·보스 바뀜만 따라 흔들렸다 (20.6 ac3ed491부터 실패). 우두머리 난이도는 시험판 손맛 + 보스 러시 시뮬로.

const CURVE := preload("res://data/difficulty/curve.tres")


## 옛 성장 (코드 기본값): 다시 켤 때의 기준.
static func _old() -> HeroGrowth:
	return HeroGrowth.new(HeroGrowthData.new())


## 지금 데이터: 판 밖 성장은 꺼져 있다 (배율 1, 시작 단계 0, 한 줄에 % 없음). 맨 위 단계도 판 밖으로는 안 열린다
## (사용자 2026-12-01: 판 안 경지 15에서만).
func test_meta_growth_is_off() -> void:
	var g := HeroGrowth.load_default()
	for n in [0, 1, 4, 12]:
		assert_float(g.hp_mult(n)).is_equal(1.0)
		assert_float(g.damage_mult(n)).is_equal(1.0)
		assert_int(g.skill_start(n)).is_equal(0)
	for n in [0, 3, 12, 99]:
		assert_bool(g.top_stage_open(n)).is_false()
	assert_str(g.line(4)).is_equal("깬 전장 4")
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var p: Player = auto_free(Player.new())
	p.hero = yi
	var b := RunBuild.new()
	b.begin(p, null, null)
	var vfx0 := b.hero.kit.tap.vfx_level
	GrowthApply.apply(b, 6)
	assert_int(b.hero.max_hp).is_equal(yi.max_hp)
	assert_int(b.hero.kit.tap.vfx_level).is_equal(vfx0)
	assert_float(HeroGrowth.run_damage_mult).is_equal(1.0)
	assert_bool(SkillGrowthData.top_open).is_false()


func after_test() -> void:
	GrowthApply.reset()


func test_points_multipliers_and_skill_start() -> void:
	var g := _old()
	assert_int(HeroGrowth.points({"yi_sun_sin": PackedStringArray(["hansan_1592", "manchuria_395"])}, &"yi_sun_sin")).is_equal(2)
	assert_int(HeroGrowth.points({}, &"yi_sun_sin")).is_equal(0)
	assert_float(g.hp_mult(0)).is_equal(1.0)
	assert_float(g.hp_mult(4)).is_equal_approx(1.32, 0.0001)
	assert_float(g.damage_mult(12)).is_equal_approx(1.96, 0.0001)
	var starts := []
	for n in [0, 2, 3, 5, 6, 12]:
		starts.append(g.skill_start(n))
	assert_array(starts).is_equal([0, 0, 1, 1, 2, 2])
	assert_bool(g.top_stage_open(2)).is_false()
	assert_bool(g.top_stage_open(3)).is_true()
	assert_str(g.line(0)).is_equal("깬 전장 0")
	assert_str(g.line(4)).is_equal("깬 전장 4 · 영웅 성장 +32% · 기술 1단계 시작")


## 적이 영웅보다 조금 더 오른다: 처치 시간 비(적 체력 ÷ 영웅 피해)·맞는 피해 비(적 공격 ÷ 영웅 체력)가 1.0~1.25.
## [의도 바뀜] 판 밖 성장을 껐으니 지금 게임에는 해당 없음 — 옛 성장으로 곡선 짝만 지킨다.
func test_enemies_rise_a_little_more_than_the_hero() -> void:
	var g := _old()
	for n in range(1, 13):
		var kill := CURVE.hp(n) / g.damage_mult(n)
		var hurt := CURVE.damage(n) / g.hp_mult(n)
		assert_float(kill).override_failure_message("n=%d kill %.3f" % [n, kill]).is_between(1.0, 1.25)
		assert_float(hurt).override_failure_message("n=%d hurt %.3f" % [n, hurt]).is_between(1.0, 1.25)
	assert_float(CURVE.speed(30)).is_equal(1.15)
	assert_float(CURVE.hp(99)).is_equal(CURVE.max_hp_mult)  # 상한은 데이터 값
	assert_int(CURVE.alive_add(99)).is_equal(CURVE.max_alive_cap)


func test_apply_raises_hp_skill_start_and_damage() -> void:
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var p: Player = auto_free(Player.new())
	p.hero = yi
	var b := RunBuild.new()
	b.begin(p, null, null)
	var vfx0 := b.hero.kit.tap.vfx_level
	GrowthApply.apply(b, 6, _old())
	assert_int(b.hero.max_hp).is_equal(roundi(yi.max_hp * 1.48))
	assert_int(b.hero.kit.tap.vfx_level).is_equal(vfx0 + SkillGrowthData.get_default().stage_from[2]) if SkillGrowthData.get_default().skill_start_max > 0 else assert_int(b.hero.kit.tap.vfx_level).is_equal(vfx0)  # 판 밖 시작 단계는 꺼짐 (skill_start_max 0)
	assert_float(HeroGrowth.run_damage_mult).is_equal_approx(1.48, 0.0001)
	assert_bool(SkillGrowthData.top_open).is_true()
	assert_int(yi.kit.tap.vfx_level).is_equal(vfx0)  # 원본 그대로
	GrowthApply.apply(null, 0, _old())  # 다음 판 (점수 0): 다시 1·닫힘
	assert_float(HeroGrowth.run_damage_mult).is_equal(1.0)
	assert_bool(SkillGrowthData.top_open).is_false()


## 맨 위 단계는 열린 판에서만: 닫혀 있으면 성장 0 판의 단계(0~3)·크기(최대 1.3)가 예전 그대로.
func test_top_skill_stage_only_when_open() -> void:
	var s := SkillGrowthData.get_default()
	SkillGrowthData.mode = -1  # 난이도 상한 없이 (보통 3단계 상한은 test_normal_skill_cap)
	SkillGrowthData.top_open = false
	assert_int(s.stage_of(20)).is_equal(4)  # 패 v4: 맨 위 단계는 경지 열쇠 없이 패 7장 (gated_stages 0)
	assert_float(s.size_at(20)).is_equal_approx(1.45, 0.0001)
	assert_int(s.stage_of(6)).is_equal(3)
	assert_int(s.stage_of(7)).is_equal(4)
	assert_float(s.cap_at(7)).is_equal_approx(0.75, 0.0001)  # 화면 폭 상한 그대로


## 전장 고르기 위 한 줄: 12전장을 다 깨도 폭 안 (720 폭, 22px, x 188부터 오른쪽 16px 여백).
func test_stage_select_line_fits() -> void:
	var g := HeroGrowth.load_default()
	for n in [0, 4, 12, 99]:
		var w := UiStyle.BODY_FONT.get_string_size(g.line(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		assert_float(188.0 + w).override_failure_message(g.line(n)).is_less_equal(704.0)
