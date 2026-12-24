class_name TutorialSparring
extends RefCounted
## 조작 안내의 연습 상대 (TutorialDirector에서 분리): 지금 단계에 practice_enemy가 있으면 플레이어 위쪽에
## 한 마리를 세운다. 쓰러지면 잠시 뒤 다시 나오고, 그런 단계가 끝나면(건너뛰어도) 치운다.
## 연습 상대는 잡몹이 아니다: 튼튼하고(체력이 반 밑으로 내려가면 다시 가득), 잡몹 수·체력 배율(많이·약하게 변형)을 받지 않고
## (is_practice 표시), 단계가 끝나 치울 때는 조용히 사라지지 않고 쓰러진다 (후련하게).
## 연타 마무리 단계는 둘레에 허수아비 몇을 더 세우고 (TutorialStep.crowd), 기술이 나가는 순간 모두 날린다 (burst): 처음 하는 사람의 첫 시원한 순간.
## 상대의 수치: 허수아비 data/tutorial/practice_dummy.tres (공격 없음), 회피 상대 practice_enemy.tres (피해 0 예고).

const PRACTICE_META := &"tutorial_practice"
## 연습 상대를 쓰러뜨리는 마지막 한 대의 피해 숫자.
const FELL_DAMAGE := 40

var main: Node
var data: TutorialData
## 지금 서 있는 연습 상대 (없거나 쓰러졌으면 null).
var enemy: Enemy
## 둘레 허수아비 (마무리 단계만).
var crowd: Array = []
var _wanted: EnemyData
var _respawn_left := 0.0
var _distance := 0.0


func _init(m: Node, d: TutorialData) -> void:
	main = m
	data = d


## 단계가 바뀔 때: 필요한 상대를 세우거나 치운다.
func sync(step: TutorialStep) -> void:
	var want: EnemyData = step.practice_enemy if step else null
	if want == null:
		clear()
		return
	_distance = step.practice_distance if step.practice_distance > 0.0 else data.practice_distance
	if want != _wanted or (not _alive() and _respawn_left <= 0.0):  # 방금 날아간 같은 상대는 tick이 잠시 뒤 세운다
		_remove()
		_wanted = want
		_spawn()
	if step.crowd > 0 and crowd.is_empty():
		_spawn_crowd(step.crowd)
	elif step.crowd <= 0:
		_drop_crowd()


## 물리 틱마다: 쓰러진 상대를 잠시 뒤 다시 세운다.
func tick(delta: float) -> void:
	for e: Variant in crowd:
		if _living(e):
			_refill(e)
	if _alive():
		_refill(enemy)
		return
	if _wanted == null:
		return
	_respawn_left -= delta
	if _respawn_left <= 0.0:
		_spawn()


func clear() -> void:
	_wanted = null
	_drop_crowd()
	_remove()


## 연습 상대 표시 (적 수·체력 배율을 곱하는 곳은 이 표시가 있으면 건너뛴다).
static func is_practice(e: Node) -> bool:
	return e != null and e.has_meta(PRACTICE_META)


## 체력이 refill 비율 아래로 내려가면 가득 채운다 (한 번에 그 이상 깎는 일이 없을 만큼 튼튼해서 쓰러질 일은 없다).
func _refill(e: Enemy) -> void:
	var h := e.health
	if h and not h.is_dead() and float(h.current) < float(h.max) * data.practice_refill_below:
		h.current = h.max


func _alive() -> bool:
	return _living(enemy)


static func _living(e: Variant) -> bool:
	return is_instance_valid(e) and not (e as Enemy).is_queued_for_deletion() and not (e as Enemy).health.is_dead()


## 둘레 허수아비: 상대 앞뒤로 부채처럼 (가까운 줄·먼 줄 번갈아).
func _spawn_crowd(n: int) -> void:
	var sp: EnemySpawner = main.spawner
	var player: Player = main.player
	if sp == null or player == null or _wanted == null:
		return
	for i in n:
		var a := -PI * 0.5 + deg_to_rad(110.0) * (float(i) / maxf(n - 1, 1.0) - 0.5)
		var e := sp.spawn_at(_wanted, player.global_position + Vector2.from_angle(a) * _distance * (1.0 if i % 2 == 0 else 1.5), _mark)
		if e:
			crowd.append(e)


## 마무리 기술이 나갔다: 둘레 허수아비와 상대가 모두 영웅 반대쪽으로 날아간다. 상대는 tick이 잠시 뒤 다시 세운다.
func burst() -> void:
	var all: Array = crowd.filter(_living)
	crowd.clear()
	if all.is_empty():
		return
	if _alive():
		all.append(enemy)
	EnemyFling.kill_live = -all.size()  # 싸움의 '한 번에 셋까지' 말고 여기서는 모두 난다 (끝나면 0부터 다시 센다)
	for e: Enemy in all:
		e._last_hit_dir = Vector2.ZERO  # 영웅에게서 바깥으로 (EnemyFling.kill)
		e.hit_power = HitReaction.Power.HEAVY
		_fell(e)
	EnemyFling.kill_live = maxi(EnemyFling.kill_live, 0)  # 날지 못한 몸이 있어도 셈이 밑에 남지 않게


## 연습 상대를 쓰러뜨린다: 튼튼한 체력만큼의 큰 피해 숫자(1200)가 뜨지 않게 남은 체력을 줄여 두고 친다 (진짜 싸움의 숫자와 달라 헷갈린다).
static func _fell(e: Enemy) -> void:
	e.health.current = mini(e.health.current, FELL_DAMAGE)
	e.health.damage(FELL_DAMAGE)


func _drop_crowd() -> void:
	for e: Variant in crowd:
		if _living(e):
			(e as Enemy).queue_free()
	crowd.clear()


static func _mark(e: Enemy) -> void:
	e.hp_mult = 1.0  # 체력 배율 없음
	e.set_meta(PRACTICE_META, true)


func _spawn() -> void:
	var sp: EnemySpawner = main.spawner
	var player: Player = main.player
	if data == null or sp == null or player == null or _wanted == null:
		return
	_respawn_left = data.practice_respawn
	enemy = sp.spawn_at(_wanted, player.global_position + Vector2(0, -_distance), _mark)
	if enemy:
		enemy.killed.connect(_on_killed)


func _on_killed(e: Enemy) -> void:
	if e == enemy:
		enemy = null


func _remove() -> void:
	if _alive():
		if _wanted == null and enemy.data.attack != null and not enemy.health.is_dead():
			_fell(enemy)  # 공격하던 상대는 단계를 마치면 쓰러진다
		else:
			enemy.queue_free()
	enemy = null
