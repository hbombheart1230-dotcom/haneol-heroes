class_name EnemyDashCopy
extends Node2D
## 내닫기 따라 하기 (DashCopyData): 적의 자식. 영웅(Player.dash_started)이 range_px 안에서 내닫으면 delay초 뒤
## 같은 방향으로 영웅 내닫기 거리 × distance_mult만큼 duration초에 내닫는다 (전장 경계 안). 지나간 길에 먹 꼬리 잔상 (InkPaint.TAIL).
## 예고 중·숨은 동안(뛰기)·기절·멈춤이면 건너뛴다. 따라 내닫은 뒤 공격은 평소대로 — 영웅은 내닫은 뒤 바로 돌아 치면 된다.

const NODE := &"EnemyDashCopy"

var enemy: Enemy
var data: DashCopyData
var _cool := 0.0
var _wait := -1.0
var _dir := Vector2.ZERO
var _dist := 0.0
var _left := 0.0
var _from := Vector2.ZERO
var _streak := 0.0
## 지금까지 따라 내닫은 수 (시험·재기용).
var copies: int = 0


## EnemySetup.apply: 자료가 있으면 붙이고 영웅 내닫기에 잇는다.
static func setup(e: Enemy) -> void:
	if e.data == null or e.data.dash_copy == null:
		return
	var n := EnemyDashCopy.new()
	n.name = String(NODE)
	n.enemy = e
	n.data = e.data.dash_copy
	n.top_level = true  # 잔상은 전장 좌표 그대로 (몸이 움직여도 꼬리는 지나간 자리에)
	e.add_child(n)


func _ready() -> void:
	var p := MetaRef.valid(enemy.target) as Player
	if p:
		p.dash_started.connect(on_hero_dash)


## 영웅이 내닫기 시작 (dir = 내닫는 방향).
func on_hero_dash(dir: Vector2) -> void:
	if not is_instance_valid(enemy):
		return
	var p := MetaRef.valid(enemy.target) as Player
	if p == null or _cool > 0.0 or _wait >= 0.0 or _left > 0.0 or dir == Vector2.ZERO:
		return
	if enemy.global_position.distance_to(p.global_position) > data.range_px:
		return
	_dir = dir.normalized()
	_dist = float(p.get("dash_distance") if p.get("dash_distance") != null else 240.0) * data.distance_mult
	_wait = data.delay


func _blocked() -> bool:
	return enemy.health == null or enemy.health.is_dead() or EnemyLeap.is_hidden(enemy) or enemy._stun_left > 0.0 \
		or enemy.is_frozen() or (enemy.attack != null and enemy.attack.state == EnemyAttack.State.WINDUP) \
		or (enemy.launch != null and enemy.launch.lift() > 0.0)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(enemy):
		return
	_cool = maxf(_cool - delta, 0.0)
	_streak = maxf(_streak - delta, 0.0)
	if _wait >= 0.0:
		_wait -= delta
		if _wait < 0.0:
			if _blocked():
				return
			_from = enemy.global_position
			_left = data.duration
			_cool = data.cooldown
			copies += 1
			if data.burst_vfx:
				Feedback.vfx_burst(data.burst_vfx, _from, -_dir)
			AfterImage.spawn(enemy, AfterImage.BLACK, 0.35)  # 떠난 자리 검은 잔상 (12-09 Codex: 검은 자객 = 검은 잔상)
			TraitTips.meet(enemy)
	if _left > 0.0:
		if _blocked() or enemy.has_meta(EnemyDeathPose.META):  # 내닫는 중에 기절·밀림·쓰러짐이면 멈춤 (독립 검토)
			_left = 0.0
		else:
			var step := minf(delta, _left)
			_left -= step
			var next := enemy.global_position + _dir * _dist * step / maxf(data.duration, 0.001)
			var stop := EnemyActions.charge_stop(enemy, next)  # 벽·장애물 앞에서 멈춤
			if stop.distance_to(next) > 0.5:
				_left = 0.0
			enemy.global_position = stop
			_streak = data.streak_life
	if _streak > 0.0 or _left > 0.0:
		queue_redraw()


func _draw() -> void:
	if _streak <= 0.0 or not is_instance_valid(enemy):
		return
	var to := enemy.global_position
	var d := _from - to
	if d.length() < 4.0:
		return
	var k := _streak / maxf(data.streak_life, 0.001)
	draw_set_transform(to, d.angle(), Vector2.ONE)  # 굵은 쪽이 몸, 지나온 쪽으로 가늘게 (먹빛 잔상, 붓 그림)
	draw_texture_rect(InkPaint.TAIL, Rect2(0.0, -data.streak_width * 0.5, d.length(), data.streak_width), false, Color(data.streak_color, data.streak_color.a * k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
