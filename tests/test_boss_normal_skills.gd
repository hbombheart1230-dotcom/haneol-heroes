extends GdUnitTestSuite
## 우두머리 보통 고정 기술 (0.4.3, 사용자 결정): 한산 갈고리 걸기(당기기→베기), 만주 밀쳐내기(광개토 근접 떨어뜨리기→화살),
## 경복궁 갈고리 창 당기기(세종 거리 두기 당겨오기→내려찍기), 초충도 끈끈이 침(느리게 장판).
## 1단계(바탕)엔 홑 기술, 마지막 단계(와키자카는 보스 틀로 2단계뿐 — 50%에 3단계 공격)엔 이어치기 붙은 것(_combo, 0.4.4 "보통 후반 영리하게": 장치 뒤 따라치기), 2단계엔 _combo가 있으면 그것.
## 박자 규칙은 test_boss_rhythm. 제어 규칙(예고 ≥0.8초, 당기기 ≤ 우두머리 데이터의 pull_limit: 기본 260px, 와키자카 440)을 지킨다.

const BOSSES := {
	"waegun_commander": "Boss_hook",
	"boss_general": "Gu_lasso",
	"jurchen_chieftain": "Ju_hook",
	"cc_frog": "Fr_spit",
}


func _find(list: Array, id: String) -> EnemyAttackData:
	for a: EnemyAttackData in list:
		if a.resource_scene_unique_id == id:
			return a
	return null


## 와키자카는 기술 4개 (메인 12-13): 갈고리 당기기는 모든 단계에 홑공격 그대로 (당겨서 → 3연 베기가 기본 흐름, _combo 없음).
## 갈로한도 기술 4개 (메인 12-13 결정 7·C): 간판 올가미 낚기(원 + 묶기)가 모든 단계에, 밀쳐내기(0.4.3)는 ① 도끼의 버릇 읽기(어려움+)로.
const FOUR_SKILLS := ["waegun_commander", "boss_general", "cc_frog"]  # 오이당: 끈끈이 침은 모든 단계에 홑공격


func test_each_boss_has_its_fixed_skill_in_every_phase() -> void:
	for boss: String in BOSSES:
		var d := load("res://data/enemies/%s.tres" % boss) as EnemyData
		var id: String = BOSSES[boss]
		assert_object(_find(d.patterns, id)).override_failure_message(boss).is_not_null()
		if boss in FOUR_SKILLS:
			for ph: BossPhaseData in d.phases:
				assert_object(_find(ph.patterns, id)).override_failure_message("%s 단계" % boss).is_not_null()
				assert_object(_find(ph.patterns, id + "_combo")).is_null()
			continue
		var combo := id + "_combo" if _find((d.phases[0] as BossPhaseData).patterns, id + "_combo") else id
		assert_object(_find((d.phases[0] as BossPhaseData).patterns, combo)).override_failure_message("%s 2단계" % boss).is_not_null()
		var late := _find((d.phases.back() as BossPhaseData).patterns, id + "_combo")
		assert_object(late).override_failure_message("%s 3단계 장치 뒤 따라치기" % boss).is_not_null()
		assert_object(late.follow_up).override_failure_message(boss).is_not_null()
		assert_int(int(late.follow_up.kind)).is_not_equal(int(late.kind))  # 장치 → 다른 꼴 (다시 겨눔 = 피한 자리로)


## 당기기 한도: 우두머리 느낌 데이터(BossFeelData.pull_limit), 없으면 기본 260.
func _limit(d: EnemyData) -> float:
	return d.boss_feel.pull_limit if d.boss_feel else BossFeelData.new().pull_limit


## 버릇 읽기(붙음) 공격 (EnemyTraitData.habit_near_attack).
func _habit_near(d: EnemyData) -> EnemyAttackData:
	for t: EnemyTraitData in d.traits:
		if t.habit_near_attack:
			return t.habit_near_attack
	return null


func test_skill_shapes_follow_the_control_rules() -> void:
	var waki := load("res://data/enemies/waegun_commander.tres") as EnemyData
	var jur := load("res://data/enemies/jurchen_chieftain.tres") as EnemyData
	var hook := _find(waki.patterns, "Boss_hook")
	var shove := _habit_near(load("res://data/enemies/boss_general.tres") as EnemyData)  # 갈로한 기술 4개: 밀쳐내기는 버릇 읽기 (어려움+)
	var spear := _find(jur.patterns, "Ju_hook")
	var spit := _find((load("res://data/enemies/cc_frog.tres") as EnemyData).patterns, "Fr_spit")
	assert_float(_limit(jur)).is_equal(260.0)  # 기본 한도 그대로
	assert_float(_limit(waki)).is_equal(440.0)  # 와키자카만 (메인 12-11)
	assert_float(waki.boss_feel.frenzy_pull.pull_distance).is_between(1.0, _limit(waki))  # 광폭 끌기 = ② 갈고리
	for pair: Array in [[hook, waki], [spear, jur]]:
		var a: EnemyAttackData = pair[0]
		assert_int(a.kind).is_equal(EnemyAttackData.Kind.PULL)
		assert_float(a.pull_distance).is_between(1.0, _limit(pair[1] as EnemyData))
		assert_object(a.follow_up).is_null()  # 1단계 홑공격
	for b: String in ["jurchen_chieftain"]:  # 와키자카·갈로한은 기술 4개라 _combo 없음
		var d := load("res://data/enemies/%s.tres" % b) as EnemyData
		var c := _find((d.phases[0] as BossPhaseData).patterns, String(BOSSES[b]) + "_combo")
		assert_object(c.follow_up).override_failure_message(b).is_not_null()  # 2단계: 당기기·밀치기 → 이어치기
	assert_int(shove.kind).is_equal(EnemyAttackData.Kind.SHOCKWAVE)
	assert_float(shove.push_distance).is_greater(0.0)
	assert_object(spit.patch).is_not_null()
	assert_float(spit.patch.slow_mult).is_less(1.0)
	var wd := load("res://data/enemies/waegun_commander.tres") as EnemyData
	for a: EnemyAttackData in [hook, shove, spear, spit]:
		assert_float(a.windup).is_greater_equal(UnframedBoss.min_windup(wd if a == hook else null, a))  # 보스 틀: 작은 수는 0.45 바닥 (두 박자)


## 0.4.4 보통 후반 (나): 3단계에선 멀리서 쓰는 돌진·쓸기도 이어치기 (피해 달아난 자리로 다시 겨눈다). 초충도는 혀 두 번이 이미 그 몫.
func test_late_phase_chases_the_dodge() -> void:
	for boss: String in ["jurchen_chieftain"]:  # 와키자카 먼 돌진은 어려움·지옥 뽑기로 (기술 4개, 12-13)
		var late := ((load("res://data/enemies/%s.tres" % boss) as EnemyData).phases.back() as BossPhaseData).patterns
		var far := late.filter(func(a: EnemyAttackData) -> bool: return a.kind == EnemyAttackData.Kind.CHARGE and a.min_range > 0.0)
		assert_int(far.size()).override_failure_message(boss).is_greater(0)
		for a: EnemyAttackData in far:
			assert_object(a.follow_up).override_failure_message("%s 먼 돌진 뒤 따라치기" % boss).is_not_null()
	var gu := ((load("res://data/enemies/boss_general.tres") as EnemyData).phases.back() as BossPhaseData).patterns
	assert_object(_find(gu, "Gu_lunge")).is_not_null()  # 갈로한 기술 4개: ② 말 돌진이 3단계엔 두 번 (꺾어 다시 달림 = 피한 자리로)
	assert_object(_find(gu, "Gu_lunge").follow_up).is_not_null()


## 3단계 이어치기 간격 (Codex 92f56993): 엔진은 경직(recovery)을 다 기다린 뒤 이어치기 예고를 시작한다 → 실제 간격 = max(recovery, follow_gap).
## 대시로 다시 피할 틈: 근접 이어치기는 실제 0.3~0.7초, 사격 연발(옆걸음으로 피함)은 0.2초 이상. 이어치기 예고는 0.8초 이상. 빗나간 돌진은 miss_recovery가 더 길다 (틈이 넓어질 뿐).
func test_late_phase_follow_gaps_leave_room_to_dodge() -> void:
	for boss: String in BOSSES:
		for a: EnemyAttackData in ((load("res://data/enemies/%s.tres" % boss) as EnemyData).phases.back() as BossPhaseData).patterns:
			var x := a
			while x.follow_up:
				var real := maxf(x.recovery, x.follow_gap)
				var msg := "%s %s → %s 실제 간격 %.2f" % [boss, x.resource_scene_unique_id, x.follow_up.resource_scene_unique_id, real]
				if x.kind == EnemyAttackData.Kind.SHOOT:
					assert_float(real).override_failure_message(msg).is_between(0.2, 0.7)
				else:
					assert_float(real).override_failure_message(msg).is_between(0.3, 0.7)
				var bd := load("res://data/enemies/%s.tres" % boss) as EnemyData
				assert_float(x.follow_up.windup).override_failure_message(msg).is_greater_equal(UnframedBoss.min_windup(bd, x.follow_up))
				x = x.follow_up
