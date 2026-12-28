extends "res://tools/sim/game_autopilot.gd"
## 적장 대형 전/후 영상 (사용자 12-25 "너무 뭉쳐서 싸워"): 봇이 치르는 진짜 판에서 중장 무리 (3물결) 또는 대장 + 중장 하나를 SECS초 담는다.
## 같은 씨앗으로 HH_CMD_FORM=0 (전)과 비움 (후)을 따로 돌려 나란히 붙인다 (side_by_side_gif.py).
## 영웅 체력은 틱마다 채우고, 적장 체력은 절반 밑으로 안 내려가게 (끝까지 셋이 남게). 맞고 피하는 것은 그대로.
## --fixed-fps 60 --resolution 330x587 -s res://tools/shots/mid_formation_movie.gd -- <출력 폴더> <무대> <wave|boss>
##   → <출력>/f_000.png… + times.txt, 줄마다 [mid-pos] 틱 적장번호 x y 상태 그림이름 (떨림·미끄러짐을 수로 본다)

const SECS := 11.0

var _out := ""
var _kind := "wave"
var _on := false
var _n := -1
var _since_group := 0.0
var _jumped := false
var _lines := PackedStringArray()
var _foes: Array[Enemy] = []
var _hero: Node2D


func plan() -> Dictionary:
	return {"stage": OS.get_cmdline_user_args()[1], "seeds": [11], "miss": [0.2], "speed": 1}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	_kind = a[2] if a.size() > 2 else "wave"
	DirAccess.make_dir_recursive_absolute(_out)
	seed(11)
	RenderingServer.frame_post_draw.connect(_grab)
	super()


func _clocks() -> void:
	super()
	GameTime.clock = Callable()  # 그림이 나오게 게임 시계만 비운다


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	var w: WaveRunner = m.spawner.waves
	if not _jumped and _kind == "wave" and w and w.phase == WaveRunner.Phase.GAP:
		_jumped = true
		w.index = 2  # 다음에 시작하는 물결 = 4물결 (중장, 12-28)
	super(m, bot, zh, tally, tap, miss, r)
	if paused or not m.state.is_playing():
		return
	bot.player.health.current = bot.player.health.max
	_hero = bot.player
	_foes = []
	var boss: Enemy = null
	for e: Enemy in bot.enemies():
		if e.data and (e.data.is_boss or CommanderSpacing.spaces(e)):
			_foes.append(e)
			boss = e if e.data.is_boss else boss
			e.health.current = maxi(e.health.current, int(e.health.max * (0.85 if e.data.is_boss else 0.5)))
	if _on:
		return
	if _kind == "boss" and boss and boss.attack and boss.attack.strikes > 0 and _foes.size() < 2:
		var g: Array = []
		for wd: WaveData in w.data.waves:
			g = wd.elite_group if g.is_empty() else g
		var side := (boss.global_position - bot.player.global_position).normalized().rotated(0.9)
		(m.spawner as EnemySpawner).spawn_at(g[0] as EnemyData, bot.player.global_position + side * 300.0)
	if _foes.size() >= (2 if _kind == "boss" else 3):
		_since_group += 1.0 / 60.0
		if _since_group > 0.8:
			_on = true
			print("[mid-movie] starts, foes %s" % ", ".join(_foes.map(func(e: Enemy) -> String: return String(e.data.id))))


func _grab() -> void:
	if not _on:
		return
	_n += 1
	root.get_texture().get_image().save_png("%s/f_%03d.png" % [_out, _n])
	_lines.append("%d" % (_n * 1000 / 60))
	for e in _foes:
		if is_instance_valid(e):
			print("[mid-pos] %d %s_%d %.1f %.1f %.1f %.1f %d %s" % [_n, e.data.id, e.get_instance_id() % 1000, e.global_position.x, e.global_position.y,
				e.global_position.x - _hero.global_position.x, e.global_position.y - _hero.global_position.y, e.attack.state if e.attack else -1,
				"stun" if e.is_frozen() else "-"])
	if _n < int(SECS * 60.0):
		return
	_on = false
	var f := FileAccess.open(_out + "/times.txt", FileAccess.WRITE)
	f.store_string("\n".join(_lines))
	f.close()
	print("[mid-movie] done %d" % _n)
	BossSim.reset_globals()
	quit()
