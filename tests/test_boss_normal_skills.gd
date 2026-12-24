extends GdUnitTestSuite
## 우두머리 보통 고정 기술 (0.4.3, 사용자 결정): 한산 갈고리 걸기(당기기→베기), 만주 밀쳐내기(광개토 근접 떨어뜨리기→화살),
## 경복궁 갈고리 창 당기기(세종 거리 두기 당겨오기→내려찍기), 초충도 끈끈이 침(느리게 장판).
## 1단계(바탕)엔 홑 기술, 마지막 단계(와키자카는 보스 틀로 2단계뿐 — 50%에 3단계 공격)엔 이어치기 붙은 것(_combo, 0.4.4 "보통 후반 영리하게": 장치 뒤 따라치기), 2단계엔 _combo가 있으면 그것.
## 박자 규칙은 test_boss_rhythm. 제어 규칙(예고 ≥0.8초, 당기기 ≤ 우두머리 데이터의 pull_limit: 기본 260px, 와키자카 440)을 지킨다.

const BOSSES := {
	"waegun_commander": "Boss_hook",
	"boss_general": "Gu_lasso",
	"jurchen_chieftain": "Ju_ring",  # 12-14 갈고리 창 → 사냥 고리 (모든 단계 간판)
	"cc_frog": "Fr_spit",
}


func _find(list: Array, id: String) -> EnemyAttackData:
	for a: EnemyAttackData in list:
		if a.resource_scene_unique_id == id:
			return a
	return null


## 와키자카는 기술 4개 (메인 12-13): 갈고리 당기기는 모든 단계에 같은 수 (_combo 없음). 12-14: 맞으면 갈고리 끝 베기 3타가 이어짐 (새 칸 아님).
## 갈로한도 기술 4개 (메인 12-13 결정 7·C): 간판 올가미 낚기(원 + 묶기)가 모든 단계에, 밀쳐내기(0.4.3)는 ① 도끼의 버릇 읽기(어려움+)로.
const FOUR_SKILLS := ["waegun_commander", "boss_general", "cc_frog", "jurchen_chieftain"]  # 오이당 끈끈이 침·갈다합 사냥 고리는 모든 단계에 홑공격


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
	var spear: EnemyAttackData = null  # 갈다합 갈고리 창: 12-14부터 보통 고정 넷 밖 (버릇 읽기 멀리 벌, 어려움+)
	for t: EnemyTraitData in jur.traits:
		if t.habit_far_attack:
			spear = t.habit_far_attack
	var spit := _find((load("res://data/enemies/cc_frog.tres") as EnemyData).patterns, "Fr_spit")
	assert_float(_limit(jur)).is_equal(260.0)  # 기본 한도 그대로
	assert_float(_limit(waki)).is_equal(440.0)  # 와키자카만 (메인 12-11)
	assert_float(waki.boss_feel.frenzy_pull.pull_distance).is_between(1.0, _limit(waki))  # 광폭 끌기 = ② 갈고리
	for pair: Array in [[hook, waki], [spear, jur]]:
		var a: EnemyAttackData = pair[0]
		assert_int(a.kind).is_equal(EnemyAttackData.Kind.PULL)
		assert_float(a.pull_distance).is_between(1.0, _limit(pair[1] as EnemyData))
		if a == hook:  # 와키 쇠사슬: 걸렸을 때만 사슬 끝 베기 (12-23, 보통 한 번·어려움부터 두 번), 빗나가면 홑공격과 같은 틈
			assert_bool(a.follow_if_hit).is_true()
			assert_str(a.follow_up.move_name).is_equal("사슬 끝 베기")
			assert_float(a.miss_recovery).is_greater_equal(1.0)
		else:
			assert_object(a.follow_up).is_null()  # 1단계 홑공격
	# 1장 우두머리 넷 모두 기술 4개 (12-13)라 2단계 _combo 확인할 보스가 없다
	assert_int(shove.kind).is_equal(EnemyAttackData.Kind.SHOCKWAVE)
	assert_float(shove.push_distance).is_greater(0.0)
	assert_object(spit.patch).is_not_null()
	assert_float(spit.patch.slow_mult).is_less(1.0)
	var wd := load("res://data/enemies/waegun_commander.tres") as EnemyData
	for a: EnemyAttackData in [hook, shove, spear, spit]:
		assert_float(a.windup).is_greater_equal(UnframedBoss.min_windup(wd if a == hook else null, a))  # 보스 틀: 작은 수는 0.45 바닥 (두 박자)


## 0.4.4 보통 후반 (나): 3단계에선 멀리서 쓰는 돌진·쓸기도 이어치기 (피해 달아난 자리로 다시 겨눈다). 초충도는 혀 두 번이 이미 그 몫.
func test_late_phase_chases_the_dodge() -> void:
	# 와키자카·갈다합 먼 돌진은 어려움·지옥 뽑기로 (기술 4개, 12-13) — 3단계 먼 돌진 뒤 따라치기는 갈로한만 (아래)
	var gu := ((load("res://data/enemies/boss_general.tres") as EnemyData).phases.back() as BossPhaseData).patterns
	assert_object(_find(gu, "Gu_bow")).is_not_null()  # 갈로한 ② 2·3단계: 말 위 활 세 발 → 다시 겨눈 세 발 (12-14 말 돌진 2연 대신 — 피한 자리로)
	assert_object(_find(gu, "Gu_bow").follow_up).is_not_null()


## 3단계 이어치기 간격 (Codex 92f56993): 엔진은 경직(recovery)을 다 기다린 뒤 이어치기 예고를 시작한다 → 실제 틈 = max(recovery, follow_gap).
## 12-22 메인 (가): 규칙을 '실제 판 값'으로 — 대장 맞추기 곱(BossSpeed, 보통 빠르기)을 건 뒤, 한 타를 피하고 다음 타를 알아챌 시간 =
## 타와 타 사이 실제 초 (틈 + 다음 예고) 1.0~1.8초. 옛 원본 기준 틈 0.3~0.7초(사격 0.2)는 [gap-rule] 줄에 나란히 찍는다 (전후 목록).
## 이어치기 예고는 그 우두머리 바닥 이상 (그대로). 빗나간 돌진은 miss_recovery가 더 길다 (틈이 넓어질 뿐).
const HIT_TO_HIT := Vector2(1.0, 1.8)


## 이어치기까지 실제 틈: 피했을 때만 잇는 수(12-24)는 빗나갔을 때의 경직을 기다린다.
static func _gap(d: EnemyAttackData) -> float:
	return maxf(d.miss_recovery if d.follow_if_evaded and d.miss_recovery > 0.0 else d.recovery, d.follow_gap)


func test_late_phase_follow_gaps_leave_room_to_dodge() -> void:
	var s := (load(BossSpeed.PATH) as BossSpeedSet).duplicate() as BossSpeedSet
	s.pick = load("res://data/combat/boss_speed/normal.tres") as BossSpeedData
	s.toggle_id = &""
	BossSpeed.set_override = s
	for boss: String in BOSSES:
		var bd := load("res://data/enemies/%s.tres" % boss) as EnemyData
		var game := BossSpeed.apply(bd)
		var raw_list := (bd.phases.back() as BossPhaseData).patterns
		var game_list := (game.phases.back() as BossPhaseData).patterns
		for i in raw_list.size():
			var x: EnemyAttackData = raw_list[i]
			var g: EnemyAttackData = game_list[i]
			while x.follow_up:
				var raw := _gap(x)
				var gap := _gap(g)
				var hit := gap + g.follow_up.windup
				var lo := 0.2 if x.kind == EnemyAttackData.Kind.SHOOT else 0.3
				var msg := "%s %s → %s 실제 틈 %.2f + 예고 %.2f = %.2f초" % [boss, x.resource_scene_unique_id, x.follow_up.resource_scene_unique_id, gap, g.follow_up.windup, hit]
				print("[gap-rule] %s raw_gap=%.3f raw_rule=%s game_gap=%.3f hit_to_hit=%.2f game_rule=%s" % [msg.split(" 실제")[0], raw,
					"ok" if raw >= lo and raw <= 0.7 else "FAIL", gap, hit, "ok" if hit >= HIT_TO_HIT.x and hit <= HIT_TO_HIT.y else "FAIL"])
				assert_float(hit).override_failure_message(msg).is_between(HIT_TO_HIT.x, HIT_TO_HIT.y)
				assert_float(x.follow_up.windup).override_failure_message(msg).is_greater_equal(UnframedBoss.min_windup(bd, x.follow_up))
				x = x.follow_up
				g = g.follow_up
	BossSpeed.set_override = null


## 보고만 (12-22 메인 전후 목록): 위 규칙이 덮지 않는 나머지 우두머리도 모든 단계 이어치기를 옛 원본 규칙·새 실제 초 규칙으로 나란히 찍는다.
func test_report_gap_rules_all_bosses() -> void:
	var s := (load(BossSpeed.PATH) as BossSpeedSet).duplicate() as BossSpeedSet
	s.pick = load("res://data/combat/boss_speed/normal.tres") as BossSpeedData
	s.toggle_id = &""
	BossSpeed.set_override = s
	var n := 0
	for path in DirAccess.get_files_at("res://data/enemies"):
		var bd := load("res://data/enemies/" + path) as EnemyData if path.ends_with(".tres") else null
		if bd == null or not bd.is_boss or bd.boss_feel == null or bd.boss_feel.frame == null:
			continue
		var game := BossSpeed.apply(bd)
		var lists := [[bd.patterns, game.patterns]]
		for k in bd.phases.size():
			lists.append([(bd.phases[k] as BossPhaseData).patterns, (game.phases[k] as BossPhaseData).patterns])
		for pair in lists:
			for i in (pair[0] as Array).size():
				var x: EnemyAttackData = pair[0][i]
				var g: EnemyAttackData = pair[1][i]
				while x and x.follow_up:
					var raw := _gap(x)
					var lo := 0.2 if x.kind == EnemyAttackData.Kind.SHOOT else 0.3
					var hit := _gap(g) + g.follow_up.windup
					print("[gap-rule-all] %s %s → %s raw_gap=%.3f raw_rule=%s hit_to_hit=%.2f game_rule=%s" % [bd.id, x.resource_scene_unique_id,
						x.follow_up.resource_scene_unique_id, raw, "ok" if raw >= lo and raw <= 0.7 else "FAIL", hit,
						"ok" if hit >= HIT_TO_HIT.x and hit <= HIT_TO_HIT.y else "FAIL"])
					n += 1
					x = x.follow_up
					g = g.follow_up
	BossSpeed.set_override = null
	assert_int(n).is_greater(0)
