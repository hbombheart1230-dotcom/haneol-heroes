class_name BossLeap
extends Node2D
## 우두머리 짧은 내닫기 (빠져나오기 A·거리 맞추기 B·회피 C가 같이 씀, 메인 12-08 사용자 승인): 예고 → 정한 방향으로 travel px → 끝.
## 따라붙는 내닫기(BossChaseDash)와 따로: 방향을 예고 시작에 굳히고, 영웅 쪽이 아니어도 된다. 이동은 EnemySteer.chase가 velocity_of로.
## 예고 그림: RING = 몸 둘레 붉은 붓 고리 (빠져나오기), BAND = 갈 길 붉은 붓 띠 (거리 맞추기 — 바로 공격이 붙는다), NONE = 없음.

enum State { IDLE, WINDUP, MOVE }
enum Look { NONE, RING, BAND }

const META := &"boss_leap"
## 막혀 안 움직이면 이만큼(초) 뒤 끝낸다.
const STUCK := 0.25

var boss: Enemy
var state: State = State.IDLE
var look: Look = Look.NONE
var dir: Vector2 = Vector2.DOWN
var travel: float = 0.0
var speed: float = 1000.0
var windup: float = 0.0
var ring_radius: float = 120.0
## 예고가 끝나 움직이기 시작할 때 (풀기·밀기)와 다 움직였을 때 (바로 공격·부르기).
var on_go: Callable
var on_end: Callable
var _timer: float = 0.0
var _left: float = 0.0
var _last: Vector2 = Vector2.ZERO
var _stuck: float = 0.0
## 몇 번 했나 (시험·측정).
var leaps: int = 0


static func of(e: Enemy) -> BossLeap:
	var c := MetaRef.live(e, META) as BossLeap
	if c == null and is_instance_valid(e):
		c = BossLeap.new()
		c.name = "BossLeap"
		c.boss = e
		e.add_child(c)
		e.move_child(c, 0)  # 발밑: 몸 아래
		e.set_meta(META, c)
	return c


static func busy_of(e: Enemy) -> bool:
	var c := MetaRef.live(e, META) as BossLeap
	return c != null and c.state != State.IDLE


## 시작 (쉬는 중일 때만). 걸었으면 true.
func start(p_dir: Vector2, p_travel: float, p_windup: float, p_speed: float, p_look: Look, go: Callable = Callable(), end: Callable = Callable()) -> bool:
	if state != State.IDLE or p_travel <= 1.0 or p_dir == Vector2.ZERO:
		return false
	dir = p_dir.normalized()
	travel = p_travel
	windup = maxf(p_windup, 0.0)
	speed = maxf(p_speed, 1.0)
	look = p_look
	on_go = go
	on_end = end
	_timer = windup
	state = State.WINDUP
	set_physics_process(true)
	queue_redraw()
	if windup <= 0.0:
		_go()
	return true


## 움직이는 중이면 이번 프레임 속도, 아니면 Vector2.INF (EnemySteer.chase가 걷기로).
static func velocity_of(e: Enemy) -> Vector2:
	var c := MetaRef.live(e, META) as BossLeap
	if c == null or c.state != State.MOVE:
		return Vector2.INF
	var v := c.speed
	var dt := e.get_physics_process_delta_time()
	if dt > 0.0:
		v = minf(v, c._left / dt)
	return c.dir * v


func _physics_process(delta: float) -> void:
	if state == State.IDLE:
		set_physics_process(false)
		return
	if not is_instance_valid(boss) or boss.health.is_dead() or boss.phase_invuln > 0.0:
		_stop()
		return
	if state == State.WINDUP:
		_timer -= delta
		queue_redraw()
		if _timer <= 0.0:
			_go()
		return
	var moved := boss.global_position.distance_to(_last)
	_left -= moved
	_last = boss.global_position
	_stuck = _stuck + delta if moved < 0.5 else 0.0
	if _left <= 0.5 or _stuck >= STUCK:
		var end := on_end
		_stop()
		if end.is_valid():
			end.call()


func _go() -> void:
	state = State.MOVE
	_left = travel
	_last = boss.global_position
	_stuck = 0.0
	leaps += 1
	queue_redraw()
	if on_go.is_valid():
		on_go.call()


func _stop() -> void:
	state = State.IDLE
	on_go = Callable()
	on_end = Callable()
	queue_redraw()


## 예고: 고리(빠져나오기) 또는 띠(거리 맞추기), 붉은 붓 (TelegraphPaint, 적 예고 빨강 규칙 그대로).
func _draw() -> void:
	if state != State.WINDUP or look == Look.NONE or windup <= 0.0:
		return
	var k := 1.0 - clampf(_timer / windup, 0.0, 1.0)
	var flash := _timer <= Enemy.ai_data().strike_flash_time
	draw_set_transform(Vector2.ZERO, -boss.global_rotation, Vector2.ONE)
	if look == Look.RING:
		TelegraphPaint.circle(self, Vector2.ZERO, ring_radius, k, flash, true, true, float(boss.get_instance_id() % 97))
	else:
		TelegraphPaint.band(self, Vector2.ZERO, dir * travel, dir.orthogonal() * 16.0, k, flash, true, true)
