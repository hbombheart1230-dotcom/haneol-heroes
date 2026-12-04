class_name SpawnTimed
extends RefCounted
## 시간 따라 계속 나오는 등장 (물결이 없는 무대·시험): 종류 표에서 가중치로 고르기, 화면 밖 고리에 한 마리,
## 무리 이벤트(포위·휩쓸기·떼), 보스·정예 시각. 상태(rng·_cooldown·_elites_spawned·horde)는 EnemySpawner에.
## enemy_spawner.gd에서 나눔 (400줄, 동작 같음). 물결 모드는 SpawnWaves.


## 물결이 없을 때 한 틱 (EnemySpawner.tick, active·elapsed 뒤).
static func tick(sp: EnemySpawner, delta: float) -> void:
	if sp.boss_data and not sp.boss_spawned_once and sp.elapsed >= sp.boss_time:
		sp.spawn_boss()
	while sp._elites_spawned < sp.elite_times.size() and sp.elapsed >= sp.elite_times[sp._elites_spawned]:
		sp._elites_spawned += 1
		sp.spawn_elite()
	if sp.horde_enabled:
		var k := sp.horde.tick(sp.elapsed)
		if k >= 0:
			start_horde(sp, k)
	sp._cooldown -= delta
	while sp._cooldown <= 0.0:
		sp._cooldown += sp.current_interval()
		spawn_one(sp)


## 지금 시각에 등장 가능한 종류 중 가중치로 하나 고른다. 표가 비면 null (씬 기본 데이터).
static func pick_data(sp: EnemySpawner) -> EnemyData:
	var total := 0.0
	var pool: Array = []
	for i in sp.spawn_table.size():
		var unlock := sp.unlock_times[i] if i < sp.unlock_times.size() else 0.0
		if sp.elapsed < unlock:
			continue
		var w := sp.spawn_weights[i] if i < sp.spawn_weights.size() else 1.0
		if w <= 0.0:
			continue
		pool.append([sp.spawn_table[i], w])
		total += w
	if pool.is_empty():
		return null
	var r := sp.rng.randf() * total
	for entry in pool:
		r -= float(entry[1])
		if r <= 0.0:
			return entry[0]
	return pool[pool.size() - 1][0]


## 생성 성공 시 적 노드, 아니면 null.
static func spawn_one(sp: EnemySpawner) -> Enemy:
	if sp.enemy_scene == null or sp.target == null or sp.alive_count() >= sp.max_alive:
		return null
	var e := sp.enemy_scene.instantiate() as Enemy
	var picked := pick_data(sp)
	if picked:
		e.data = picked
	e.difficulty_level = sp.difficulty_level
	e.difficulty_mode = sp.difficulty_mode
	e.wave_number = sp.waves.index + 1 if sp.waves else 0
	e.stage_traits = ReadMoves.for_id(sp.stage_traits, e.data.id) if e.data else e.stage_traits
	e.target = sp.target
	e.position = sp.pick_spawn_position(sp.target.global_position) - sp.global_position
	e.killed.connect(func(en: Enemy) -> void: sp.enemy_killed.emit(en))
	sp.add_child(e)
	return e


## 무리 이벤트 하나를 연다 (종류는 HordeDirector.Kind). 생성한 수를 돌려준다.
static func start_horde(sp: EnemySpawner, kind: int) -> int:
	if sp.spawn_table.is_empty() or sp.target == null:
		return 0
	var ai := Enemy.ai_data()
	var basic: EnemyData = sp.spawn_table[0]
	var center := sp.target.global_position
	var side := Vector2.from_angle(sp.rng.randf_range(0.0, TAU))
	var n := 0
	match kind:
		HordeDirector.Kind.RING:
			for p in sp.horde.ring_points(center):
				n += 1 if sp.spawn_at(basic, p, Callable(), true) else 0
		HordeDirector.Kind.WALL:
			for p in sp.horde.wall_points(center, side):
				n += 1 if sp.spawn_at(basic, p, func(e: Enemy) -> void: e.set_meta(&"sweep", -side), true) else 0
		_:
			for p in sp.horde.swarm_points(center, side, sp.rng):
				n += 1 if sp.spawn_at(basic, p, func(e: Enemy) -> void:
					e.hp_mult = ai.swarm_hp_mult
					e.speed_mult = ai.swarm_speed_mult
					e.size_mult = ai.swarm_scale, true) else 0
	sp.horde_started.emit(kind)
	return n
