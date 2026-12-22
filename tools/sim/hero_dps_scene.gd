extends "res://tools/sim/game_autopilot.gd"
## 손 틀 ↔ 실제 판 견주기, 실제 판 쪽 (12-22 메인 조건). main.tscn을 그대로 띄우고 엔진이 물리 틱마다 모든 노드를 돌린다
## (game_autopilot과 같은 길: 설정·시계·씨앗·CasterTicker). 대장 바로(BossRush)로 손 틀과 같은 표 줄의 경지·패를 게임 길로 입힌 뒤
## 생성기를 멈추고(우두머리·물결 없음) 손 틀과 같은 큰 허수아비 하나를 영웅 위 90px에 세운다. 영웅은 무적.
## 손 (손 틀 tests/hero_dps_rig.gd와 같은 규칙, 물리 틱 앞 physics_frame에서): 0.2초 탭, 3번 = counter_gap초마다 on_evade 뒤 0.15초 반격,
## 2번 = 준비되면 허수아비 쪽으로 정말 내닫기 (끝나고 0.4초 뒤 제자리), 4번 = full_charge_time 동안 탭·자동 평타 멈추고 모은 뒤 다 모아 냄.
## 출처는 두 판 같은 셈 (tests/hero_dps_spy.gd). 결과 [xcheck-scene] 줄.
## 두 모드: rig = 손 틀과 같게 (기술 멈춤 끔, 시간 배율 1로 고정) · game = 게임 그대로 (멈춤 켬, 배율 건드리지 않음 — 참고).
## 돌리기 (클라우드): gdunit.yml scripts=res://tools/sim/hero_dps_scene.gd, hh_env=HH_FIXED_FPS=60 (틱 하나 = 게임 1/60초).

const Spy := preload("res://tests/hero_dps_spy.gd")
const Ap := preload("res://tools/sim/game_autopilot.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER_PATH := "res://data/enemies/waegun_soldier.tres"
const FIRST := {"yi_sun_sin": "hansan_1592", "gwanggaeto": "manchuria_395", "sejong": "gyeongbokgung_1433", "shin_saimdang": "chochungdo"}
const SEEDS := [11, 23, 37]
const TICKS := 1800
const DT := 1.0 / 60.0
const TAP_GAP := 0.2
const COUNTER_GAP := 6.0
const COUNTER_LATE := 0.15
const BACK_AFTER := 0.4

## 한 판의 손 상태.
var _m: Node
var _p: Player
var _c: SkillCaster
var _atk: AutoAttack
var _d: Enemy
var _home := Vector2.ZERO
var _n := 0
var _tap_t := 0.0
var _charge_left := 0.0
var _next_threat := 0.0
var _counter_at := -1.0
var _dashing := false
var _back_at := -1.0
var _force_ts := true
var _extra := 0
var _choices := 0


func plan() -> Dictionary:
	return {"speed": 1}


func _run() -> void:
	print("[xcheck-scene] start fixed-fps %s" % OS.get_environment("HH_FIXED_FPS"))
	for mode in ["rig", "game"]:
		for id: String in FIRST:
			var sum := 0
			for s: int in SEEDS:
				sum += await _one_dummy(id, s, mode)
			print("[xcheck-scene-mean] mode=%s hero=%s total=%.0f" % [mode, id, float(sum) / SEEDS.size()])
	print("[xcheck-scene] done")
	BossRush.armed = false
	if current_scene:
		current_scene.queue_free()
	await _wait(5)
	BossSim.reset_globals()
	quit(0)


func _one_dummy(id: String, s: int, mode: String) -> int:
	_stage = FIRST[id]
	var hero_path := "res://data/heroes/%s.tres" % id
	_settings(hero_path)
	_game_seed = s
	await _ticks(300)
	_clocks()
	HitRecordLog.force = true  # TestToggles.enabled() → 대장 바로 켜짐 (RushAp와 같은 시험판 조건)
	BossRush.armed = true
	FightRng.seed_run(s)
	VfxRng.seed_for_test(s)
	_spawned = 0
	var st := load("res://data/stages/%s.tres" % _stage) as StageTheme
	var node := (load(MAIN) as PackedScene).instantiate()
	if "rng" in node:
		(node.rng as RandomNumberGenerator).seed = s + 17
	if "stages" in node and not node.stages.has(st):
		node.stages.append(st)
	change_scene_to_node(node)
	var guard := 0
	while current_scene != node and guard < 600:
		guard += 1
		await physics_frame
	await _ticks(3)
	_m = current_scene
	if _m == null or _m.player == null or _m.state == null or not _m.state.is_playing():
		print("[xcheck-scene] hero=%s seed=%d NOSTART" % [id, s])
		return 0
	_m.spawner.process_mode = Node.PROCESS_MODE_DISABLED  # 우두머리·물결 없음 (대장 바로 기다림에서 멈춤)
	_p = _m.player
	_c = _p.get_node("SkillCaster") as SkillCaster
	_atk = _p.get_node("AutoAttack") as AutoAttack
	_c.set_physics_process(false)
	var ticker := Ap.CasterTicker.new()
	ticker.caster = _c
	ticker.k = 1
	ticker.g0 = _g0
	_p.add_child(ticker)
	_p.move_child(ticker, _c.get_index() + 1)
	var tc := _m.get_node_or_null("TouchController")
	if tc:
		tc.process_mode = Node.PROCESS_MODE_DISABLED
	_force_ts = mode == "rig"
	_c.hit_stop_enabled = mode != "rig"
	_p.grant_invulnerability(100000.0)
	_clear_others()
	_d = _dummy(s)
	var spy = Spy.new()
	spy.install(_c)
	spy.watch(_d)
	_reset_hand()
	var level: int = _m.progress.level if _m.progress else -1
	var picked: int = _m.build.picked.size() if _m.build else -1
	var e0: float = _m.state.elapsed
	var step := func() -> void:
		spy.ensure()
		_step()
	physics_frame.connect(step)
	while _n < TICKS and is_instance_valid(_p):
		if _m.is_choosing():
			_choices += 1
			_m.seal_choice.pick(0)
		await physics_frame
	physics_frame.disconnect(step)
	var dealt: int = _d.health.max - _d.health.current if is_instance_valid(_d) else -1
	print("[xcheck-scene] mode=%s hero=%s stage=%s seed=%d ticks=%d elapsed=%.2f total=%d spy=%d level=%d picked=%d atk=%d hp=%d extra=%d choices=%d | %s" % [
		mode, id, _stage, s, _n, _m.state.elapsed - e0, dealt, spy.total(), level, picked,
		int(_atk.data.melee_damage) if _atk.data else -1, _p.health.max, _extra, _choices, spy.shares()])
	spy.uninstall()
	_atk.set_physics_process(true)
	Engine.time_scale = 1.0
	BossRush.armed = false
	return dealt


## 손 틀 dummy()와 같은 허수아비 (main 아래 — 생성기 아래면 같이 멈춘다).
func _dummy(s: int) -> Enemy:
	var d := (ResourceLoader.load(SOLDIER_PATH, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData).duplicate() as EnemyData
	d.max_hp = 1000000
	d.move_speed = 0.0
	d.attack = null
	d.knockback_scale = 0.0
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	e.target = _p
	e.ai_seed = s
	_m.add_child(e)
	e.global_position = _p.global_position + Vector2(0, -90)
	return e


## 허수아비 말고 다른 적이 생기면 지운다 (센 수는 extra).
func _clear_others() -> void:
	for n in get_nodes_in_group(Enemy.GROUP):
		if n != _d and is_instance_valid(n) and not n.is_queued_for_deletion():
			_extra += 1
			n.queue_free()


func _reset_hand() -> void:
	_n = 0
	_tap_t = 0.0
	_charge_left = 0.0
	_next_threat = COUNTER_GAP * 0.5
	_counter_at = -1.0
	_dashing = false
	_back_at = -1.0
	_extra = 0
	_choices = 0
	_home = _p.global_position


## 물리 틱 하나 (노드들의 _physics_process 바로 전). 손 틀 run()과 같은 순서의 손.
func _step() -> void:
	if not is_instance_valid(_p) or not is_instance_valid(_d) or _m.is_choosing():
		return
	_n += 1
	var t := _n * DT
	if _force_ts:
		Engine.time_scale = 1.0
	_clear_others()
	_dash_back(t)
	_skills(t)
	_tap_t -= DT
	if _tap_t <= 0.0 and _charge_left <= 0.0:
		_tap_t = TAP_GAP
		_c.combo_tap()
	_atk.set_physics_process(_charge_left <= 0.0)


func _skills(t: float) -> void:
	if _charge_left > 0.0:
		_charge_left -= DT
		if _charge_left <= 0.0:
			_face()
			_c.cast(SkillCaster.Slot.CHARGE, 1.0)
		return
	if t >= _next_threat:
		_next_threat += COUNTER_GAP
		_c.on_evade()
		_counter_at = t + COUNTER_LATE
	if _counter_at >= 0.0 and t >= _counter_at:
		_counter_at = -1.0
		if _c.is_counter_open():
			_face()
			_c.cast(SkillCaster.Slot.COUNTER)
			return
	if _c.kit.dash and _c.is_ready(SkillCaster.Slot.DASH) and not _dashing and _back_at < 0.0:
		_face()
		_dashing = _p.request_dash(_p.facing)
	elif _c.kit.charge and _c.is_ready(SkillCaster.Slot.CHARGE):
		_charge_left = maxf(_c.kit.full_charge_time, DT)


func _dash_back(t: float) -> void:
	if _dashing and not _p.is_dashing():
		_dashing = false
		_back_at = t + BACK_AFTER
	if _back_at >= 0.0 and t >= _back_at:
		_back_at = -1.0
		_p.global_position = _home


func _face() -> void:
	var to: Vector2 = _d.global_position - _p.global_position
	if to.length_squared() > 1.0:
		_p.facing = to.normalized()
