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
	if d == null or d.summon_every <= 0.0 or not BossFrenzy.on(boss) or sp == null or boss.health.is_dead():
		return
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
	for i in n:
		var e: EnemyData = trash[sp.rng.randi() % trash.size()]
		var at := hero + Vector2.from_angle(ang + sp.rng.randf_range(-0.6, 0.6)) * sp.rng.randf_range(d.swarm_dist.x, d.swarm_dist.y)
		sp.warn_spawn(e, sp.safe_point(at, hero, d.swarm_dist.x, d.swarm_dist.y), false, i * sp.group_spread)
	return n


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
