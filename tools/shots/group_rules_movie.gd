extends "res://tools/sim/game_autopilot.gd"
## 함께 싸우는 규칙·대장 재진입 전/후 영상 (12-23): 봇이 대장 바로 판을 치르는 것을 --write-movie로 통째로 담는다.
## 광폭 전 PRE_S초 (대장 체력 62% 밑으로 안 내려감) → 체력을 깎아 광폭 → 외침 뒤 FRZ_S초 → 끝. 영웅 체력은 틱마다 채운다.
## [grp-movie] 줄: 구간이 시작한 영상 초, 구간마다 대장이 빠졌다 들어온 수·친 수·졸병 예고 시작 수 (대장 큰 예고 중).
## HH_AP_RUSH=1 --resolution 405x720 --fixed-fps 60 --write-movie <out.avi> -s res://tools/shots/group_rules_movie.gd -- <무대> <영웅>
## 이 스크립트는 '전' 가지(새 규칙 없는 커밋)에서도 그대로 돈다 — 새 클래스 이름을 쓰지 않는다 (메타 이름만).

const PRE_S := 16.0
const FRZ_S := 14.0

var _mode := "wait"
var _t := 0.0
var _f := 0
var _left := 0.0
var _boss: Enemy
var _hops0 := 0
var _strikes0 := 0
var _trash_tells := 0
var _telling := {}


func plan() -> Dictionary:
	var a := OS.get_cmdline_user_args()
	return {"stage": a[0] if a.size() > 0 else "noryang_1598", "hero": a[1] if a.size() > 1 else "yi_sun_sin",
		"seeds": [11], "miss": [0.2], "speed": 1}


func _initialize() -> void:
	seed(11)
	super()


func _clocks() -> void:
	super()
	GameTime.clock = Callable()  # 그림이 나오게 게임 시계만 비운다


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	super(m, bot, zh, tally, tap, miss, r)
	_f += 1
	if paused or not m.state.is_playing():
		return
	bot.player.health.current = bot.player.health.max
	_boss = null
	for e: Enemy in bot.enemies():
		if e.data and e.data.is_boss:
			_boss = e
	if _boss == null:
		return
	_count(bot)
	_hop_watch(bot)
	_t += 1.0 / 60.0
	match _mode:
		"wait":
			if _boss.attack and _boss.attack.strikes > 0:
				_start("pre", PRE_S)
		"pre", "frz":
			_boss.health.current = maxi(_boss.health.current, int(_boss.health.max * (0.62 if _mode == "pre" else 0.12)))
			_left -= 1.0 / 60.0
			if _left <= 0.0:
				_report()
				if _mode == "pre":
					_mode = "drop"
					_t = 0.0
				else:
					_mode = "done"
					BossSim.reset_globals()
					quit()
		"drop":
			if BossFrenzy.on(_boss):
				if not BossFrenzyRoar.roaring(_boss) and not _boss.has_meta(BossFrenzy.PENDING):
					_start("frz", FRZ_S)
			elif _t >= 0.5:
				_t = 0.0
				_boss.health.current = maxi(_boss.health.current - int(_boss.health.max * 0.04), 1)
				_boss.health.damage(1)


## 대장이 큰 한 방을 겨누는 동안 새로 시작한 졸병 예고 수.
func _count(bot: StageSim) -> void:
	var big := BossHush.big_tell(_boss)
	for e: Enemy in bot.enemies():
		if e == _boss or e.attack == null or e.data == null or e.data.is_elite or e.data.boss_feel:
			continue
		var w := e.attack.state == EnemyAttack.State.WINDUP
		var id := e.get_instance_id()
		if w and not _telling.has(id) and big:
			_trash_tells += 1
		if w:
			_telling[id] = true
		else:
			_telling.erase(id)


func _start(mode: String, secs: float) -> void:
	_mode = mode
	_left = secs
	_hops0 = int(_boss.get_meta(&"boss_reentries", 0))
	_strikes0 = _boss.attack.strikes if _boss.attack else 0
	_trash_tells = 0
	print("[grp-movie] %s starts at %.2fs (frame %d) boss %s" % [mode, _f / 60.0, _f, _boss.data.id])


func _report() -> void:
	print("[grp-movie] %s ends at %.2fs: reentries %d (skill %d, dash %d) strikes %d trash_tells_in_big %d" % [_mode, _f / 60.0,
		int(_boss.get_meta(&"boss_reentries", 0)) - _hops0, int(_boss.get_meta(&"boss_reentry_skill", 0)),
		int(_boss.get_meta(&"boss_reentry_dash", 0)), (_boss.attack.strikes if _boss.attack else 0) - _strikes0, _trash_tells])


## HH_HOP_CLIP=N: N번째(1부터) 빠짐을 본 뒤 HOP_TAIL초에 끝낸다 (영상 끝 5초 = 빠짐 1초 전 ~ 다시 들어와 침). 틱마다 기록.
const HOP_TAIL := 3.8
var _hop_seen := 0
var _hop_quit := -1.0
var _was_active := false
var _hop_far := 0.0


func _hop_watch(bot: StageSim) -> void:
	var want := int(OS.get_environment("HH_HOP_CLIP")) if OS.get_environment("HH_HOP_CLIP") != "" else 0
	var active := _boss.has_meta(&"boss_reentry")
	var dist := _boss.global_position.distance_to(bot.player.global_position)
	if active:
		_hop_far = maxf(_hop_far, dist)
	if active and not _was_active:
		_hop_seen += 1
		_hop_far = dist
		print("[grp-movie] hop %d at %.2fs dist %.0f" % [_hop_seen, _f / 60.0, dist])
		if want > 0 and _hop_seen == want:
			_hop_quit = HOP_TAIL
	elif _was_active and not active:
		print("[grp-movie] farthest while away %.0f" % _hop_far)
		print("[grp-movie] enter at %.2fs dist %.0f hold %.2f skill %d dash %d state %d" % [_f / 60.0, dist, _boss.attack.hold_left,
			int(_boss.get_meta(&"boss_reentry_skill", 0)), int(_boss.get_meta(&"boss_reentry_dash", 0)), _boss.attack.state])
	_was_active = active
	if _hop_quit >= 0.0:
		_hop_quit -= 1.0 / 60.0
		if _hop_quit < 0.0:
			print("[grp-movie] clip ends at %.2fs strikes %d" % [_f / 60.0, _boss.attack.strikes])
			BossSim.reset_globals()
			quit()
