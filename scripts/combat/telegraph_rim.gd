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
var _drawn: Variant = null  # 마지막으로 그린 테의 값 (_sig), null = 매 틀 그리는 예고
var _top_was := false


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
	_pin(on and ChargeRun.running(enemy))
	if on or _was:
		var sig: Variant = _sig() if on else null
		if sig == null or _drawn == null or sig != _drawn:
			queue_redraw()  # 테 모양이 바뀐 틀만 (끊김 12-29), 끝난 그 프레임에 한 번 더 (지우기)
		_drawn = sig
		var top := on and EnemyArt.fill_on_top(enemy)
		if top or _top_was:
			fill_top.queue_redraw()  # 채움은 차오르니 매 틀, 위 층에 있을 때만
		_top_was = top
		if on and enemy.tell_floor:
			enemy.tell_floor.late()
	_was = on
	if on:
		_rank()
		TellOwnBody.update(enemy, self, fill_top)  # 치는 적의 몸짓을 띠가 덮지 않게


## 테 그림(EnemyArt.telegraph_part RIM)이 보는 값 모두. null = 매 틀 바뀌는 예고 (달리는 돌진·조준선·지옥 신호), [] = 그릴 것 없음.
func _sig() -> Variant:
	var e := enemy
	var a := e.attack
	var s := TelegraphStyleData.default()
	if ChargeRun.running(e) or a.data.kind == EnemyAttackData.Kind.SHOOT or BossHell.turn_stamp_scale(e) > 0.0 \
			or s.look == TelegraphStyleData.NOW or s.stamp_idle > 0.0:
		return null
	if EnemyLeap.tell_hidden(e) or PilsalThreat.hides_tell(a):
		return []
	if not EnemyArt.floor_shown(a, false):
		var ts := TellShowData.get_default()
		return null if ts.no_floor(a.tell_level) and ts.slam_mark else []
	var d := a.data
	var flash := EnemyArt.flashing(e, false)
	return [d, d.kind, d.radius, d.length, d.width, d.angle_degrees, d.ring_inner, d.band_tilt_deg, e.to_local(a.aim_origin), e.to_local(a.target_point),
		a.aim_dir, flash, TellFirst.near(e), not flash and TelegraphOverlap.quiet(e), s.dark_floor(), s.rim_tint,
		d.has_meta(CommanderKit.BIG), CommanderKit.tier_of(e)]


## 곧 맞을 것은 또렷하게, 나머지 졸병 예고는 옅게 (TellFirst). 새 예고는 바로, 뜬 뒤에는 짧게 스며 바뀐다.
func _rank() -> void:
	var s := TelegraphStyleData.default()
	var a := TellFirst.alpha(enemy)
	var fill := TellFirst.fill(enemy)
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
