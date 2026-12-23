extends RefCounted
## 무력화 체크 받아치기 창 시험의 공통 도우미 (test_boss_check_windows·test_boss_check_window_hits가 하나씩 들고 쓴다;
## 파일 300줄 검토로 나눔). 스위트가 아니다. 영웅·소환기는 스위트 아래에 만들고 스위트의 auto_free로 지운다.
## 시계: EnemyAttack.clock이 이 도우미의 now를 읽는다 (스위트 after_test가 비운다).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const FRAME := preload("res://data/combat/boss_frame.tres")
const SHOVE := preload("res://data/combat/check_shove_attack.tres")  # 셈 시작 밀치기 (기본 틀엔 없음, 19.2 그대로)

var player: Player
var sp: EnemySpawner
var now := 100.0


## 12-13부터 기본은 무력화 막대 A — 이 묶음(셈 창·창 안 맞음)은 흰 창을 본다: 쓰는 틀의 check_simple_bar를 끄고 teardown에서 되돌린다.
static var _bars: Array[BossFrameData] = []


static func _windows(f: BossFrameData) -> void:
	if f and f.check_simple_bar:
		f.check_simple_bar = false
		_bars.append(f)


func setup(suite: GdUnitTestSuite) -> void:
	_windows(FRAME)
	player = suite.auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	suite.add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 100)
	player.health.max = 200
	player.health.current = 200
	sp = suite.auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	suite.add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


static func teardown() -> void:
	for f in _bars:
		f.check_simple_bar = true
	_bars.clear()
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()
	GameTime.reset_all()  # 끌기·묶기의 멈춤(BossPresence.on_control, 0.05배)을 여기서 푼다: 남기면 엔진의 물리 틀 길이가 느린 채 다음 스위트로 넘어간다 (12-24)
	var tree := Engine.get_main_loop() as SceneTree
	for n in tree.root.get_children():  # 위 띠 글 층: 게임에선 장면과 함께 지워지지만 시험엔 장면이 없어 뿌리에 남는다
		if n is CanvasLayer and n.get_child_count() > 0 and n.get_child(0) is BigBeatCueView:
			n.free()


func boss(d: EnemyData = BOSS) -> Enemy:
	var b: Enemy = sp.spawn_at(d, Vector2.ZERO)
	_windows(BossFrame.of(b))
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	return b


## finish_shove: 셈 시작 밀치기를 친 것으로 끝내고 뒤로 내닫기까지 (밀치기 자체를 보는 시험은 false).
func armed(b: Enemy, finish_shove := true) -> BossBigBeat:
	var bb := BossBigBeat.attach(b, b.data.boss_feel.big_beat)
	b.health.current = int(b.health.max * 0.69)
	bb.tick(0.05)
	if finish_shove and b.has_meta(BossCheckWindows.BACK_PENDING):
		bb.tick(0.01)  # 밀치기 예고 동안 큰 박자가 한 틱 (게임은 매 틱)
		Brace.on_strike(b)
		b.attack.state = EnemyAttack.State.READY  # 친 뒤 준비로 (물리 없이)
		Brace.restore_if_dropped(b)  # 게임은 매 틱 (BossFrame.tick)
		BossBreakCheck.tick(b)
	return bb


## 뒤로 내닫기가 끝나고 셈 min_at초 뒤, 영웅이 창 거리 안이면 창을 연다.
func open_by_approach(b: Enemy) -> void:
	b.remove_meta(BossFrameStep.STEP)  # 뒤로 내닫기 끝 (물리 없이)
	player.global_position = b.global_position + Vector2(0, FRAME.check_window_reach - 10.0)
	now += FRAME.check_window_gap + 0.01
	BossBreakCheck.tick(b)
