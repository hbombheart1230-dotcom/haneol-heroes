class_name BossChaseDash
extends Node2D
## 따라붙는 내닫기 진행 (ChaseDashData, BossStaging이 붙이고 매 물리 틱 tick): 쉼 → 예고(좁고 옅은 붉은 띠) → 내닫기 → 쉼.
## 영웅이 지금 단계의 가장 먼 공격 거리보다 멀 때만 (그 안은 기존 돌진·공격 몫). 공격 예고·공격 중·회복·등장·단계 전환 무적·
## 처치 연출·강화 고르기·대형 구성원·영웅이 쓰러진 뒤에는 하지 않고, 예고 중에 그렇게 되면 그만둔다.
## 이동은 EnemySteer.chase가 velocity_of로 가져간다 (내닫는 동안 걷기 대신). 적 아래에 붙어 함께 움직이며 예고를 그린다.

enum State { IDLE, WINDUP, DASH }

const META := &"chase_dash"

var data: ChaseDashData
var boss: Enemy
var spawner: EnemySpawner
var state: State = State.IDLE
## 내닫는 방향 (예고 중엔 영웅을 따라가고, 내닫기 시작에 굳힌다)과 갈 거리.
var dir: Vector2 = Vector2.DOWN
var travel: float = 0.0
var _timer: float = 0.0
## 내닫기에서 남은 거리 (실제로 움직인 만큼 줄인다: 속도 배율·벽에 막힘과 무관하게 travel만큼).
var _left: float = 0.0
var _last: Vector2 = Vector2.ZERO
var _stuck: float = 0.0
var _cooldown: float = 0.0
var _luck: float = 0.0
var _hit_done := false
var _forced := false
var _stop_once := 0.0
## 몇 번 내달렸나 (시뮬 보고·시험).
var dashes: int = 0
## 예고를 시작할 때마다 1씩 (등 뒤 알림 BehindTell이 새 예고를 가린다, EnemyAttack.windup_serial과 같은 쓰임). 판정에는 안 쓴다.
var windup_serial: int = 0
## 예고 테 층 (TelegraphTop, 영웅 기술 효과 위).
var _top: Node2D


static func attach(e: Enemy, sp: EnemySpawner, d: ChaseDashData) -> BossChaseDash:
	if d == null or e == null:
		return null
	var c := BossChaseDash.new()
	c.name = "ChaseDash"
	c.data = d
	c.boss = e
	c.spawner = sp
	e.add_child(c)
	c._top = TelegraphTop.attach(c, func() -> void: c._paint(c._top, false, true))
	e.move_child(c, 0)  # 발밑 띠: 무대 바닥(z 0) 위, 몸 아래 (z -1이면 바닥에 묻힌다)
	e.set_meta(META, c)
	return c


## 내닫는 중이면 이번 프레임 속도, 아니면 Vector2.INF (EnemySteer.chase가 걷기로).
static func velocity_of(e: Enemy) -> Vector2:
	var c := MetaRef.live(e, META) as BossChaseDash
	if c == null or c.state != State.DASH:
		return Vector2.INF
	var v := c.data.speed * e.speed_scale()
	var dt := e.get_physics_process_delta_time()
	if dt > 0.0:
		v = minf(v, c._left / dt)  # 남은 거리를 넘지 않는다
	return c.dir * v


## 예고·내닫기 중 (그동안 공격을 시작하지 않는다, BossStaging.can_start).
func busy() -> bool:
	return state != State.IDLE


## 지금 단계의 실제 문턱: 데이터 문턱과 (가장 긴 공격 거리 + 여유) 가운데 큰 쪽.
func threshold() -> float:
	var reach := 0.0
	var a := boss.attack
	if a:
		for p in (a.patterns if not a.patterns.is_empty() else [a.data]):
			if p is EnemyAttackData:
				reach = maxf(reach, (p as EnemyAttackData).trigger_range)
	return maxf(data.trigger_dist, reach + data.reach_margin)


## 예고·내닫기를 바로 그만둘 때 (둘이 같이 쓴다): 죽음·단계 전환 무적·대형·기절·얼음(타격 멈춤)·경직·날아감·
## 크게 밀려남, 공격 붙잡힘(주기 소환 외침 등 hold), 처치 연출·강화 고르기, 영웅이 없거나 쓰러짐.
## 대형 부르기(BossCalls)는 외칠 때 interrupt로 끊는다.
func halted() -> bool:
	if not is_instance_valid(boss) or boss.health.is_dead() or boss.phase_invuln > 0.0 or boss.formation:
		return true
	if boss.attack and boss.attack.hold_left > 0.0:
		return true
	if spawner and is_instance_valid(spawner) and (spawner.finale_playing() or BossCalls._choosing(spawner)):
		return true
	if boss.is_stunned() or boss.is_frozen() or boss.launch.active() or boss.knockback.length() > data.knock_cancel:
		return true
	if boss.reaction and boss.reaction.is_staggered():
		return true
	var p := _player()
	return p == null or p.is_dead()


## 예고를 시작·이어가도 되는 때 (그만둘 때 + 공격 예고·공격·회복 중이 아닐 때).
func allowed() -> bool:
	if halted() or BossBigBeat.active(boss) or BossDebuff.of(boss) is BossCage or BossDebuff.of(boss) is BossDragRun:  # 큰 박자 동안은 따라붙지 않음
		return false
	var a := boss.attack
	return a == null or a.state == EnemyAttack.State.READY


## 대형 부르기 등 다른 연출이 시작될 때: 예고·내닫기를 그만둔다 (없으면 아무것도 안 함).
static func interrupt(e: Enemy) -> void:
	var c := MetaRef.live(e, META) as BossChaseDash
	if c and c.busy():
		c._stop()


## 빠졌다가 다시 들어오기 (BossReentry): 쉼·문턱·걸러내기 없이 다음 틱에 예고를 시작한다. 지금 못 하면 false.
## stop_px: 이번 한 번만 영웅과 이만큼 남기고 멈춘다 (0 이하면 데이터 stop_dist).
func go_now(stop_px: float = 0.0) -> bool:
	var stop := stop_px if stop_px > 0.0 else data.stop_dist
	if state != State.IDLE or not allowed() or _dist() <= stop + data.min_dist:
		return false
	_forced = true
	_stop_once = stop_px
	return true


func _stop_dist() -> float:
	return _stop_once if _stop_once > 0.0 else data.stop_dist


func tick(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	match state:
		State.IDLE:
			if _forced:
				_forced = false
				if not allowed():
					return
			else:
				if _cooldown > 0.0 or not allowed() or _dist() <= threshold():
					return
				_luck += data.chance
				if _luck < 1.0:
					_cooldown = data.cooldown  # 이번엔 걸렀다: 한 번 쉬고 다시 본다
					return
				_luck -= 1.0
			state = State.WINDUP
			windup_serial += 1
			EnemyAttack.windups_started += 1  # 모든 예고 시작 합계 (알림이 훑을지 정한다)
			_timer = data.windup
			_aim()
			TelegraphTop.redraw(self, _top)
		State.WINDUP:
			if not allowed():
				_stop()
				return
			if not BesideHero.takes(boss):  # 소다의 띠는 나온 뒤에 방향을 안 바꾼다 (38)
				_aim()
			_timer -= delta
			if _timer <= 0.0:
				travel = BesideHero.cut(boss, dir, travel, data.min_dist)
				if travel < data.min_dist:
					_stop()
					return
				state = State.DASH
				_left = travel
				_last = boss.global_position
				_stuck = 0.0
				_hit_done = false
				dashes += 1
				TelegraphTop.redraw(self, _top)  # 예고 띠를 지운다
				return
			TelegraphTop.redraw(self, _top)  # 예고 띠가 차오른다
		State.DASH:
			if halted():
				_stop()
				return
			var moved := boss.global_position.distance_to(_last)
			_left -= moved
			_last = boss.global_position
			_stuck = _stuck + delta if moved < 0.5 else 0.0  # 벽·장애물에 막혀 안 움직이는 시간 (느려짐은 막힘 아님)
			_contact()
			if _left <= 0.5 or _stuck >= data.stuck_grace or _dist() <= _stop_dist():
				_stop()


## 영웅 쪽으로 겨누고, 영웅과 stop_dist를 남기는 거리 (최대 max_dist).
func _aim() -> void:
	var p := _player()
	if p == null:
		return
	var to := p.global_position - boss.global_position
	if to.length_squared() > 1.0:
		dir = to.normalized()
	travel = clampf(to.length() - _stop_dist(), 0.0, data.max_dist)
	var beside := BesideHero.dash_to(boss, p.global_position, _stop_dist(), data.max_dist)  # 소다만: 영웅을 덮는 자리에 멈추게 되면 옆 자리로 (38)
	if beside != Vector2.INF:
		dir = beside.normalized()
		travel = beside.length()


func _stop() -> void:
	if state == State.DASH:
		_cooldown = data.cooldown
	elif state == State.WINDUP:
		_cooldown = minf(data.cooldown, 1.0)  # 그만둔 예고는 짧게 쉬고 다시
	state = State.IDLE
	_stop_once = 0.0
	TelegraphTop.redraw(self, _top)


## 닿으면 피해 (contact_damage > 0일 때, 내닫기 한 번에 한 번).
func _contact() -> void:
	if data.contact_damage <= 0 or _hit_done:
		return
	var p := _player()
	if p and p.global_position.distance_to(boss.global_position) <= boss.body_radius * boss.size_mult + p.body_radius:
		var prev := HitLog.cur  # 맞은 기록: enemy.gd의 cur 창 밖에서 불리므로 우두머리를 직접 넣는다
		HitLog.cur = boss
		_hit_done = p.apply_contact_damage(0.0, data.contact_damage, &"attack")
		HitLog.cur = prev


func _dist() -> float:
	var p := _player()
	return boss.global_position.distance_to(p.global_position) if p else 0.0


func _player() -> Player:
	var t := MetaRef.valid(boss.target if is_instance_valid(boss) else null)
	return t as Player


## 예고: 발밑에서 갈 끝까지 좁은 띠가 차오른다 (TelegraphPaint.band, 피해 돌진 띠보다 좁고 옅게).
## 채움은 이 노드(발밑), 테는 _top (TelegraphTop, 영웅 기술 효과 위).
func _draw() -> void:
	_paint(self, true, false)


func _paint(c: CanvasItem, fill: bool, rim: bool) -> void:
	if state != State.WINDUP or travel <= 0.0:
		return
	var k := 1.0 - clampf(_timer / maxf(data.windup, 0.01), 0.0, 1.0)
	var flash := _timer <= Enemy.ai_data().strike_flash_time
	c.draw_set_transform(Vector2.ZERO, -boss.global_rotation, Vector2.ONE)
	modulate.a = data.band_alpha
	TelegraphPaint.band(c, Vector2.ZERO, dir * travel, dir.orthogonal() * data.band_half_width, k, flash, fill, rim,
		false)  # 피해 없는 쫓기 돌진: 인주 띠 없이 (빨강은 피해 있는 예고만)
