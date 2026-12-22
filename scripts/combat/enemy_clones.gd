class_name EnemyClones
extends Node
## 분신 (CloneData): 진짜 적의 자식 노드. 영웅이 trigger_px 안에 오면 연기 속에 가짜를 세우고 진짜는 셋 가운데 아무 자리로.
## 가짜는 전장(EnemySpawner)의 보통 적이라 영웅 자동 겨냥에 걸린다 — 대신 죽지 않고(killable 끔) 한 대 맞으면 연기로 사라진다
## (처치 신호가 없으니 처치 수·경험치·물결 진행에 안 들어감). 진짜가 쓰러지거나 life초가 지나도 사라진다. 진짜만 발밑 그림자 (EnemyArt), 가짜는 살짝 비침 (decoy_alpha, 노드 알파).

const NODE := &"EnemyClones"
## 가짜 표시 (값 = 진짜 Enemy).
const DECOY := &"clone_decoy"

var enemy: Enemy
var data: CloneData
var _decoys: Array[Enemy] = []
var _wait := 0.0
var _life := 0.0
const DATA_META := &"clone_decoy_data"


## EnemySetup.apply: 분신 자료가 있는 진짜면 노드를 붙이고, 가짜면 죽지 않게·맞으면 사라지게.
static func setup(e: Enemy) -> void:
	if e.has_meta(DECOY):
		e.health.killable = false
		var real := MetaRef.live(e, DECOY) as Enemy
		if real and real.data and real.data.clones:
			e.modulate = Color(AfterImage.INK.r, AfterImage.INK.g, AfterImage.INK.b, real.data.clones.decoy_alpha)  # 가짜는 비치는 먹빛 사본 (12-09 Codex: 분신 = 먹 사본) (몸 노드 — 그림 노드 색은 맞음 번쩍임이 프레임마다 씀)
		e.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _f: float, _g: int) -> void: vanish(e), CONNECT_ONE_SHOT)
		e.health.not_killable.connect(func(_a: Node) -> void: vanish(e), CONNECT_ONE_SHOT)  # 체력 이상 한 방은 damaged 없이 이쪽만 (독립 검토)
		return
	if e.data == null or e.data.clones == null:
		return
	var n := EnemyClones.new()
	n.name = String(NODE)
	n.enemy = e
	n.data = e.data.clones
	e.add_child(n)


static func is_decoy(e: Node) -> bool:
	return e != null and e.has_meta(DECOY)


## 가짜 하나를 연기로 지운다 (처치 아님). ghost = 먹 잔상 (트리에서 빠지는 중에는 부모가 add_child를 못 받아 잔상 노드가 남으므로 끔).
static func vanish(e: Enemy, ghost := true) -> void:
	if not is_instance_valid(e) or e.is_queued_for_deletion():
		return
	var real := MetaRef.live(e, DECOY) as Enemy
	var d := real.data.clones if real and real.data else null
	if d and d.puff:
		Feedback.vfx_burst(d.puff, e.global_position, Vector2.UP)
	if ghost:
		AfterImage.spawn(e, AfterImage.INK, 0.35)  # 먹 사본이 흩어진다
	e.queue_free()


## 가짜 자료: 진짜 사본에서 치기·닿기 피해·경험치·성질·분신을 뺀다 (걸음·그림은 같음). 진짜 자료마다 한 번.
static func decoy_data(src: EnemyData) -> EnemyData:
	if src.has_meta(DATA_META):  # 진짜 자료(판마다 새 난이도 사본)에 붙여 둔다 — 정적 표가 판마다 자라지 않게 (독립 검토)
		return src.get_meta(DATA_META)
	var d := src.duplicate() as EnemyData
	d.clones = null
	d.dash_copy = null
	d.contact_damage = 0
	d.xp = 0
	d.traits = d.traits.duplicate()
	d.traits.clear()
	if d.attack:
		var a := d.attack.duplicate() as EnemyAttackData
		a.trigger_range = 0.0
		a.damage = 0
		d.attack = a
	src.set_meta(DATA_META, d)
	return d


func _physics_process(delta: float) -> void:
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead() or enemy.has_meta(EnemyDeathPose.META):  # 쓰러짐·물러남도 (독립 검토)
		_clear()
		return
	_decoys.assign(_decoys.filter(func(x: Variant) -> bool: return is_instance_valid(x) and not (x as Object).is_queued_for_deletion()))  # filter는 형 없는 배열 (assign으로), 풀린 가짜는 형 인자로 받지 않게
	if not _decoys.is_empty():
		_life -= delta
		if _life <= 0.0:
			_clear()
		return
	_wait -= delta
	var hero := MetaRef.valid(enemy.target) as Node2D
	if _wait > 0.0 or hero == null or enemy.global_position.distance_to(hero.global_position) > data.trigger_px:
		return
	split(hero.global_position)


## 나뉜다: 진짜 자리와 옆 둘에 연기, 가짜를 세우고 진짜는 세 자리 가운데 하나로.
func split(hero_at: Vector2) -> void:
	var sp := enemy.get_parent() as EnemySpawner
	if sp == null:
		return
	var here := enemy.global_position
	TraitTips.meet(enemy)  # 처음 갈라질 때 이름 + 한 줄
	var side := (hero_at - here).normalized().orthogonal() * data.side_px
	var spots: Array[Vector2] = [here]
	for i in data.count:
		spots.append(here + side * (1.0 if i % 2 == 0 else -1.0) * (1 + i / 2))
	var real_at: Vector2 = spots[sp.rng.randi() % spots.size()]  # 전장 난수 (시뮬 씨앗 그대로)
	spots.erase(real_at)
	var src := enemy.data
	for p in spots:
		AfterImage.spawn(enemy, AfterImage.INK, 0.4, p)  # 진짜 자리에서 먹 사본이 갈라져 나간다
		var d := sp.spawn_at(decoy_data(src), p, func(x: Enemy) -> void: x.set_meta(DECOY, enemy), true)
		if d:
			_decoys.append(d)
	enemy.global_position = real_at
	if data.puff:
		Feedback.vfx_burst(data.puff, here, Vector2.UP)
		for d in _decoys:
			Feedback.vfx_burst(data.puff, d.global_position, Vector2.UP)
	_life = data.life
	_wait = data.every


func _clear(ghost := true) -> void:
	for d: Variant in _decoys:  # 이미 풀린 가짜는 형 인자(Enemy)로 넘기면 SCRIPT ERROR라 먼저 거른다 (노량 보통 시뮬 12-09)
		if is_instance_valid(d):
			vanish(d as Enemy, ghost)
	_decoys.clear()


func _exit_tree() -> void:
	_clear(false)
