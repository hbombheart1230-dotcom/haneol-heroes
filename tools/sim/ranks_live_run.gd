extends SceneTree
## 대장전 대형이 적장을 덜 치게 하나 (37): 진짜 AI로 대장·중장 둘·정예가 가만히 선 영웅과 싸우는 짧은 판. 같은 씨앗에서 대형 끔·켬을 짝지어 예고 시작 수와 예고 겹침을 센다.
## 한 판에 [ranks-live] 한 줄 (JSON). 표: tools/sim/ranks_live_table.py.
## 환경: HH_AP_SEED_BASE·N (씨앗), HH_RL_SECS (초, 빈 칸 = 12), HH_RL_MODES (0-1), HH_RL_SIDES (VARIANTS 이름을 - 로), HH_RL_MOVE=1이면 영웅이 둘레를 걷는다.
## HH_RL_MORE=n: 정예·중장을 n마리 더 (표는 앞의 넷만 센다).
## HH_RL_TRACE=1: 틱마다 모든 적의 자리·걸음·공격 상태·예고·침을 이어 섞은 값을 초마다 하나씩 [ranks-trace] 줄로 (셈만 고친 두 SHA가 같은 판을 내는지 견준다, 같은 CPU끼리).
## 예: scripts=res://tools/sim/ranks_live_run.gd hh_env=HH_FIXED_FPS=60,HH_AP_SEED_BASE=11,HH_AP_SEED_N=48 seed_shards=16

const BOSSES := ["tsushima_pirate_chief", "cc_frog", "myeongnyang_kurushima", "yodong_murongxi", "mukpodo_squirrel", "jurchen_chieftain", "noryang_shimazu", "waegun_commander"]
## 이름 → CommanderSpacingData 값.
const VARIANTS := {
	"off": {"rank_on": false},
	"on": {},
	"old": {"rank_early": 0.0, "rank_stay": false, "rank_give_up": 0.0},
	"early": {"rank_stay": false, "rank_give_up": 0.0},
	"stay": {"rank_early": 0.0, "rank_give_up": 0.0},
	"both": {"rank_give_up": 0.0},
	"late": {"rank_early": 0.0, "rank_stay": false},
	"quick": {"rank_give_up": 0.4},
}
const SPOTS := [Vector2(0, -150), Vector2(-260, 60), Vector2(260, 60), Vector2(0, 320)]
const ROLES := ["boss", "heavy", "heavy", "elite"]

var _now := 100.0


func _initialize() -> void:
	root.size = Vector2i(720, 1280)
	SceneBeat.enabled = false
	_run()


func _run() -> void:
	await physics_frame
	EnemyAttack.clock = func() -> float: return _now
	if OS.get_environment("HH_RL_TRACE") == "1":  # 실제 시각·섞인 난수를 쓰는 데도 판 시계·씨앗으로 (같은 SHA를 두 번 돌려 같아야 견줄 수 있다)
		GameTime.clock = func() -> int: return int(_now * 1000.0)
		BossDraw._rng = RandomNumberGenerator.new()
		BossDraw._rng.seed = 7
	var base := int(OS.get_environment("HH_AP_SEED_BASE"))
	var n := maxi(int(OS.get_environment("HH_AP_SEED_N")), 1)
	var sides := _names("HH_RL_SIDES", ["off", "on"])
	for id: String in _names("HH_RL_BOSSES", BOSSES):
		for mode: String in _names("HH_RL_MODES", ["0"]):
			for s: int in range(base, base + 7 * n, 7):  # 나누기 도구(ci_seeds.py)와 같은 씨앗
				for side: String in sides:
					await _fight(id, int(mode), s, side)
	print("[ranks-live] done")
	EnemyAttack.clock = Callable()
	GameTime.clock = Callable()
	CommanderSpacing.override = null
	quit(0)


func _names(env: String, fallback: Array) -> Array:
	var v := OS.get_environment(env)
	return fallback if v == "" else Array(v.split("-", false))


func _foe(id: String, at: Vector2, hero: Node2D, world: Node2D, mode: int, sd: int) -> Enemy:
	var e := (load("res://scenes/enemy.tscn") as PackedScene).instantiate() as Enemy
	e.data = load("res://data/enemies/%s.tres" % id) as EnemyData
	e.target = hero
	e.difficulty_mode = mode
	e.ai_seed = sd
	e.position = at
	world.add_child(e)
	return e


## 영웅: 게임과 같은 체력 칸을 단다 (없으면 대장이 p.health.max를 물을 때 Nil 오류).
func _hero(world: Node2D) -> Player:
	var p := Player.new()
	var hp := Health.new()
	hp.name = "Health"
	p.add_child(hp)
	world.add_child(p)
	p.set_physics_process(false)
	var cam := Camera2D.new()
	cam.zoom = Vector2.ONE * 1.09
	p.add_child(cam)
	cam.make_current()
	return p


func _fight(id: String, mode: int, s: int, side: String) -> void:
	CommanderSpacing.override = null
	var d := CommanderSpacing.data().duplicate() as CommanderSpacingData
	for k: String in VARIANTS[side]:
		d.set(k, VARIANTS[side][k])
	CommanderSpacing.override = d
	CommanderMoves.reset()
	_now += 10.0
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	FightRng.seed_run(s)  # 싸움 난수 줄까지 (전역 줄만 고정하면 개구리의 기술 고르기가 판마다 달랐다, 12-29)
	var world := Node2D.new()
	root.add_child(world)
	var p := _hero(world)
	var turn := rng.randf() * TAU
	var who: Array[Enemy] = []
	for c: String in [id, "waegun_heavy", "waegun_heavy", "waegun_elite"]:
		who.append(_foe(c, (SPOTS[who.size()] as Vector2).rotated(turn), p, world, mode, s * 17 + who.size() * 5 + 1))
	for k in int(OS.get_environment("HH_RL_MORE")):
		who.append(_foe("waegun_elite" if k % 3 else "waegun_heavy", Vector2.from_angle(turn + k * 0.9) * (180.0 + (k % 4) * 60.0), p, world, mode, s * 17 + who.size() * 5 + 1))
	var out := {"t": 0.0, "boss": 0.0, "heavy": 0.0, "elite": 0.0, "two": 0.0, "in1": 0.0, "in2": 0.0, "near": 0.0, "strikes": 0.0,
		"h_cool": 0.0, "h_act": 0.0, "h_far": 0.0, "h_none": 0.0, "h_turn": 0.0, "h_off": 0.0, "h_hush": 0.0, "h_crowd": 0.0, "h_wait": 0.0, "cover": 0.0}
	var serial := [0, 0, 0, 0]
	var hits := [0, 0, 0, 0]
	var last: Array = []  # [시각, 누구]
	var trace := 0
	var marks := PackedInt64Array()
	var tracing := OS.get_environment("HH_RL_TRACE") == "1"
	var walk := OS.get_environment("HH_RL_MOVE") == "1"
	var secs := float(OS.get_environment("HH_RL_SECS")) if OS.get_environment("HH_RL_SECS") != "" else 12.0
	var dt := 1.0 / 60.0
	for i in int(secs * 60.0):
		await physics_frame
		_now += dt
		if who.any(func(e: Variant) -> bool: return not is_instance_valid(e)):
			break
		p.health.current = p.health.max
		if tracing:
			for e in who:
				trace = hash([trace, e.global_position, e.velocity, e.attack.state, e.attack.windup_serial, e.attack.strikes, e.attack.cooldown_left()])
			if i % 60 == 59:
				marks.append(trace)
		if walk:  # 늘 같은 길: 2초마다 방향을 바꿔 걷는다
			p.global_position += Vector2.from_angle(turn + float((i / 120 * 5) % 8) * TAU / 8.0) * 120.0 * dt
		out["t"] += dt
		var tell := 0
		var inside := 0
		for k in 4:
			var a := who[k].attack
			if a.windup_serial > serial[k]:
				out[ROLES[k]] += a.windup_serial - serial[k]
				serial[k] = a.windup_serial
				if k == 3:
					var kind := "n_%d%s" % [a.data.kind, "b" if a.is_chain_hit() else ""]
					out[kind] = float(out.get(kind, 0.0)) + 1.0
			if a.strikes > hits[k]:
				hits[k] = a.strikes
				out["strikes"] += 1
				out["near"] += float(last.any(func(l: Array) -> bool: return l[1] != k and _now - float(l[0]) < 0.3))
				last.append([_now, k])
			if a.state == EnemyAttack.State.WINDUP:
				tell += 1
				inside += int(not a.is_shoot() and a.contains(p.global_position))
			if k == 1 or k == 2:
				out["h" + _doing(who[k], p)] += dt
			if k == 3:
				var what := "e" + _doing(who[k], p)
				out[what] = float(out.get(what, 0.0)) + dt
			if k > 0 and BigCrowdTally.cover_of([FoeSpaceTally._rect(who[0]), FoeSpaceTally._rect(who[k])])[1] > 0.25:
				out["cover"] += dt
		out["two"] += dt if tell >= 2 else 0.0
		out["in1"] += dt if inside >= 1 else 0.0
		out["in2"] += dt if inside >= 2 else 0.0
	for k: String in out:
		out[k] = snappedf(float(out[k]), 0.01)
	print("[ranks-live] %s %d seed %d %s %s" % [id, mode, s, side, JSON.stringify(out)])
	if tracing:
		print("[ranks-trace] %s %d seed %d %s %s" % [id, mode, s, side, marks])
	world.free()


## 중장이 지금 치지 않는 까닭: 치는 중 · 쉬는 중 · 대장 큰 한 방에 숨죽임 · 겹쳐서 · 차례를 기다린다 (닿는 자리) · 붙기 표가 없다 · 화면 밖 · 칠 자리가 없다 · 멀다.
func _doing(e: Enemy, p: Player) -> String:
	var a := e.attack
	if a.state != EnemyAttack.State.READY:
		return "_act"
	if a.cooldown_left() > 0.0:
		return "_cool"
	if BossHush.why(e) != BossHush.Why.NONE:
		return "_hush"
	if e.global_position.distance_to(p.global_position) <= a.data.trigger_range:
		return "_crowd" if e.has_meta(BossRanks.CROWD) or e.has_meta(CommanderTurn.CROWD) else "_turn"
	var off := (e.global_position - p.global_position).abs()
	if off.x > 330.0 or off.y > 587.0:
		return "_off"
	var m: Array = e.get_meta(RanksStrike.GOING, [])
	return "_none" if m.size() > 1 and m[1] == Vector2.INF else ("_far" if CommanderEngage.has_ticket(e) or not CommanderSpacing.spaces(e) else "_wait")
