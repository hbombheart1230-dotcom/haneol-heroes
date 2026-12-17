extends GdUnitTestSuite
## 시험판 6 하데스 비교 안 A (build/plan/morning/hades_move_2026-11-30.md): 달릴 때 몸무게(MoveBody), 걸음 먼지·발소리 박자,
## 잡몹 속도, 탄이 화면 끝까지(ScreenCull).

const DT := 1.0 / 60.0
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]

var _cam: Camera2D


## 짧은 던지기 (사격이지만 사거리가 이 이하 — 대마도 그물): 탄 속도 400~900, 걷기는 떼 규칙.
const THROW_RANGE := 400.0

func after_test() -> void:
	if is_instance_valid(_cam):
		_cam.free()


func _body() -> MoveBody:
	return MoveBody.new(MoveBodyData.new())


## dur초 동안 input·vel로 굴리며 가장 큰 기울기(도, 부호 유지)를 돌려준다.
func _run(b: MoveBody, dur: float, input: bool, vel: Vector2) -> float:
	var peak := 0.0
	var t := 0.0
	while t < dur:
		t += DT
		b.tick(DT, input, vel, 380.0, 4.0, false)
		var d := rad_to_deg(b.lean())
		if absf(d) > absf(peak):
			peak = d
	return peak


func test_start_leans_forward_and_stop_leans_back() -> void:
	var b := _body()
	var start := _run(b, 0.14, true, Vector2(380, 0))
	assert_float(start).is_greater(5.0)  # 오른쪽으로 가면 오른쪽으로 숙임
	assert_float(rad_to_deg(b.lean())).is_equal_approx(0.0, 0.5)  # 끝나면 바로 섬
	var stop := _run(b, 0.18, false, Vector2(380, 0))
	assert_float(stop).is_less(-4.0)  # 손을 떼면 뒤로 젖혀 버팀
	var left := _body()
	assert_float(_run(left, 0.14, true, Vector2(-380, 0))).is_less(-5.0)  # 왼쪽은 반대로


func test_slow_release_does_not_lean_back() -> void:
	var b := _body()
	_run(b, 0.5, true, Vector2(100, 0))
	assert_float(_run(b, 0.18, false, Vector2(100, 0))).is_equal_approx(0.0, 0.01)  # 최고 속도의 반도 안 되면 젖히지 않음


func test_steps_bob_and_squash_only_while_running() -> void:
	var b := _body()
	_run(b, 1.0, true, Vector2(380, 0))
	assert_int(b.steps).is_between(3, 4)  # 초당 4걸음 (실수 더하기라 끝 걸음은 3 또는 4)
	b.phase = 0.5
	assert_float(b.offset().y).is_less(-2.0)  # 걸음 사이 떠오름
	b.phase = 0.01
	assert_float(b.squash().y).is_less(1.0)  # 디딘 순간 눌림
	b.tick(DT, false, Vector2.ZERO, 380.0, 4.0, false)
	assert_vector(b.squash()).is_equal(Vector2.ONE)  # 서면 눌림도 떠오름도 없음 (서서 찌그러진 채 남지 않게)
	assert_float(b.offset().y).is_equal(0.0)
	b.tick(DT, true, Vector2(380, 0), 380.0, 4.0, true)
	assert_vector(b.squash()).is_equal(Vector2.ONE)  # 내닫는 중에도 없음


func test_step_rate_and_shared_threshold() -> void:
	assert_float(MoveBody.step_rate(null, 1.0, 2)).is_equal_approx(4.0, 0.001)  # 시트 없으면 0.5초 한 바퀴
	var md := MoveBodyData.default()
	for id in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		assert_float(st.step_fx.min_speed).override_failure_message(id).is_equal(md.min_ratio)  # 먼지·발소리와 몸 떠오름 박자가 같다
		assert_str(String(st.step_fx.step_sfx)).is_equal("step")
	assert_bool(SfxSynth.DURATIONS.has(&"step")).is_true()


func test_heroes_run_animation_less_slowed() -> void:
	for id in HEROES:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_float(h.run_anim_scale).override_failure_message(id).is_greater_equal(0.8)


func test_trash_speed_ratio_near_hades() -> void:
	var hero := (load("res://data/heroes/sejong.tres") as HeroData).move_speed
	for id in ["waegun_soldier", "archer", "waegun_heavy", "jurchen_soldier", "cc_mouse"]:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_float(e.move_speed / hero).override_failure_message(id).is_between(0.35, 0.62)  # 하데스 깡패 0.46·떼 0.56, 예전 한얼 0.19~0.35, 안 A 0.28~0.5 → 안 26 (시험판 8 "몹 이속 더 올려도 돼")
	# 우두머리 걷기·쫓기 속도는 상한 없음 (사용자 12-09 "광개토보다 빨라도 돼 규칙 지워" — 22b12e1f·2a523cfb의 '가장 느린 영웅보다 빠르지 않음' 지움).


func test_shots_fast_and_to_edge_by_default() -> void:
	for id in HEROES:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_float(h.attack.ranged_speed).override_failure_message(id).is_greater_equal(1300.0)
		assert_bool(h.attack.ranged_to_edge).is_true()
	var shots := 0
	for f in _tres_under("res://data/enemies"):  # 적 탄 속도는 코드 기본값이 아니라 .tres에 (Codex e0b4940e·60a07527): 행동·뽑기 폴더까지
		var found: Array[EnemyAttackData] = []
		_attacks_in(load(f), found, {})  # attack·patterns·행동 덮어쓰기·우두머리 단계·follow_up 이음까지
		for a in found:
			if a.kind == EnemyAttackData.Kind.SHOOT and not _answer_shot(a):
				shots += 1
				assert_str(_slow_shot(a)).override_failure_message("%s %s" % [f, a.resource_path]).is_empty()
	assert_int(shots).is_greater(10)  # 걷기가 제대로 돌았나 (사격 자원이 여럿)
	assert_bool(EnemyAttackData.new().projectile_to_edge).is_true()



## 필살 답 탄만 빼기 (메인 승인 12-17): 읽고 내닫기로 되받아치게 일부러 느림 (오시와케 신호 불화살). 그 폴더만 — 다른 대장·적 탄은 다 잰다.
const ANSWER_DIR := "res://data/combat/pilsal_answer/"


static func _answer_shot(a: EnemyAttackData) -> bool:
	return a.resource_path.begins_with(ANSWER_DIR)


## 빠르기 문제 (빈 글 = 괜찮음): 짧게 던지는 것 (대마도 그물)은 느리게 날아 보이는 맛 (적 다양화 12-08).
static func _slow_shot(a: EnemyAttackData) -> String:
	var throw := a.projectile_range <= THROW_RANGE
	var lo := 400.0 if throw else 650.0
	return "" if a.projectile_speed >= lo and a.projectile_speed <= 900.0 else "speed %.0f not in %.0f~900" % [a.projectile_speed, lo]


func test_answer_skip_is_narrow() -> void:
	var slow := EnemyAttackData.new()
	slow.kind = EnemyAttackData.Kind.SHOOT
	slow.projectile_range = THROW_RANGE + 200.0
	slow.projectile_speed = 300.0
	assert_bool(_answer_shot(slow)).is_false()  # 길 없는 (또는 다른 폴더의) 느린 탄은 빼지 않고
	assert_str(_slow_shot(slow)).is_not_empty()  # 여전히 걸린다
	slow.take_over_path("res://data/enemies/boss_modes/x_pilsal_answer_like.tres")
	assert_bool(_answer_shot(slow)).is_false()  # 이름에 pilsal_answer가 들어가도 그 폴더가 아니면 잰다
	var ans := (load(ANSWER_DIR + "oshiwake_fire_arrow.tres") as Resource)
	assert_object(ans).is_not_null()
	var found: Array[EnemyAttackData] = []
	_attacks_in(ans, found, {})
	var shot := false
	for a in found:
		if a.kind == EnemyAttackData.Kind.SHOOT:
			shot = true
			assert_bool(_answer_shot(a)).is_true()
	assert_bool(shot).is_true()

func test_screen_cull_without_camera_keeps_old_reach() -> void:
	var n: Node2D = auto_free(Node2D.new())
	add_child(n)
	assert_bool(ScreenCull.done(n, Vector2.ZERO, 0.5, 1.0, true)).is_false()
	assert_bool(ScreenCull.done(n, Vector2.ZERO, 1.0, 1.0, true)).is_true()  # 카메라 없음 = 예전처럼 정한 거리에서 끝


func test_screen_cull_flies_on_while_on_screen() -> void:
	_cam = Camera2D.new()
	add_child(_cam)
	_cam.make_current()
	var n: Node2D = auto_free(Node2D.new())
	add_child(n)
	assert_bool(ScreenCull.on_screen(n, Vector2.ZERO, 60.0)).is_true()
	assert_bool(ScreenCull.done(n, Vector2.ZERO, 1.0, 1.0, true)).is_false()  # 화면 안: 계속
	assert_bool(ScreenCull.done(n, Vector2.ZERO, 1.0, 1.0, false)).is_true()  # 끄면 예전대로
	assert_bool(ScreenCull.done(n, Vector2(9000, 0), 1.0, 1.0, true)).is_true()  # 화면 밖: 끝
	assert_bool(ScreenCull.done(n, Vector2.ZERO, ScreenCull.HARD_CAP, 1.0, true)).is_true()  # 넉넉한 끝


func test_enemy_arrow_reaches_the_screen_edge() -> void:
	_cam = Camera2D.new()
	add_child(_cam)
	_cam.make_current()
	var a: EnemyArrow = auto_free(EnemyArrow.new())
	add_child(a)
	var d := EnemyAttackData.new()
	d.projectile_range = 300.0  # 넉넉한 끝(HARD_CAP 배)이 화면 끝(카메라 원점에서 반 폭 + 여백)보다 멀게
	a.setup(null, Vector2.ZERO, d)
	a.direction = Vector2.RIGHT
	var alive := 0
	for i in 600:
		if a.step(DT):
			break
		alive += 1
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	assert_float(a.global_position.x).is_greater(view.end.x)  # 정한 300px이 아니라 화면 끝 밖까지
	assert_float(a.traveled).is_greater(300.0)


## MoveBody.reset (Player.halt가 부름): 숙임·젖힘·걸음이 처음으로 (Codex e0b4940e). 영웅째로는 test_base_weight.
func test_reset_clears_lean_and_steps() -> void:
	var b := _body()
	_run(b, 0.3, true, Vector2(300, 0))
	b.tick(DT, false, Vector2(300, 0), 300.0, 4.0, false)  # 손 뗌 → 젖힘 시작
	assert_float(absf(b.lean())).is_greater(0.0)
	b.reset()
	assert_float(b.lean()).is_equal(0.0)
	assert_vector(b.offset()).is_equal(Vector2.ZERO)
	assert_vector(b.squash()).is_equal(Vector2.ONE)


## r 안에 닿는 모든 EnemyAttackData (속성·배열·사전을 따라 내려감, 한 번 본 자원은 건너뜀).
func _attacks_in(v: Variant, out: Array[EnemyAttackData], seen: Dictionary) -> void:
	if v is Array:
		for x in v:
			_attacks_in(x, out, seen)
	elif v is Dictionary:
		for x in v.values():
			_attacks_in(x, out, seen)
	elif v is Resource and not (v is Script) and not seen.has(v.get_instance_id()):
		seen[v.get_instance_id()] = true
		if v is EnemyAttackData:
			out.append(v)
		for prop in v.get_property_list():
			if prop.usage & PROPERTY_USAGE_STORAGE and (prop.type == TYPE_OBJECT or prop.type == TYPE_ARRAY or prop.type == TYPE_DICTIONARY):
				_attacks_in(v.get(prop.name), out, seen)


func _tres_under(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_tres_under(dir.path_join(d)))
	return out


const GALLOP := preload("res://data/enemies/feel/gallop_behaviour.tres")


## 잡몹 속도 규칙 (B6 시험판 9, 메인 결정 B 2026-12-01): 떼(병사·무거운·떼)는 안 A의 1.3배로 빨리 몰려오고,
## 특수 공격수(제 공격이 쏘기·돌진인 것, 장·북잡이·뿔피리)는 안 A 속도 — 빨라진 궁수·돌진꾼이 예고를 더 자주 걸어 피하는 봇도 지던 것.
func test_crowd_fast_special_attackers_at_plan_a_speed() -> void:
	for id in ["waegun_soldier", "jurchen_soldier", "cc_mouse"]:
		assert_float((load("res://data/enemies/%s.tres" % id) as EnemyData).move_speed).override_failure_message(id).is_greater_equal(220.0)
	var checked := 0
	for f in DirAccess.get_files_at("res://data/enemies"):
		if not f.ends_with(".tres"):
			continue
		var e := load("res://data/enemies/" + f) as EnemyData
		if e == null or e.move_speed <= 90.0 or e.is_boss:
			continue  # 서 있는 것, 우두머리 (우두머리는 정체성 속도 — test_trash_speed_ratio_near_hades)
		if e.behaviour == GALLOP:
			continue  # 질주 기마 (적 생기 12-09): 돌진은 지나쳐 달리는 패스, 빠르기는 말 빠르기 (19.2d의 260 그대로, 떼 속도)
		var found: Array[EnemyAttackData] = []  # 제 공격·패턴만: 행동 덮어쓰기(여진 병사·무거운의 돌진 행동)와 성질은 떼로 둠
		_attacks_in([e.attack, e.patterns], found, {})  # (B2에서 이들까지 되돌리면 우두머리·세종 엄폐 시험이 나빠져 B1로 감)
		var special := f.contains("captain") or f.contains("drummer") or f.contains("horn")
		for a in found:  # 짧게 던지는 졸병(사거리 THROW_RANGE 이하)은 떼로 둔다 — 던지려면 다가와야 한다 (적 다양화 12-08)
			var throw := a.kind == EnemyAttackData.Kind.SHOOT and a.projectile_range <= THROW_RANGE
			special = special or (a.kind == EnemyAttackData.Kind.SHOOT and not throw) or a.kind == EnemyAttackData.Kind.CHARGE
		if special:
			checked += 1
			assert_float(e.move_speed).override_failure_message(f).is_less_equal(150.0)
	assert_int(checked).override_failure_message("특수 공격수를 하나도 못 찾음 — 빈 검사로 통과하면 안 된다").is_greater(10)  # 지금 19종
