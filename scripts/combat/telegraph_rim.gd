class_name TelegraphRim
extends Node2D
## 적 예고의 테두리만 기술 효과 위 층에 (색 규칙 B, 사용자 2026-11-24): 채움은 적 노드(바닥)에, 테두리는 여기서
## 절대 z(EnemyAIData.telegraph_rim_z, 기본 22: 검기 4·효과 5·타격 섬광 20·탄 부서짐 21 위)로 그려
## 큰 기술이 터져도 예고 선은 늘 보인다. 적과 같은 좌표계 (위치·변형 없음).

var enemy: Enemy
var _was: bool = false
var _serial := -1  # 진하기를 맞춘 예고 (EnemyAttack.windup_serial)
## 영웅 가까운 예고의 채움 (테 바로 밑 z, 옅게): EnemyArt.fill_on_top일 때만 그린다.
var fill_top: Node2D
var _top_was := false
## 마지막으로 그린 테가 본 값 (_same_rim): 그대로면 다시 그리지 않는다 (끊김 12-29). _kept = 견줄 값이 있나.
var _kept := false
var _data: EnemyAttackData
var _dir := Vector2.ZERO
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _look := 0
## 마지막으로 재질에 넣은 값 (TellOwnBody.update).
var own_data: EnemyAttackData
var own_at := Vector2.INF
var own_hero := Vector2.INF
var own_look := 0.0


func _ready() -> void:
	name = "TelegraphRim"
	z_as_relative = false
	z_index = Enemy.ai_data().telegraph_rim_z
	fill_top = Node2D.new()
	fill_top.name = "FillTop"
	fill_top.z_index = -1  # 테(22) 바로 밑 = 21: 영웅 효과·타격 섬광(20) 위
	fill_top.modulate.a = Enemy.ai_data().tell_near_fill_alpha
	fill_top.draw.connect(_draw_fill_top)
	add_child(fill_top)


func _process(_delta: float) -> void:
	var on := enemy != null and EnemyArt.telling(enemy)
	var runs := on and ChargeRun.running(enemy)
	_pin(runs)
	if not on:
		if _was:
			queue_redraw()  # 끝난 그 프레임에 한 번 (지우기)
			if _top_was:
				fill_top.queue_redraw()
		_was = false
		_top_was = false
		_kept = false
		return
	_was = true
	if runs:
		_kept = false  # 달리는 동안의 띠는 견주지 않는다: 앞 예고의 값도 버린다
	var near := TellFirst.near(enemy)
	if runs or not _same_rim(near):
		queue_redraw()
	var top := runs or EnemyArt.fill_on_top(enemy)
	if top or _top_was:
		fill_top.queue_redraw()  # 채움은 차오르니 매 틀, 위 층에 있을 때만
	_top_was = top
	if not top and enemy.tell_floor:
		enemy.tell_floor.late()
	_rank(near)
	TellOwnBody.update(enemy, self, fill_top)  # 치는 적의 몸짓을 띠가 덮지 않게


## 지난번에 그린 테와 똑같은 그림이 나오나 (EnemyArt.telegraph_part RIM이 보는 값). 졸병의 바닥 예고만 본다:
## 적장·조준선·숨은 몸·바닥 예고 없는 판은 늘 false = 매 틀 그린다. 그리는 값(약 4µs + 부름)보다 싸야 하므로 배열을 만들지 않는다.
func _same_rim(near: int) -> bool:
	var a := enemy.attack
	var d := a.data
	var s := TelegraphStyleData.default()
	if d.kind == EnemyAttackData.Kind.SHOOT or s.stamp_idle > 0.0 or s.look == TelegraphStyleData.NOW or EnemyLeap.is_hidden(enemy) \
			or not TelegraphOverlap.is_grunt(enemy) or not EnemyArt.floor_shown(a, false):
		_kept = false
		return false
	var at := enemy.global_position
	var from := a.aim_origin - at
	var to := a.target_point - at
	var flash := EnemyArt.flashing(enemy, false)
	var look := near * 8 + int(flash) * 4 + int(not flash and TelegraphOverlap.quiet(enemy)) * 2 + int(s.dark_floor())
	var same := _kept and look == _look and d == _data and a.aim_dir == _dir and from == _from and to == _to
	_kept = true
	_look = look
	_data = d
	_dir = a.aim_dir
	_from = from
	_to = to
	return same


## 곧 맞을 것은 또렷하게, 나머지 졸병 예고는 옅게 (TellFirst). 새 예고는 바로, 뜬 뒤에는 짧게 스며 바뀐다.
func _rank(near: int = -1) -> void:
	var s := TelegraphStyleData.default()
	var a := TellFirst.alpha(enemy)
	var fill := TellFirst.fill(enemy, near)
	if _serial != enemy.attack.windup_serial:
		_serial = enemy.attack.windup_serial
	else:
		var step := get_process_delta_time() / maxf(s.first_blend, 0.001)
		a = move_toward(modulate.a, a, step)
		fill = move_toward(fill_top.modulate.a, fill, step)
	if modulate.a != a:
		modulate.a = a
	if fill_top.modulate.a != fill:
		fill_top.modulate.a = fill


## 돌진 몸이 달리는 동안 띠를 땅에 박아 둔다: 띠를 그린 뒤 트윈이 몸을 옮기므로, 적의 자식으로 그리면 띠가 한 틀씩 몸 따라 앞으로 끌려간다 (12-28).
func _pin(fixed: bool) -> void:
	if fixed == top_level:
		return
	top_level = fixed
	transform = Transform2D.IDENTITY


func _draw_fill_top() -> void:
	if enemy and EnemyArt.fill_on_top(enemy):
		EnemyArt.telegraph_part(enemy, fill_top, EnemyArt.FILL)


func _draw() -> void:
	if enemy:
		TelegraphPaint.near = TellFirst.near(enemy)
		EnemyArt.telegraph_part(enemy, self, EnemyArt.RIM)
		TelegraphPaint.near = 0
