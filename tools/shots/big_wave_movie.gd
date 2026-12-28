extends "res://tools/sim/game_autopilot.gd"
## 큰 몸 뭉침·예고 겹침 전/후 영상 (사용자 12-28): 봇이 치르는 진짜 판에서 고른 물결을 SECS초 담는다. 같은 씨앗으로 HH_BIG_TURN=0 (전)과 비움 (후).
## 영웅 체력은 틱마다 채우고 큰 몸 체력은 절반 밑으로 안 내려가게 (끝까지 남게). 맞고 피하는 것은 그대로.
## --fixed-fps 60 --resolution 330x587 -s res://tools/shots/big_wave_movie.gd -- <출력 폴더> <무대> <물결 번호 1~5> <normal|hard|hell> [line]
##   물결 번호 0 = 대장전 (HH_AP_RUSH=1과 함께): 대장과 다른 큰 몸이 함께 가까이 있은 지 3초 뒤부터.
##   line = 줄 대형이 겨누기 시작할 때부터, 아니면 큰 몸 둘이 가까이 온 때부터. → <출력>/f_000.png… (초당 30장) + times.txt

const SECS := 13.0

var _a := PackedStringArray()
var _on := false
var _f := 0
var _n := 0
var _wait_t := 0.0
var _since := 0.0  # 큰 몸 둘이 가까이 있던 초 (넷째 물결의 이름 띠가 지난 뒤부터 담는다)
var _jumped := false
var _times := PackedStringArray()


func plan() -> Dictionary:
	return {"stage": _a[1], "difficulty": _a[3], "seeds": [11], "miss": [0.2], "speed": 1}


func _initialize() -> void:
	_a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(_a[0])
	seed(11)
	RenderingServer.frame_post_draw.connect(_grab)
	super()


func _clocks() -> void:
	super()
	GameTime.clock = Callable()  # 그림이 나오게 게임 시계만 비운다


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	var w: WaveRunner = m.spawner.waves
	var want := int(_a[2])
	if not _jumped and want > 2 and w and w.phase == WaveRunner.Phase.GAP:
		_jumped = true
		w.index = want - 2  # 다음에 시작하는 물결 = want
	var stand: bool = _a.size() > 4 and w and w.number() == want and w.phase != WaveRunner.Phase.GAP and m.state.is_playing()
	if stand:
		bot.player.set_move_input(Vector2.ZERO)  # 줄 영상: 영웅이 서 있어야 어디서부터 쏘는지 보인다 (봇은 줄 안으로 파고든다)
	else:
		super(m, bot, zh, tally, tap, miss, r)
	if paused or not m.state.is_playing():
		return
	bot.player.health.current = bot.player.health.max
	var near := 0
	var boss := false
	var aiming := false
	for e: Enemy in bot.enemies():
		if e.data == null:
			continue
		var shoved := maxf(float((e.get_meta(RanksShove.AT, [-INF]) as Array)[0]), float((e.get_meta(GiantSide.PUSHED, [-INF]) as Array)[0]))
		if _on and FightSense.now() - shoved < 0.5:  # 밀림 (RanksShove·GiantSide): 몇 번째 그림에서 어디 있었나
			print("[shove] f %d %s#%d t %.3f at %s cam %s frozen %s v %s" % [_n, e.data.id, e.get_instance_id() % 1000, FightSense.now() - shoved, Vector2i(e.global_position), Vector2i(root.get_camera_2d().get_screen_center_position()), e.is_frozen() or e.is_stunned(), Vector2i(e.velocity)])
		if _a.size() > 4 and e.formation != null:
			e.health.current = e.health.max  # 줄이 쏘기 전에 베이지 않게
		if BigCrowdTally.is_big(e):
			e.health.current = maxi(e.health.current, int(e.health.max * 0.5))
			boss = boss or e.data.is_boss
			near += int(e.global_position.distance_to(bot.player.global_position) < 380.0)
		aiming = aiming or (e.formation != null and e.attack != null and e.attack.state == EnemyAttack.State.WINDUP and e.global_position.distance_to(bot.player.global_position) < 480.0)
	if want == 0:
		_since += 1.0 / 60.0 if boss and near >= 3 else 0.0
		_wait_t += 1.0 / 60.0 if boss else 0.0
		if not _on and _f >= 0 and (_since > 3.0 or _wait_t > 70.0):
			_on = true
			print("[big-movie] boss starts after %.1fs big %d" % [_wait_t, near])
		return
	if _on or w == null or w.number() != want or w.phase == WaveRunner.Phase.GAP:
		return
	_wait_t += 1.0 / 60.0
	_since += 1.0 / 60.0 if near >= 2 else 0.0
	if (aiming if _a.size() > 4 else _since > 5.5) or _wait_t > 45.0:
		_on = true
		print("[big-movie] starts wave %d after %.1fs big %d" % [w.number(), _wait_t, near])


func _grab() -> void:
	if not _on:
		return
	_f += 1
	if _f % 2 != 0:
		return
	root.get_texture().get_image().save_png("%s/f_%03d.png" % [_a[0], _n])
	_times.append("%d" % (_n * 1000 / 30))
	_n += 1
	if _n < int(SECS * 30.0):
		return
	_on = false
	_f = -1000000
	var f := FileAccess.open(_a[0] + "/times.txt", FileAccess.WRITE)
	f.store_string("\n".join(_times))
	f.close()
	print("[big-movie] done %d" % _n)
	BossSim.reset_globals()
	quit()
