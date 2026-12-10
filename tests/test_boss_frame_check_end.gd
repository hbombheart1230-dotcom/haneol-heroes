extends GdUnitTestSuite
## 보스 틀 무력화 체크 끝내기 (검토 12-09): 필살이 기 모으기 중에 접히면(단계 넘김·광폭 외침) 체크도 조용히 끝 — 공짜 그로기·가짜 실패 없음.
## 체크 연출(BigBeatCueView)은 사라질 때 우두머리 메타를 지우고, 메타는 살아 있는지 본 뒤 꺼낸다. 우두머리가 체크 중 죽으면 덮개·당김이 곧바로 끝.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const FRAME := preload("res://data/combat/boss_frame.tres")

var player: Player
var sp: EnemySpawner
var now := 100.0
var _check0 := 0.0
## 시험에서 켜는 셈 길이 (const 자원 칸은 컴파일 때 굳어 FRAME.check_time이 0으로 읽힘).
const CHECK_TIME := 3.0
var _dodge0 := false


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 150)
	player.health.max = 200
	player.health.current = 200
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	_check0 = float(FRAME.get("check_time"))
	_dodge0 = bool(FRAME.get("pilsal_dodge"))
	FRAME.set("check_time", CHECK_TIME)  # 셈 막대 체크 (노량 틀과 같은 일반 길 — 1장 와키자카는 12-10부터 피하기 시험, test_boss_pilsal_dodge)
	FRAME.set("pilsal_dodge", false)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()
	FRAME.set("check_time", _check0)
	FRAME.set("pilsal_dodge", _dodge0)


func _armed() -> Array:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	var bb := BossBigBeat.attach(b, b.data.boss_feel.big_beat)
	b.health.current = int(b.health.max * 0.69)
	bb.tick(0.05)
	return [b, bb]


func test_abort_mid_check_ends_check_quietly() -> void:
	var r := _armed()
	var b: Enemy = r[0]
	var bb: BossBigBeat = r[1]
	assert_bool(BossBreakCheck.checking(b)).is_true()
	assert_object(BigBeatCueView.of(b)).is_not_null()
	var view := BigBeatCueView.of(b)
	b.attack.data = BOSS.patterns[0]  # 단계 넘김·광폭이 공격 목록을 갈아 끼움 → 필살 접힘
	bb.tick(0.05)
	assert_int(bb.state).is_equal(BossBigBeat.State.WAIT)
	assert_bool(BossBreakCheck.checking(b)).is_false()
	assert_bool(b.has_meta(BossBreakCheck.UNTIL)).is_false()
	assert_object(BigBeatCueView.of(b)).is_null()
	assert_bool(view.get_parent().is_queued_for_deletion()).is_true()
	assert_float(BossBreak.mult(b)).is_equal_approx(FRAME.armor, 0.001)  # 체크 갑옷도 풀림
	BossBreak.chip(b, b.poise.gauge_max * 2.0)  # 그 뒤 무력화는 휘청 (공짜 그로기 없음)
	assert_bool(BossBreak.broken(b)).is_true()
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_false()
	assert_float(b._stun_left).is_equal_approx(FRAME.plain_break_time, 0.01)
	now += CHECK_TIME + 0.1
	BossBreak.tick(b, 0.016)  # 시간이 지나도 실패 처리 없음 (UNTIL이 없다)
	assert_bool(b.has_meta(BossBreakCheck.UNTIL)).is_false()
	assert_bool(bb.clock.pending).is_true()  # 접힌 필살은 다시 걸린다


func test_view_meta_cleared_when_view_goes() -> void:
	var b: Enemy = _armed()[0]
	var view := BigBeatCueView.of(b)
	assert_object(view).is_not_null()
	view.get_parent().free()
	assert_bool(b.has_meta(BigBeatCueView.META)).is_false()
	var stale: Node2D = Node2D.new()
	b.set_meta(BigBeatCueView.META, stale)
	stale.free()
	assert_object(BigBeatCueView.of(b)).is_null()  # 사라진 것을 꺼내도 오류 없이 null + 지움
	assert_bool(b.has_meta(BigBeatCueView.META)).is_false()
	BigBeatCueView.succeed(b)  # 연출이 없어도 오류 없음
	BigBeatCueView.fail(b)
	BigBeatCueView.dismiss(b)


func test_boss_death_mid_check_ends_overlay_and_camera_now() -> void:
	var b: Enemy = _armed()[0]
	var view := BigBeatCueView.of(b)
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	view.cam = cam
	var pushed := BigBeatCueView.push(BigBeatCueView.PUSH, 0.35, 2.0, 0.0, cam)
	view._tw = pushed
	b.health.current = 0
	view._process(0.016)
	assert_bool(view.get_parent().is_queued_for_deletion()).is_true()
	assert_bool(b.has_meta(BigBeatCueView.META)).is_false()
	var back: Tween = cam.get_meta(&"zoom_tween")
	assert_object(back).is_not_same(pushed)  # 머물던 당김을 끊고 되돌리는 당김이 새로
	assert_bool(pushed.is_valid()).is_false()
	assert_bool(back.is_valid()).is_true()


func test_death_leaves_camera_to_finale() -> void:
	var b: Enemy = _armed()[0]
	var view := BigBeatCueView.of(b)
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	view.cam = cam
	view._tw = BigBeatCueView.push(BigBeatCueView.PUSH, 0.35, 2.0, 0.0, cam)
	var finale := cam.create_tween()
	finale.tween_interval(1.0)
	cam.set_meta(&"zoom_tween", finale)  # 마무리 줌이 카메라를 가져감
	b.health.current = 0
	view._process(0.016)
	assert_object(cam.get_meta(&"zoom_tween")).is_same(finale)
	assert_bool(view.get_parent().is_queued_for_deletion()).is_true()
