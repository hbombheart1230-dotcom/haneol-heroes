class_name AimMark
extends Node2D
## 지금 맞는 적의 발밑 표시 (AimKeepData mark_*, 사용자 12-23 약속): 짧은 붓 획 둘, 먹 + 옅은 테. 고리 아님, 빨강·보라 아님.
## 적의 속자식(INTERNAL_MODE_FRONT)이라 몸 그림보다 먼저 그려지고 저절로 따라간다 — 대상이 바뀔 때만 한 번 그린다 (매 프레임 다시 그림 없음).
## 같은 붓 그림 한 장(InkPaint.STROKE)이라 그리기 호출은 하나. 시뮬(GameTime.clock)·부른 동료는 없음.

const LOOK_EVERY := 0.1

var _on: Enemy
var _left := 0.0


## AutoAttack.tick이 부른다. 바뀐 게 없으면 아무 일도 안 한다.
static func tick(a: AutoAttack, delta: float, nodes: Array) -> void:
	var fb := Feedback.instance
	if fb == null or fb.player != a.player or GameTime.clock.is_valid():
		return
	if is_instance_valid(a.mark):
		if not a.mark._due(delta):
			return
	else:
		a.mark = null
	var want := wanted(a, nodes)
	if want == null:
		if a.mark:
			a.mark.queue_free()
			a.mark = null
		return
	if a.mark == null:
		a.mark = AimMark.new()
	a.mark.show_on(want)


func _due(delta: float) -> bool:
	_left -= delta
	if _left > 0.0 and is_instance_valid(_on) and not _on.health.is_dead():
		return false
	_left = LOOK_EVERY
	return true


## 표시할 적: 마지막에 친 것, 없으면 붙잡은 적. 칼 닿는 곳만 붙잡는 영웅은 곁에 산 적이 여럿일 때만.
static func wanted(a: AutoAttack, nodes: Array) -> Enemy:
	var k := AimKeepData.get_default()
	var d := a.stats()
	var md := AimKeep.mode(d)
	if md == AimKeep.Mode.OFF or not k.mark:
		return null
	var from := a.player.global_position
	var held := a.keep.held(a.player, d)
	if md == AimKeep.Mode.MELEE_REACH:
		return held if held and near_count(nodes, from, d.melee_range * k.mark_near_mult) >= k.mark_melee_min else null
	if is_instance_valid(a.keep.struck) and AimKeep.seen(a.keep.struck, from, AimKeep.view_of(a.player, d)):
		return a.keep.struck
	return held


static func near_count(nodes: Array, from: Vector2, reach: float) -> int:
	var n := 0
	for e in nodes:
		if is_instance_valid(e) and e is Enemy and (e as Enemy).health and not (e as Enemy).health.is_dead() \
				and (e as Enemy).global_position.distance_squared_to(from) <= reach * reach:
			n += 1
	return n


func show_on(e: Enemy) -> void:
	if e == _on and get_parent() == e:
		return
	_on = e
	if get_parent():
		get_parent().remove_child(self)
	e.add_child(self, false, Node.INTERNAL_MODE_FRONT)
	position = Vector2.ZERO
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, ^"modulate:a", 1.0, AimKeepData.get_default().mark_in)
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_on):
		return
	var k := AimKeepData.get_default()
	var body := _on.body_radius * EnemySprite.look(_on)
	var ln := clampf(body * k.mark_len_k, k.mark_len_min, k.mark_len_max)
	var foot := Vector2(0.0, body * k.mark_down_k + k.mark_down)
	var tilt := deg_to_rad(k.mark_tilt_deg)
	for pass_i in 2:  # 옅은 테 둘 먼저, 먹 둘 (같은 그림 = 한 묶음)
		var grow := k.mark_edge_px if pass_i == 0 else 0.0
		for i in 2:
			var at := foot + Vector2(ln * (0.16 if i == 1 else -0.08), k.mark_gap * i)
			var size := Vector2(ln * (0.72 if i == 1 else 1.0) + grow * 2.0, ln * k.mark_thick_k + grow * 2.0)
			InkPaint.stamp(self, InkPaint.STROKE, at, tilt, size, k.mark_edge if pass_i == 0 else k.mark_ink)
