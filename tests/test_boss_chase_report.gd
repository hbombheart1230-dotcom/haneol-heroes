extends GdUnitTestSuite
## 따라붙는 내닫기 + 걷기 올림 (0.4.3) 전·후 보고: 피하는 봇은 늘 보스에게 붙어 있어 판 시뮬에선 내닫기가 안 나온다.
## 그래서 영웅이 멀어진 장면을 따로 잰다 (BossSim, 결정적, 성장 안 한 순신 걷기 305).
##   멀리 섬: 영웅이 1000 떨어져 가만히 있을 때 우두머리가 260 안으로 들어오거나 영웅을 겨눈 공격 예고를 시작하기까지 (_engaged) 걸린 시간·받은 피해.
##   물러남: 500에서 영웅이 계속 뒤로 걸을 때 5초 뒤 거리 (예전엔 영영 못 따라옴).
## 전 = 내닫기 끔 + 이전 걷기 속도 (ChaseSwitch.set_old), 후 = 지금 데이터. 결과는 [boss-chase] 줄.

## cc_frog(오이당)는 12-14부터 움직이는 거인: 따라붙는 내닫기 대신 깡충 뛰어 거리를 좁힌다 → test_oidang_giant (거인 뜀으로 좁히기).
const IDS := ["waegun_commander", "boss_general", "jurchen_chieftain",
	"waegun_elite", "elite_warrior", "jurchen_elite", "cc_mantis"]
const YI := "res://data/heroes/yi_sun_sin.tres"
const FAR := 1000.0
const NEAR := 260.0
const KITE_FROM := 500.0
const KITE_TIME := 5.0
const STEP := 0.1
## [메인 승인 2026-12-16] 물러남 '전'이 이미 가까우면(CLOSE_GAP 밑) 내닫기가 더 좁힐 게 없다 — 영영 못 따라오는 것만 막으면 되니
## '후 ≤ 전 + KITE_SLACK'이면 통과. boss-data e9991b79 뒤 와키(waegun_commander)는 내닫기 없이도 ~620을 지킨다 (전 618·후 622).
const CLOSE_GAP := 700.0
const KITE_SLACK := 40.0
## [시험 기준 변경, 메인 지시 12-17 (통합 경유) '대장 속도 뒤 기대가 맞는지 고쳐 주세요'] 대장 속도 기본 '아주 빠르게'(사용자 20.10) 뒤
## 대장(와키·대장군·갈다합)은 물러나는 영웅에게 멈춰 서서 공격하느라 5초 뒤 640~745에 머문다 (전 628~707, 후 639~744, 실측 a8b8d032).
## 막으려던 것은 '영영 못 따라옴'(내닫기 없던 정예 1620~1645) — 후가 KEEP_GAP(800, 그 절반) 안이면 따라붙은 것으로 본다.
const KEEP_GAP := 800.0
## [시험 기준 변경, 메인 승인 12-22] 대장 빠르기 기본이 '보통'(12-21 사용자 '되돌려', 걷기 ×1.0)이 되어 와키는 5초 뒤 800 밖일 수 있다.
## 대장 빠르기를 '보통'으로 못 박고 (기본값이 또 바뀌어도 이 시험은 그대로), 물러남은 KITE_LIMIT까지 더 돌려
## 5초 뒤 800 안에 처음 든 시각을 잰다 — KITE_LIMIT 안이면 따라붙은 것으로 본다 ('영영 못 따라옴'만 막음).
const KITE_LIMIT := 8.0
const SPEED_LEVEL := "res://data/combat/boss_speed/normal.tres"


func before_test() -> void:
	var s := (load(BossSpeed.PATH) as BossSpeedSet).duplicate() as BossSpeedSet
	s.pick = load(SPEED_LEVEL) as BossSpeedData
	s.toggle_id = &""  # 시험판 스위치도 안 봄
	BossSpeed.set_override = s
	BossSpeed.tune_override = BossTuneTable.new()  # 대장 맞추기(12-22) 곱도 끔 — 이 시험은 따라붙기 동작만 잰다


func after_test() -> void:
	BossSim.reset_globals()
	BossSpeed.set_override = null
	BossSpeed.tune_override = null


func _sim(id: String, old: bool) -> BossSim:
	var d := ResourceLoader.load("res://data/enemies/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
	ChaseSwitch.set_old(d, old, old)
	var sim := BossSim.new(self)
	sim.use_hero(YI, 90.0, 170.0)
	await sim.setup(d, 11)
	sim.run(BossSim.Bot.DODGE, 6.0)  # 등장 멈춤이 풀리고 싸움이 한 번 돈 뒤
	return sim


## 영웅을 gap만큼 떼어 놓고, 몸풀기 싸움에서 남은 공격(예고·회복)은 지운다: 장면은 따라붙기만 잰다.
## (지우지 않으면 몸풀기 6초가 어떻게 흘렀는지에 따라 우두머리가 예고 끝에서 시작해 활쏘기를 잇느라 안 다가온다 —
## 2026-12-01 '맞을 때 멈춤 0'으로 몸풀기가 달라져 대장군이 그렇게 됨, 따라붙기 동작 자체는 같음.)
func _place(sim: BossSim, gap: float) -> void:
	sim.player.global_position = sim.boss.global_position + Vector2(0, gap)
	if sim.boss.attack:
		sim.boss.attack.cancel()


## [닿기까지 초 (못 오면 -1), 받은 피해, 내닫기 횟수]
func _far(id: String, old: bool) -> Array:
	var sim: BossSim = await _sim(id, old)
	_place(sim, FAR)
	sim.player.set_move_input(Vector2.ZERO)
	var hp := sim.player.health.current
	var t := 0.0
	var reached := -1.0
	while t < 10.0 and not sim.player.is_dead() and is_instance_valid(sim.boss):
		sim.run(BossSim.Bot.IDLE, STEP)
		t += STEP
		if _engaged(sim):
			reached = t
			break
	var out := [reached, hp - sim.player.health.current, _dashes(sim)]
	sim.free_all()
	return out


## 우두머리가 붙었다: NEAR 안으로 들어오거나, 영웅을 겨눈 공격 예고를 시작했다 (활 쏘는 우두머리는 활 거리에서 멈춰 쏜다 —
## 2026-12-02 대장군: 몸풀기 6초가 어떻게 흘렀는지(긴 내닫기 들어옴)에 따라 다음 공격이 칼이면 260 안으로, 활이면 330~530에서
## 쏘아 '못 붙음'으로 잘못 셌다. 따라붙는 내닫기로 330까지 온 것은 같다 — 탐침 probe/chase-far).
static func _engaged(sim: BossSim) -> bool:
	if sim.player.global_position.distance_to(sim.boss.global_position) <= NEAR:
		return true
	return sim.boss.attack != null and sim.boss.attack.state == EnemyAttack.State.WINDUP


## [5초 뒤 거리, 내닫기 횟수, KITE_TIME 뒤 KEEP_GAP 안에 처음 든 초 (KITE_LIMIT까지 못 오면 -1)]
func _kite(id: String, old: bool) -> Array:
	var sim: BossSim = await _sim(id, old)
	_place(sim, KITE_FROM)
	sim.player.set_move_input(Vector2.DOWN)
	var t := 0.0
	var gap5 := -1.0
	var dash5 := 0
	var t_in := -1.0
	while t < KITE_LIMIT and not sim.player.is_dead() and is_instance_valid(sim.boss):
		sim.run(BossSim.Bot.IDLE, STEP)
		sim.player.set_move_input(Vector2.DOWN)
		t += STEP
		var gap := sim.player.global_position.distance_to(sim.boss.global_position)
		if t_in < 0.0 and t >= KITE_TIME - 0.001 and gap <= KEEP_GAP:  # 500에서 시작하니 5초 뒤부터 센다
			t_in = t
		if gap5 < 0.0 and t >= KITE_TIME - 0.001:
			gap5 = gap
			dash5 = _dashes(sim)
		if gap5 >= 0.0 and t_in >= 0.0:
			break
	if gap5 < 0.0 and is_instance_valid(sim.boss):
		gap5 = sim.player.global_position.distance_to(sim.boss.global_position)
		dash5 = _dashes(sim)
	var out := [gap5, dash5, t_in]
	sim.free_all()
	return out


static func _dashes(sim: BossSim) -> int:
	if not is_instance_valid(sim.boss) or not sim.boss.has_meta(BossChaseDash.META):
		return 0
	return (sim.boss.get_meta(BossChaseDash.META) as BossChaseDash).dashes


func test_far_hero_is_caught_sooner_than_before() -> void:
	for id in IDS:
		var a: Array = await _far(id, true)
		var b: Array = await _far(id, false)
		var ka: Array = await _kite(id, true)
		var kb: Array = await _kite(id, false)
		print("[boss-chase] %-18s far %d->%d: before %4.1fs hurt %d | after %4.1fs hurt %d dash %d || kite %.0fs: gap before %4.0f | after %4.0f dash %d | in %d at before %4.1fs after %4.1fs" % [
			id, int(FAR), int(NEAR), a[0], a[1], b[0], b[1], b[2], KITE_TIME, ka[0], kb[0], kb[1], int(KEEP_GAP), ka[2], kb[2]])
		assert_float(b[0]).override_failure_message("%s never closed in" % id).is_greater(0.0)
		if a[0] > 0.0:
			assert_float(b[0]).override_failure_message("%s not sooner" % id).is_less(a[0])
		assert_int(b[2]).override_failure_message("%s no chase dash" % id).is_greater(0)
		if kb[0] <= KEEP_GAP:
			continue  # 공격 거리에서 버팀 (위 KEEP_GAP)
		if kb[2] > 0.0:
			continue  # KITE_LIMIT 안에 따라붙음 (위 KITE_LIMIT)
		if ka[0] < CLOSE_GAP:
			assert_float(kb[0]).override_failure_message("%s kite gap (already close)" % id).is_less_equal(ka[0] + KITE_SLACK)
		else:
			assert_float(kb[0]).override_failure_message("%s kite gap" % id).is_less(ka[0])
