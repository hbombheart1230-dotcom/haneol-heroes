extends "res://tools/sim/ap/crowd_run.gd"
## 졸병 교통정리 전/후 영상 (사용자 12-25 "규칙없이 다 달려들어서 그러네 교통정리해"): 봇이 치르는 진짜 판의 화면 그대로 SECS초.
## 같은 씨앗으로 HH_AP_CROWD=off (전)과 비움 (후)을 따로 돌려 나란히 붙인다. 차례가 되어 들어온 무리의 졸병 머리 위에 '앞' (영상에만).
## --fixed-fps 60 --resolution 540x1260 -s res://tools/shots/crowd_ring_movie.gd -- <출력 폴더> <무대> [대장이면 boss, 물결이면 w4]
## 0.5초마다 [ring-dot] 줄: 영웅에서 본 졸병 자리 (위에서 본 그림용), 이웃 거리, 겹친 쌍, 처치 수
## 영웅 체력은 틱마다 채우고 대장 체력은 60% 밑으로 안 내려간다. 맞고 피하는 것은 그대로.

const SECS := 12.0
const NEED := 7  # 330px 안 졸병이 이만큼이면 찍기 시작

var _out := ""
var _boss_kind := false
var _wave := 0  # 0 = 아무 물결
var _on := false
var _state: GameState
var _bot: StageSim
var _n := -1
var _lines := PackedStringArray()
var _marks: Marks


class Marks extends Node2D:
	var font: Font = load("res://assets/fonts/DeogonPrincess.ttf")

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		for x in get_tree().get_nodes_in_group(Enemy.GROUP):
			var e := x as Enemy
			if e and e.brain and GruntSquads.is_inside(e._seed_id()) and not e.health.is_dead():
				draw_string_outline(font, e.global_position + Vector2(-9, -62), "앞", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 6, Color(0.1, 0.1, 0.1))
				draw_string(font, e.global_position + Vector2(-9, -62), "앞", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1, 0.95, 0.8))


func plan() -> Dictionary:
	return {"stage": OS.get_cmdline_user_args()[1], "seeds": [11], "miss": [0.2], "speed": 1}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	_boss_kind = a.size() > 2 and a[2] == "boss"
	_wave = int(a[2].substr(1)) if a.size() > 2 and a[2].begins_with("w") else 0
	DirAccess.make_dir_recursive_absolute(_out)
	seed(11)
	RenderingServer.frame_post_draw.connect(_grab)
	super()


func _clocks() -> void:
	super()
	GameTime.clock = Callable()  # 그림이 나오게 게임 시계만 비운다


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	super(m, bot, zh, tally, tap, miss, r)
	if paused or not m.state.is_playing():
		return
	bot.player.health.current = bot.player.health.max
	if _marks == null:
		_marks = Marks.new()
		_marks.z_index = 4000
		_marks.z_as_relative = false
		m.add_child(_marks)
	var near := 0
	var boss := false
	for e: Enemy in bot.enemies():
		if e.data and e.data.is_boss:
			boss = true
			e.health.current = maxi(e.health.current, int(e.health.max * 0.6))
		elif CrowdTally.tier(e) == "tr" and e.global_position.distance_to(bot.player.global_position) < 330.0:
			near += 1
	if not _on and _n < 0 and near >= NEED and boss == _boss_kind and (_wave == 0 or m.spawner.waves.number() == _wave):
		_bot = bot
		_state = m.state
		_on = true
		print("[ring-movie] starts, near %d t %.1f" % [near, m.state.elapsed])


func _dots() -> void:
	var hero := _bot.player.global_position
	var list: Array = _bot.enemies().filter(func(e: Enemy) -> bool: return e.data and not e.health.is_dead() and e.global_position.distance_to(hero) < 700.0)
	var at := []
	for e: Enemy in list:
		var d := e.global_position - hero
		var kind := "form" if e.formation else ("big" if CrowdTally.tier(e) != "tr" else ("shot" if not e.brain or not e.brain.melee else ("in" if GruntSquads.is_inside(e._seed_id()) or not e.brain.in_squad() else "wait")))
		at.append([e._seed_id(), roundi(d.x), roundi(d.y), kind, roundi(e.velocity.length())])
	var gap := CrowdTally.spacing(list.filter(func(e: Enemy) -> bool: return CrowdTally.tier(e) == "tr" and e.global_position.distance_to(hero) < 400.0))
	print("[ring-dot] %s" % JSON.stringify({"t": _n / 60.0, "kills": _state.kills, "hero": [roundi(hero.x), roundi(hero.y)], "nn": snappedf(gap[0] / maxf(gap[1], 1.0), 0.1), "n": gap[1], "pairs": gap[2], "at": at}))


func _grab() -> void:
	if not _on:
		return
	_n += 1
	if _n % 2 == 0:  # 30장/초
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [_out, _n / 2])
		_lines.append("%d" % (_n * 1000 / 60))
	if _n % 30 == 0:
		_dots()
	if _n < int(SECS * 60.0):
		return
	_on = false
	var f := FileAccess.open(_out + "/times.txt", FileAccess.WRITE)
	f.store_string("\n".join(_lines))
	f.close()
	print("[ring-movie] done %d" % _n)
	RenderingServer.frame_post_draw.disconnect(_grab)
	_limit = 0.0  # 판을 시간 끝으로 마치고 game_autopilot이 끝낸다 (장면을 내리고 정적 시계를 푼 뒤 quit). 여기서 바로 quit하면 판이 쥔 람다가 남아 종료코드 134가 났다
