class_name StarGatherFx
extends Node2D
## 성좌진 몰아치기 '모이는 별빛' (32): 별마다 빛줄기가 흘러나와 가장 센 적 하나에 모이고, 다 모이면 하늘에서 빛 한 줄기가 그 적에게 내리꽂힌다.
## 닿기 gather_lock초 전에 자리를 정한다: 그 뒤에 뛰어 피하면 빗나간다. 고른 자리에서 PICK 안에서만 따라간다.
## 흐르는 가는 빛줄기만 몸 위 (예고 테 아래), 내리꽂는 빛과 별은 바닥 층 (적의 등 뒤). 그 적만 한 번 맞는다. 그리기 둘 (빛줄기, 별).

const SEG := 9

var ctx: SkillContext
var pts := PackedVector2Array()  # 세계 자리
var foe: Enemy
var damage := 0
var d: StarFormData
var hits := 0
var struck := false
var _t := 0.0
var _far := 1.0
var _tall := 90.0
var _turn := 0.0


static func spawn(p_ctx: SkillContext, p_pts: PackedVector2Array, p_foe: Enemy, p_damage: int) -> StarGatherFx:
	var fx := StarGatherFx.new()
	fx.ctx = p_ctx
	fx.pts = p_pts
	fx.foe = p_foe
	fx.damage = p_damage
	fx.d = StarFormData.get_default()
	fx._turn = VfxRng.f() * TAU
	for p in p_pts:
		fx._far = maxf(fx._far, p.distance_to(p_foe.global_position))
	fx.z_as_relative = false
	fx.z_index = 5
	p_ctx.add_to_world(fx, p_foe.global_position)
	return fx


func strike_at() -> float:
	return d.wait + d.gather_late + d.gather_flow


func _physics_process(delta: float) -> void:
	_t += delta
	if not struck:
		_track()
		if _t >= strike_at():
			struck = true
			SjBrushMesh.under(self)
			_strike()
	queue_redraw()
	if _t >= strike_at() + d.gather_glow:
		queue_free()


## 고른 적을 따라간다. 쓰러졌으면 둘레의 다음 센 적, 없으면 그 자리.
func _track() -> void:
	if not is_instance_valid(ctx.player) or _t >= strike_at() - d.gather_lock:
		return
	if not (is_instance_valid(foe) and foe.health.is_alive()):
		var next := StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(global_position, d.gather_reach), pts[-1]))
		if next == null:
			return
		foe = next
	_tall = clampf(-GuardIcon.head_top(foe, GuardIconData.get_default()), 45.0, 170.0)
	global_position = pts[-1] + (foe.global_position - pts[-1]).limit_length(StrongestFoe.PICK)


## 내리꽂힌 빛 안에 그 적이 있나 (몸 반지름까지).
func lands() -> bool:
	return is_instance_valid(foe) and foe.health.is_alive() and foe.global_position.distance_to(global_position) <= d.gather_hit + foe.body_radius * foe.size_mult


func _strike() -> void:
	if not is_instance_valid(ctx.player) or ctx.player.is_dead():
		return
	if lands() and JeongForms.strike(ctx, foe, damage, true):
		hits += 1
	ctx.shake(d.gather_shake)
	if Feedback.instance:
		Feedback.instance.play(&"gugak_big", 0.0)


## 별 p에서 적까지 가는 길의 k 자리 (노드 기준): 옆으로 살짝 휜다.
func _way(p: Vector2, side: float, k: float) -> Vector2:
	var from := p - global_position
	var to := Vector2(0, -_tall * 0.4)
	var mid := (from + to) * 0.5 + (to - from).orthogonal() * d.gather_bow * side
	return from.lerp(mid, k).lerp(mid.lerp(to, k), k)


func _draw() -> void:
	if _t < d.wait:
		return
	var lines := StarTail.new()
	var heart := Vector2(0, -_tall * 0.4)
	if not struck:
		var came := 0
		for i in pts.size():
			var late := d.gather_late * pts[i].distance_to(global_position) / _far
			var k := (_t - d.wait - late) / d.gather_flow * (1.0 + d.gather_len)  # 머리가 닿은 뒤 꼬리까지 빨려 든다
			if k <= 0.0:
				continue
			var head := clampf(k, 0.0, 1.0)
			var tail := clampf(k - d.gather_len, 0.0, 1.0)
			came += 1 if k >= 1.0 else 0
			if head - tail < 0.02:
				continue
			var way := PackedVector2Array()
			for q in SEG:
				way.append(_way(pts[i], 1.0 if i % 2 == 0 else -1.0, lerpf(head, tail, float(q) / (SEG - 1))))
			lines.add(way, d.gather_px, 1.0, true)
		lines.flush(self)
		if came > 0:
			_star(heart, _tall * d.gather_star * 0.5 * came / pts.size(), 1.0)
		return
	var k := clampf((_t - strike_at()) / d.gather_glow, 0.0, 1.0)
	var a := 1.0 - k * k
	lines.add(_fall(),
		d.gather_fall_px * lerpf(1.0, 0.35, k), a, true)
	lines.flush(self)
	_star(heart, _tall * d.gather_star * lerpf(0.75, 1.0, 1.0 - pow(1.0 - k, 4.0)), a)


func _star(at: Vector2, px: float, a: float) -> void:
	var s := StarBrush.new()
	s.add(at, px, 1.0, _turn, a)
	s.flush(self)


## 하늘에서 발밑까지 곧은 길.
func _fall() -> PackedVector2Array:
	var way := PackedVector2Array()
	for q in SEG:
		way.append(Vector2(0, lerpf(10.0, -d.gather_fall, float(q) / (SEG - 1))))
	return way
