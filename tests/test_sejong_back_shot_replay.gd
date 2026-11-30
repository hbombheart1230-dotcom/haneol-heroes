extends GdUnitTestSuite
## 세종 "뒤로 쏘기 여전함" (시험판 6, 2026-11-30) 원인 찾기 — 입력 재현 (보고용, 고치기 전).
## 진짜 터치 컨트롤러·기술·평타·탄을 그대로 쓰고 손가락 입력만 흉내 낸다 (1/60초 손으로 굴림).
## 탄마다 [back-shot] 줄: 손 뗄 때(던지기 시작) 겨눈 쪽, 실제 나간 탄 방향, 그때 몸이 보는 쪽(facing), 걷는 중인지,
## 가장 가까운 적까지 거리. "뒤"를 둘로 가른다:
##   body_back  = 탄 방향과 몸 방향이 반대 (내적 < 0): 몸은 걷는 쪽, 글자는 등 뒤로
##   away       = 탄 방향과 가장 가까운 적 방향이 반대 (내적 < 0): 적이 없는 쪽으로

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const DT := 1.0 / 60.0
const AT := Vector2(400, 900)

var player: Player
var atk: AutoAttack
var caster: SkillCaster
var ctrl: TouchController
var enemies: Array = []
var shots: Array = []
var windups: Array = []
var t := 0.0
## 이 시험이 만든 노드 (판이 끝나면 이것만 지운다; 스위트의 다른 자식은 gdUnit 것).
var made: Array = []


func after_test() -> void:
	EnemyAttack.active_windups = 0
	for c in get_children():
		if c is Projectile:
			made.append(c)
	for c in made:
		if is_instance_valid(c):
			c.free()
	made = []
	if is_instance_valid(ctrl):
		ctrl.free()


func _setup(foes: Array) -> void:
	t = 0.0
	shots = []
	windups = []
	var hero := ResourceLoader.load("res://data/heroes/sejong.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
	player = Player.new()
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = hero
	add_child(player)
	made.append(player)
	player.set_physics_process(false)
	player.global_position = AT
	player.grant_invulnerability(1000.0)
	atk = AutoAttack.new()
	atk.name = "AutoAttack"
	atk.player = player
	atk.data = hero.attack
	atk.projectile_scene = PROJECTILE_SCENE
	atk.projectile_parent = self
	player.add_child(atk)
	atk.set_physics_process(false)
	caster = SkillCaster.new()
	caster.player = player
	caster.kit = hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return enemies
	add_child(caster)
	made.append(caster)
	caster.set_physics_process(false)
	ctrl = TouchController.new()
	ctrl.player = player
	ctrl.skill_caster = caster
	enemies = []
	for off: Vector2 in foes:
		var e: Enemy = ENEMY_SCENE.instantiate()
		e.data = SOLDIER
		add_child(e)
		made.append(e)
		e.set_physics_process(false)
		e.global_position = AT + off
		enemies.append(e)
	atk.ranged_windup.connect(func(d: Vector2) -> void: windups.append([snappedf(t, 0.01), d, player.facing]))
	atk.projectile_fired.connect(func(p: Projectile) -> void: shots.append(_row(p)))


func _row(p: Projectile) -> Dictionary:
	var near: Enemy = null
	var best := INF
	for e: Enemy in enemies:
		var dd := e.global_position.distance_to(player.global_position)
		if dd < best:
			best = dd
			near = e
	var to_near := (near.global_position - player.global_position).normalized() if near else Vector2.ZERO
	return {"t": snappedf(t, 0.01), "dir": p.direction, "facing": player.facing, "moving": player.move_input.length() > 0.1,
		"near": snappedf(best, 1.0), "body_back": p.direction.dot(player.facing) < 0.0, "away": near != null and p.direction.dot(to_near) < 0.0}


func _touch(pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = pos
	e.pressed = pressed
	ctrl.handle_event(e, t)


func _drag(pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = pos
	ctrl.handle_event(e, t)


func _step(n: int = 1) -> void:
	for i in n:
		t += DT
		ctrl._physics_process(DT)
		player._physics_process(DT)
		caster.tick(DT, t)
		atk.tick(DT, enemies)


func _tap(pos: Vector2) -> void:
	_touch(pos, true)
	_step(4)
	_touch(pos, false)
	_step(1)


func _report(tag: String) -> Dictionary:
	var back := 0
	var away := 0
	for s: Dictionary in shots:
		print("[back-shot] %s t=%.2f dir=%s facing=%s moving=%s near=%d body_back=%s away=%s" % [
			tag, s["t"], s["dir"], s["facing"], s["moving"], s["near"], s["body_back"], s["away"]])
		back += 1 if s["body_back"] else 0
		away += 1 if s["away"] else 0
	print("[back-shot] %s: windups %d shots %d body_back %d away %d" % [tag, windups.size(), shots.size(), back, away])
	return {"windups": windups.size(), "shots": shots.size(), "back": back, "away": away}


## (나) 물러나며 걷기: 적이 아래 350, 손가락을 위로 끌어 걷는다 (자동 평타만).
func test_kite_walk_away() -> void:
	_setup([Vector2(0, 350)])
	_touch(Vector2(500, 1500), true)
	for i in 120:
		_drag(Vector2(500, 1500 - mini(i * 6, 160)))
		_step()
	_touch(Vector2(500, 1340), false)
	_step(30)
	_report("kite")
	assert_bool(true).is_true()


## (가) 서서 탭: 앞(위) 500에 셋, 등 뒤(아래) 350에 하나. 몸은 위를 본다.
func test_tap_front_group_with_closer_behind() -> void:
	_setup([Vector2(-80, -500), Vector2(0, -520), Vector2(80, -500), Vector2(0, 350)])
	player.facing = Vector2.UP
	for i in 6:
		_tap(Vector2(500, 1500))
		_step(10)
	_report("front-group")
	assert_bool(true).is_true()


## (다) 걷다가 바로 탭: 위로 걷다 손 떼고 곧 탭 (적은 왼쪽 450·오른쪽 아래 380).
func test_walk_then_tap() -> void:
	_setup([Vector2(-450, 0), Vector2(250, 290)])
	_touch(Vector2(500, 1500), true)
	for i in 40:
		_drag(Vector2(500, 1500 - mini(i * 8, 160)))
		_step()
	_touch(Vector2(500, 1340), false)
	_step(3)
	for i in 4:
		_tap(Vector2(500, 1500))
		_step(8)
	_report("walk-tap")
	assert_bool(true).is_true()


## 사거리(600) 밖 먼 적만 (800): 탭은 그쪽을 겨누지만, 손을 떠날 때 600 안에서 다시 겨누므로 탄이 안 나갈 수 있다.
func test_far_only_target() -> void:
	_setup([Vector2(-800, 0)])
	player.facing = Vector2.RIGHT
	for i in 4:
		_tap(Vector2(500, 1500))
		_step(10)
	var r := _report("far-only")
	print("[back-shot] far-only: 던지기 %d번 중 탄 %d개" % [r["windups"], r["shots"]])
	assert_bool(true).is_true()
