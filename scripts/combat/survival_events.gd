class_name SurvivalEvents
extends RefCounted
## 끝없는 싸움 상황 세우기 (SurvivalRounds.Act → 지금 있는 길): 사수 대형 = FormationSpawn, 휩쓸기·포위·떼 = 무리 이벤트(SpawnTimed),
## 양쪽 떼 = 떼 자리(HordeDirector.swarm_points)를 마주 보는 두 쪽에. 무리 구성원은 상한 밖 덤(horde_extra_alive)이고 되돌리지 않는다.
## 무리의 기본 졸병 = 생성기 표 첫 칸 = 이번 바퀴 첫 종류 (배율 사본).


static func run(sp: EnemySpawner, act: int, form: FormationData) -> int:
	match act:
		SurvivalRounds.Act.LINE:
			return 1 if form and FormationSpawn.spawn(sp, form) else 0
		SurvivalRounds.Act.WALL:
			return SpawnTimed.start_horde(sp, HordeDirector.Kind.WALL)
		SurvivalRounds.Act.RING:
			return SpawnTimed.start_horde(sp, HordeDirector.Kind.RING)
		SurvivalRounds.Act.SWARM:
			return SpawnTimed.start_horde(sp, HordeDirector.Kind.SWARM)
		SurvivalRounds.Act.TWIN:
			return twin_swarm(sp)
	return 0


## 양쪽 떼: 한 방향과 그 반대에서 떼 둘 (start_horde의 떼와 같은 몸집·빠르기·체력 배율).
static func twin_swarm(sp: EnemySpawner) -> int:
	if sp.spawn_table.is_empty() or sp.target == null:
		return 0
	var ai := Enemy.ai_data()
	var basic: EnemyData = sp.spawn_table[0]
	var center := sp.target.global_position
	var side := Vector2.from_angle(sp.rng.randf_range(0.0, TAU))
	var n := 0
	for s in [side, -side]:
		for p in sp.horde.swarm_points(center, s, sp.rng):
			n += 1 if sp.spawn_at(basic, p, func(e: Enemy) -> void:
				e.hp_mult = ai.swarm_hp_mult
				e.speed_mult = ai.swarm_speed_mult
				e.size_mult = ai.swarm_scale, true) else 0
	sp.horde_started.emit(HordeDirector.Kind.SWARM)
	return n
