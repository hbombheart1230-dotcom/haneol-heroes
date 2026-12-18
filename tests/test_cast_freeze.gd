extends GdUnitTestSuite
## 맞은 적만 멈춤 + 기술 한 번 = 멈칫 한 번 (CastFreeze, 12-18 사용자 승인: 무리에 기술을 넣어도 허공과 같은 멈칫).

var _t := 0


func before_test() -> void:
	_t = 10000
	GameTime.reset_all()
	GameTime.clock = func() -> int: return _t


func after_test() -> void:
	GameTime.reset_all()
	GameTime.clock = Callable()


func test_file_values() -> void:
	var d := load(CastFreezeData.PATH) as CastFreezeData
	assert_bool(d.global_hit_stop).is_false()
	assert_float(d.cap_s).is_equal_approx(0.08, 0.0001)
	var feel := load("res://data/feel/combat_feel.tres") as CombatFeelData
	assert_float(feel.hit_freeze).is_between(0.06, 0.09)  # 맞은 적 제 몸 멈춤 60~90ms
	assert_float(feel.hit_freeze_heavy).is_between(0.06, 0.09)


## 이름 없는 타격 멈춤(타마다·처치·강타)은 화면을 멈추지 않는다 — 맞은 적만 멈춘다.
func test_plain_hit_stop_does_not_freeze_world() -> void:
	GameTime.stop(get_tree(), 0.1, 0.05)
	assert_bool(GameTime.is_stopped()).is_false()
	assert_float(Engine.time_scale).is_equal_approx(1.0, 0.001)


## 이름 붙은 순간은 기술 밖에선 그대로.
func test_named_stop_outside_cast_is_whole() -> void:
	GameTime.stop(get_tree(), 0.2, 0.05, 0.0, true)
	assert_bool(GameTime.is_stopped()).is_true()
	_t += 190
	assert_bool(GameTime.is_stopped()).is_true()


## 기술 중: 첫 이름 붙은 멈춤만, 80ms까지. 두 번째는 건너뜀.
func test_once_per_cast_and_capped() -> void:
	var d := CastFreezeData.get_default()
	var tok := CastFreeze.open(GameTime.now_ms(), d)
	GameTime.stop(get_tree(), 0.2, 0.05, 0.0, true)
	assert_bool(GameTime.is_stopped()).is_true()
	_t += 90
	assert_bool(GameTime.is_stopped()).is_false()  # 80ms에서 잘림
	GameTime.stop(get_tree(), 0.15, 0.05, 0.0, true)
	assert_bool(GameTime.is_stopped()).is_false()  # 같은 기술의 두 번째
	CastFreeze.end(tok, GameTime.now_ms(), d)
	_t += int(d.tail_s * 1000.0) + 10
	GameTime.stop(get_tree(), 0.1, 0.05, 0.0, true)
	assert_bool(GameTime.is_stopped()).is_true()  # 기술이 끝난 뒤엔 다시 그대로


## 새 기술은 새 몫.
func test_new_cast_new_allowance() -> void:
	var d := CastFreezeData.get_default()
	CastFreeze.open(GameTime.now_ms(), d)
	assert_float(CastFreeze.allow(GameTime.now_ms(), 0.05, d)).is_equal_approx(0.05, 0.0001)
	assert_float(CastFreeze.allow(GameTime.now_ms(), 0.05, d)).is_equal(0.0)
	CastFreeze.open(GameTime.now_ms(), d)
	assert_float(CastFreeze.allow(GameTime.now_ms(), 0.3, d)).is_equal_approx(d.cap_s, 0.0001)


## 기술 밖 일(맞음·우두머리·구역)과 평타는 기술 규칙에 들지 않는다.
func test_world_and_basic_pass() -> void:
	var d := CastFreezeData.get_default()
	CastFreeze.open(GameTime.now_ms(), d)
	GameTime.stop(get_tree(), 0.05, 0.05, 0.0, true)  # 기술 몫을 씀
	GameTime.stop_world(get_tree(), 0.3, 0.05)
	assert_bool(GameTime.is_stopped()).is_true()
	_t += 250
	assert_bool(GameTime.is_stopped()).is_true()  # 잘리지 않음
	GameTime.reset()
	CastFreeze.open(GameTime.now_ms(), d)
	GameTime.stop(get_tree(), 0.05, 0.05, 0.0, true)
	CastFreeze.basic_begin()
	assert_float(CastFreeze.allow(GameTime.now_ms(), 0.2, d)).is_equal_approx(0.2, 0.0001)
	CastFreeze.basic_end()


## 안전 상한: 끝 알림이 없어도 window_s 뒤엔 닫힌다.
func test_window_expires() -> void:
	var d := CastFreezeData.get_default()
	CastFreeze.open(GameTime.now_ms(), d)
	_t += int(d.window_s * 1000.0) + 1
	assert_bool(CastFreeze.is_open(GameTime.now_ms())).is_false()
	assert_float(CastFreeze.allow(GameTime.now_ms(), 0.2, d)).is_equal_approx(0.2, 0.0001)


## 명중 소리: 한 프레임에 한 번 (큰 타격 확인음도 한 번).
func test_hit_sound_once_per_frame() -> void:
	assert_int(FeedbackAudio.hit_parts(900001, false)).is_equal(1)
	assert_int(FeedbackAudio.hit_parts(900001, false)).is_equal(0)
	assert_int(FeedbackAudio.hit_parts(900001, true)).is_equal(2)
	assert_int(FeedbackAudio.hit_parts(900001, true)).is_equal(0)
	assert_int(FeedbackAudio.hit_parts(900002, true)).is_equal(3)


## 평타 안에서 이어 나간 기술도 기술 규칙: 평타 표시를 내려 두는 동안엔 한 번·cap.
func test_cast_inside_basic_follows_cast_rule() -> void:
	var d := CastFreezeData.get_default()
	CastFreeze.basic_begin()
	CastFreeze.open(GameTime.now_ms(), d)
	var was := CastFreeze.suspend_basic()
	assert_float(CastFreeze.allow(GameTime.now_ms(), 0.2, d)).is_equal_approx(d.cap_s, 0.0001)
	assert_float(CastFreeze.allow(GameTime.now_ms(), 0.2, d)).is_equal(0.0)
	CastFreeze.resume_basic(was)
	assert_float(CastFreeze.allow(GameTime.now_ms(), 0.2, d)).is_equal_approx(0.2, 0.0001)  # 평타로 돌아오면 그대로
	CastFreeze.basic_end()


## 시전 직전 멈칫(4타 누르는 순간)과 그 기술의 멈춤은 합쳐 한 번.
func test_pre_open_shares_the_cast() -> void:
	var d := CastFreezeData.get_default()
	CastFreeze.pre_open(GameTime.now_ms(), d)
	assert_float(CastFreeze.allow(GameTime.now_ms(), 0.1, d)).is_equal_approx(0.08, 0.0001)
	var tok := CastFreeze.open(GameTime.now_ms(), d)
	assert_float(CastFreeze.allow(GameTime.now_ms(), 0.16, d)).is_equal(0.0)
	CastFreeze.end(tok, GameTime.now_ms(), d)
