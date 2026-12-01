class_name FrenzySummons
extends RefCounted
## 광폭 중 부르기 (BossFrenzyData.summon_*, 사용자 시험판 9 "광폭 때 몹 막 불러, 대형도 막 불러, 정하지 말고"):
## 광폭에 들어가는 순간과 그 뒤 summon_every초마다 무대 물결(WaveSetData)에서 잡몹 무리나 원거리 대형을 무작위로 부른다.
## 뽑기는 생성기 난수(sp.rng)라 시뮬은 씨앗대로. 동시 수 상한(max_extra)·먹 번짐 예고는 지킨다.
## BossStaging._physics_process가 매 프레임 tick (우두머리 넷 모두 BossStaging이 있다).

const TIMER := &"frenzy_call"
## 시뮬 우두머리 판(물결 없음)에서 쓸 무대 물결 (SimBuild가 넣는다).
const POOL := &"frenzy_pool"


static func tick(boss: Enemy, sp: EnemySpawner, delta: float) -> void:
	var d := BossFrenzy.data_of(boss)
	if d == null or d.summon_every <= 0.0 or not BossFrenzy.on(boss) or sp == null or not sp.active or boss.health.is_dead():
		return  # 생성기가 꺼졌으면 (구역 넘기 중·결과) 부르지 않는다
	var left: float = boss.get_meta(TIMER, 0.0)  # 처음(켜지는 순간)은 0 → 바로
	left -= delta
	if left <= 0.0:
		call_once(boss, sp, d)
		left = d.summon_every
	boss.set_meta(TIMER, left)


## 한 번 부르기. 부른 적 수(대형이면 구성원 수)를 돌려준다 (시험).
static func call_once(boss: Enemy, sp: EnemySpawner, d: BossFrenzyData) -> int:
	var waves := pool_of(sp)
	if waves == null:
		return 0
	var room := d.max_extra - extra_alive(boss, sp)
	if room <= 0:
		return 0
	var forms: Array = []
	var trash: Array = []
	for w: WaveData in waves.waves:
		for f in w.formations:
			if f and not forms.has(f):
				forms.append(f)
		for e in w.enemies:
			if e and not e.is_boss and not trash.has(e):
				trash.append(e)
	var live_form := sp.formations.any(func(b: FormationBrain) -> bool: return not b.is_over())
	if not forms.is_empty() and not live_form and sp.rng.randf() < d.formation_chance:
		var f: FormationData = forms[sp.rng.randi() % forms.size()]
		if f.count <= room:
			FormationSpawn.spawn(sp, f)
			return f.count
	if trash.is_empty() or sp.target == null:
		return 0
	var n := mini(sp.rng.randi_range(d.swarm_min, d.swarm_max), room)
	var hero := sp.target.global_position
	var ang := sp.rng.randf() * TAU
	var hazards: Array = sp.get_tree().get_nodes_in_group(StepGuard.GROUP) if sp.is_inside_tree() else []
	var made := 0
	for i in n:
		var e: EnemyData = trash[sp.rng.randi() % trash.size()]
		var at: Variant = _spot(sp, hero, ang, d, hazards)
		if at == null:  # 이 판 둘레에 둘 곳이 없다 (벽·장치): 이 한 마리는 건너뛴다
			continue
		sp.warn_spawn(e, at, false, made * sp.group_spread)
		made += 1
	return made


## 무리 한 마리 자리: 영웅에게서 swarm_dist 띠, 걸을 수 있는 곳으로 끌어당긴 뒤에도 영웅과 swarm_dist.x × 0.8 이상
## (벽에 눌려 영웅 바로 옆에 나지 않게), 무대 장치(StepGuard: 포격선 예고·타는 칸) 밖. 각도를 바꿔 몇 번, 안 되면 null.
static func _spot(sp: EnemySpawner, hero: Vector2, ang: float, d: BossFrenzyData, hazards: Array) -> Variant:
	for k in 6:
		var a := ang + sp.rng.randf_range(-0.6, 0.6) + k * TAU / 6.0
		var at := hero + Vector2.from_angle(a) * sp.rng.randf_range(d.swarm_dist.x, d.swarm_dist.y)
		var p := sp.safe_point(at, hero, d.swarm_dist.x, d.swarm_dist.y)
		if p.distance_to(hero) < d.swarm_dist.x * 0.8:
			continue
		if StepGuard.danger_at(hazards, p, 0.0):
			continue
		return p
	return null


## 우두머리 말고 살아 있는 적 + 나타나는 중인 자리.
static func extra_alive(boss: Enemy, sp: EnemySpawner) -> int:
	var n := sp.alive_count() + sp._warnings
	if is_instance_valid(boss) and not boss.health.is_dead():
		n -= 1
	return maxi(n, 0)


static func pool_of(sp: EnemySpawner) -> WaveSetData:
	if sp.waves and sp.waves.data:
		return sp.waves.data
	return sp.get_meta(POOL, null) as WaveSetData
