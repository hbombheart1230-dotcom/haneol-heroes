extends GdUnitTestSuite
## 외부 검토 12-19 (출시 전 잠금): 정식 빌드 관문 ReleaseGate — 전체판 잠금 켜짐·상품 id·가짜 구매/모두 열기 막힘.
## 시험판 규칙 파일은 enabled=false라 관문에 걸리는 것이 맞다 (값은 출시 때 바꾼다). 환불·업데이트·복원 뒤 접근도 본다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]

var _old: Array


func before_test() -> void:
	_old = [GameSettings.full_unlocked, GameSettings.test_open_all, HitRecordLog.force]
	GameSettings.full_unlocked = false
	GameSettings.test_open_all = false


func after_test() -> void:
	GameSettings.full_unlocked = _old[0]
	GameSettings.test_open_all = _old[1]
	HitRecordLog.force = _old[2]
	FullUnlock.rules_override = null


func _shipped() -> FullUnlockRules:
	return (load(FullUnlock.RULES_PATH) as FullUnlockRules).duplicate() as FullUnlockRules


## 규칙 파일 그대로: 시험판(enabled=false)이면 그 한 줄만 걸리고, 출시 값(true)으로 바꾸면 통과.
func test_shipped_rules_fail_the_gate_only_on_the_lock_switch() -> void:
	var r := load(FullUnlock.RULES_PATH) as FullUnlockRules
	var probs := ReleaseGate.problems(r)
	if r.enabled:
		assert_array(Array(probs)).is_empty()
	else:
		assert_int(probs.size()).is_equal(1)  # 나머지는 이미 출시 모양
		assert_str(probs[0]).contains("enabled=false")


func test_release_rules_pass() -> void:
	var r := _shipped()
	r.enabled = true
	assert_array(Array(ReleaseGate.problems(r))).is_empty()


func test_wrong_product_id_or_missing_rules_fail() -> void:
	var r := _shipped()
	r.enabled = true
	r.product_id = "full_unlock_v2"
	assert_str(ReleaseGate.problems(r)[0]).contains("상품 id")
	assert_int(ReleaseGate.problems(null).size()).is_equal(1)
	assert_str(ReleaseGate.PRODUCT_ID).is_equal(_shipped().product_id)


## 무료 범위가 정해진 것보다 더 풀렸거나 더 잠겼으면 관문에 걸린다 (37 점검 12-29).
func test_wrong_free_range_fails() -> void:
	var wrong := {
		"free_slots": [{"*": PackedInt32Array([0, 1, 2])}, {"*": PackedInt32Array([0])},
			{"*": PackedInt32Array([0]), "yi_sun_sin": PackedInt32Array([0, 1, 2]), "sejong": PackedInt32Array([0, 1])}],
		"free_difficulty_levels": [PackedInt32Array([0, 1]), PackedInt32Array()],
		"expedition_free": [true],
	}
	for key: String in wrong:
		for v: Variant in wrong[key]:
			var r := _shipped()
			r.enabled = true
			r.set(key, v)
			var probs := "\n".join(ReleaseGate.problems(r))
			assert_str(probs).override_failure_message("%s = %s: '%s'" % [key, v, probs]).contains(key)


## 끝없는 싸움·적장 사냥이 무료거나 맛보기가 있으면 걸린다.
func test_free_side_mode_fails() -> void:
	var r := _shipped()
	r.enabled = true
	for id: StringName in SideMode.ORDER:
		var d := SideMode.data(id)
		for it: Array in [["free", true], ["free_steps", 3]]:
			var was: Variant = d.get(it[0])
			d.set(it[0], it[1])
			var probs := "\n".join(ReleaseGate.problems(r))
			d.set(it[0], was)
			assert_str(probs).override_failure_message("%s %s: '%s'" % [id, it, probs]).contains(String(id))


func test_release_build_never_picks_the_fake_store() -> void:
	assert_str(PurchaseService.pick_backend(true, false, false)).is_equal("")
	assert_str(PurchaseService.pick_backend(true, false, true)).is_equal(PurchaseService.BACKEND_PLAY)
	assert_str(PurchaseService.pick_backend(false, false, false)).is_equal("")
	assert_str(PurchaseService.pick_backend(true, true, true)).is_equal(PurchaseService.BACKEND_FAKE)  # 시험판 설정
	assert_str(PurchaseService.pick_backend(false, true, false)).is_equal(PurchaseService.BACKEND_FAKE)


func test_release_build_never_opens_all() -> void:
	assert_bool(OpenAll.allowed(false)).is_false()
	assert_bool(OpenAll.allowed(true)).is_true()


# --- 환불·업데이트·복원 뒤 전장 접근 ---

func _hero(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id)


func _progress(cleared: Dictionary) -> CampaignProgress:
	var stages: Array[StageTheme] = []
	for h in HEROES:
		for sid in _hero(h).campaign.ids():
			var st := StageTheme.new()
			st.id = sid
			stages.append(st)
	return CampaignProgress.new(stages, cleared)


func _all_cleared(h: HeroData) -> Dictionary:
	var ids := PackedStringArray()
	for sid in h.campaign.ids():
		ids.append(String(sid))
	return {String(h.id): ids}


func test_refund_locks_cleared_paid_stages_and_restore_reopens() -> void:
	var r := _shipped()
	r.enabled = true
	FullUnlock.rules_override = r
	var sj := _hero("sejong")
	var p := _progress(_all_cleared(sj))
	GameSettings.full_unlocked = true  # 사서 다 깸
	for i in 3:
		assert_int(p.state(sj, i)).is_equal(CampaignProgress.State.CLEARED)
	GameSettings.full_unlocked = false  # 환불 (Play 조회가 안 가짐을 알림)
	assert_int(p.state(sj, 0)).is_equal(CampaignProgress.State.CLEARED)  # 무료 칸은 그대로
	assert_int(p.state(sj, 1)).is_equal(CampaignProgress.State.PAID)
	assert_int(p.state(sj, 2)).is_equal(CampaignProgress.State.PAID)
	assert_bool(p.has_cleared(sj, sj.campaign.slots[2].id)).is_true()  # 기록은 남는다
	assert_bool(p.expedition_open(sj)).is_false()
	assert_int(p.expedition_state(sj, _hero("yi_sun_sin"), 0)).is_equal(CampaignProgress.State.PAID)  # 열려 있던 원정 화면도
	GameSettings.full_unlocked = true  # 구매 복원
	assert_int(p.state(sj, 2)).is_equal(CampaignProgress.State.CLEARED)


func test_trial_clears_after_release_update_need_the_purchase() -> void:
	var r := _shipped()
	r.enabled = true  # 정식판으로 업데이트
	FullUnlock.rules_override = r
	var legacy := ConfigFile.new()
	legacy.set_value("store", "full_unlocked", true)  # 시험판에서 가짜로 산 기록
	var old_store := [PurchaseStore.source, GameSettings.settings_path]
	GameSettings.settings_path = GameSettings.test_path()
	SafeConfig.remove_all(PurchaseStore.path(GameSettings.settings_path))
	GameSettings.full_unlocked = PurchaseStore.load_state(GameSettings.settings_path, legacy, GameSettings.full_unlocked, true)
	PurchaseStore.source = old_store[0]
	GameSettings.settings_path = old_store[1]
	var gw := _hero("gwanggaeto")
	var p := _progress(_all_cleared(gw))
	assert_int(p.state(gw, 1)).is_equal(CampaignProgress.State.PAID)
	assert_int(p.state(gw, 0)).is_equal(CampaignProgress.State.CLEARED)


func test_open_all_still_shows_clears() -> void:
	HitRecordLog.force = true
	GameSettings.test_open_all = true
	var r := _shipped()
	r.enabled = true
	FullUnlock.rules_override = r
	var sj := _hero("sejong")
	var p := _progress(_all_cleared(sj))
	assert_int(p.state(sj, 2)).is_equal(CampaignProgress.State.CLEARED)
