class_name FriendlyFire
extends RefCounted
## 적 탄이 다른 적을 맞히는 판정 (FriendlyFireData). EnemyArrow.step이 영웅 판정 다음에 부른다.
## 적 목록은 판 시계(EnemyAttack.now_sec, 시뮬은 시뮬 시간)가 흐를 때마다 한 번만 모은다 (탄 수 × 적 수 거리 비교만 남게).
## 엔진 프레임 수로 세면 한 프레임에 판 전체를 도는 시뮬에서 목록이 판 내내 그대로였다 (독립 검토).

## 시뮬·시험 기록: 이 판에 편을 맞힌 수.
static var hits: int = 0
const ROLL := &"ff_roll"
static var _frame: float = -1.0
static var _list: Array = []


## 탄 a가 지금 다른 적에 닿았으면 맞히고, 탄이 멈춰야 하면 true.
static func check(a: EnemyArrow, d: FriendlyFireData = null) -> bool:
	if d == null:
		d = FriendlyFireData.get_default()
	if d.damage_mult <= 0.0 or a.traveled < d.arm_px or not a.is_inside_tree():
		return false
	var shooter := MetaRef.valid(a.shooter) as Enemy
	if a.visual_scale < d.min_shot_scale and not ordinary_rolls(a, shooter, d):
		return false
	var en := touching(a.global_position, a.radius, shooter, d, _enemies(a))
	if en == null:
		return false
	hits += 1
	en.set_meta(BossFlag.NO_CREDIT, true)  # 적 화살에 쓰러진 군기는 꺾기 몫 없음
	en.health.damage(maxi(roundi(a.damage * d.damage_mult), 1))
	if is_instance_valid(en):
		en.remove_meta(BossFlag.NO_CREDIT)
	if d.push > 0.0:
		en.apply_knockback(a.direction * d.push)
	return d.stop_on_hit


## 문턱 밑 일반 탄이 편을 맞힐 수 있는 탄인가 (탄마다 한 번 굴려 탄에 적어 둔다, ordinary_chance).
static func ordinary_rolls(a: EnemyArrow, shooter: Enemy, d: FriendlyFireData) -> bool:
	if d.ordinary_chance <= 0.0:
		return false
	if d.ordinary_chance >= 1.0:
		return true
	if not a.has_meta(ROLL):
		var sid: int = shooter._seed_id() if shooter else 0
		var k := float(posmod(hash([sid, roundi(EnemyAttack.now_sec() * 60.0), roundi(a.traveled)]), 1000)) / 1000.0
		a.set_meta(ROLL, k < d.ordinary_chance)
	return bool(a.get_meta(ROLL))


## 점 p(탄 반지름 r)에 닿는 첫 적 (쏜 적·같은 무리·우두머리(설정)·죽은 적·숨은 적 제외). 없으면 null.
static func touching(p: Vector2, r: float, shooter: Enemy, d: FriendlyFireData, list: Array) -> Enemy:
	for e in list:
		if not is_instance_valid(e):  # 시뮬은 죽은 적을 바로 free한다 (as 전에 거른다)
			continue
		var en := e as Enemy
		if en == null or en == shooter or en.health == null or not en.health.is_alive():
			continue
		var reach := r + en.body_radius * en.size_mult * d.body_scale
		if p.distance_squared_to(en.global_position) > reach * reach:  # 먼 적이 거의 다: 거리부터 본다
			continue
		if not d.hit_bosses and en.data and en.data.is_boss:
			continue
		if d.skip_same_formation and shooter and shooter.formation and en.formation == shooter.formation:
			continue
		if ShieldScreen.mates(shooter, en):
			continue
		if not EnemyLeap.is_hidden(en):
			return en
	return null


## 모은 적 목록을 버린다 (시험: 물리 프레임이 안 흐르는 사이 적을 새로 만들 때).
static func clear_cache() -> void:
	_frame = -1.0
	_list = []


static func _enemies(n: Node) -> Array:
	var f := EnemyAttack.now_sec()
	if f != _frame or _list.is_empty():
		_frame = f
		_list = n.get_tree().get_nodes_in_group(Enemy.GROUP)
	return _list
