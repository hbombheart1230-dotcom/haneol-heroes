class_name StarGatherFx
extends Node2D
## 성좌진 몰아치기 '모이는 별빛' (32, 메인 12-26 다시): 별자리가 한 점으로 접힌다. 빛점 일곱이 센 적의 머리 위로 모이며 사이의 먹 선이 팽팽해지고,
## 닿기 gather_lock초 전에 자리를 못박은 뒤, 하얀 붓 한 획이 위에서 내리꽂힌다: 가닥이 갈라진 마른 붓결, 속은 흰빛 가는 옅은 금빛. 아래에 먹 튐 한 번.
## 못박은 뒤에 뛰어 피하면 빗나간다. 고른 자리에서 PICK 안에서만 따라간다. 그 적만 한 번. 그리기 둘 (먹, 빛).

## 내리꽂는 획의 가닥마다 (옆 자리 -0.5~0.5, 굵기 몫, 위 끝이 모자란 몫, 아래 끝이 모자란 몫): 길이와 틈이 달라 가장자리가 갈라진다 (비백).
const HAIRS: Array[Vector4] = [Vector4(-0.47, 0.08, 0.3, 0.42), Vector4(-0.3, 0.24, 0.1, 0.24), Vector4(-0.1, 0.42, 0.03, 0.08),
	Vector4(0.08, 0.46, 0.0, 0.0), Vector4(0.29, 0.26, 0.16, 0.15), Vector4(0.45, 0.1, 0.05, 0.5)]
const PALE := Color(1.0, 0.8, 0.4)
const DOTS := 7
const SEG := 9

var ctx: SkillContext
var pts := PackedVector2Array()  # 빛점이 떠나는 별 (세계)
var foe: Enemy
var damage := 0
var d: StarFormData
var hits := 0
var struck := false
var _from := Vector2.ZERO  ## 고른 때의 자리 (여기서 PICK 안에서만)
var _t := 0.0
var _tall := 90.0
var _locked := false
var _turn := 0.0
var _dots: Node2D


static func spawn(p_ctx: SkillContext, p_pts: PackedVector2Array, p_foe: Enemy, p_damage: int) -> StarGatherFx:
	var fx := StarGatherFx.new()
	fx.ctx = p_ctx
	fx._from = p_pts[-1]
	fx.pts = p_pts.slice(maxi(p_pts.size() - DOTS, 0))
	fx.foe = p_foe
	fx.damage = p_damage
	fx.d = StarFormData.get_default()
	fx._turn = VfxRng.f() * TAU
	fx.z_as_relative = false
	fx.z_index = 5
	p_ctx.add_to_world(fx, p_foe.global_position)
	fx._dots = StarThread.light(fx, fx._draw_dots)
	fx._dots.z_as_relative = false
	fx._dots.z_index = 5  # 꽂히는 빛은 몸 위에서 보인다 (먹 튐은 바닥)
	return fx


func strike_at() -> float:
	return d.wait + d.gather_late + d.gather_flow


func _physics_process(delta: float) -> void:
	_t += delta
	if ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
		queue_free()
		return
	if not _locked:
		_track()
		if _t >= strike_at() - d.gather_lock:
			_locked = true  # 자리를 못박고 획이 내려오기 시작한다
	if not struck and _t >= strike_at():
		struck = true
		SjBrushMesh.under(self)
		_strike()
	queue_redraw()
	_dots.queue_redraw()
	if _t >= strike_at() + d.gather_glow:
		queue_free()


## 고른 적을 따라간다. 쓰러졌으면 둘레의 다음 센 적, 없으면 그 자리.
func _track() -> void:
	if not (is_instance_valid(foe) and foe.health.is_alive()):
		var next := StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(global_position, d.gather_reach), _from))
		if next == null:
			return
		foe = next
	_tall = clampf(-GuardIcon.head_top(foe, GuardIconData.get_default()), 45.0, 170.0)
	global_position = _from + (foe.global_position - _from).limit_length(StrongestFoe.PICK)


## 내리꽂힌 빛 안에 그 적이 있나 (몸 반지름까지).
func lands() -> bool:
	return is_instance_valid(foe) and foe.health.is_alive() and foe.global_position.distance_to(global_position) <= d.gather_hit + foe.body_radius * foe.size_mult


func _strike() -> void:
	if lands() and JeongForms.strike(ctx, foe, damage, true):
		hits += 1
	ctx.shake(d.gather_shake)
	if Feedback.instance:
		Feedback.instance.play(&"gugak_big", 0.0)


## 빛점 i가 모인 정도: 차례로 떠나 못박기 직전에 모두 닿는다.
func came(i: int) -> float:
	var late := d.gather_late * i / maxf(pts.size() - 1, 1)
	var k := clampf((_t - d.wait - late) / (d.gather_flow - d.gather_lock), 0.0, 1.0)
	return k * k  # 갈수록 빨라진다: 다 모인 빛이 오래 떠 있지 않게 (메인 12-26)


func heart() -> Vector2:
	return Vector2(0, -_tall - d.gather_over)


func spot(i: int) -> Vector2:
	var k := came(i)
	var from := pts[i] - global_position
	return from.lerp(heart(), k) + (heart() - from).orthogonal() * d.gather_bow * sin(PI * k) * (1.0 if i % 2 == 0 else -1.0)


func _draw() -> void:
	if struck:
		var k := clampf((_t - strike_at()) / d.gather_glow, 0.0, 1.0)
		var px := d.gather_splat * (0.75 + 0.25 * (1.0 - pow(1.0 - k, 5.0)))
		InkPaint.stamp(self, InkPaint.SPLAT, Vector2.ZERO, _turn, Vector2(px, px), Color(StarThread.INK, StarThread.INK.a * (1.0 - k * k)))
		return
	if _t < d.wait:
		return
	var out := StarThread.new()
	var ways: Array[PackedVector2Array] = []
	for i in pts.size() - 1:
		var a := spot(i)
		var b := spot(i + 1)
		var slack := (b - a).orthogonal() * 0.22 * (1.0 - came(i)) * (1.0 if i % 2 == 0 else -1.0)  # 모일수록 팽팽하게
		var way := PackedVector2Array()
		for q in SEG:
			var f := float(q) / (SEG - 1)
			way.append(a.lerp(b, f) + slack * sin(PI * f))
		ways.append(way)
		out.line(way, d.gather_ink_px * StarThread.VEIL_K, StarThread.VEIL)
	for way in ways:
		out.line(way, d.gather_ink_px, StarThread.INK)
	out.flush(self, StarThread.LINE)


func _draw_dots(c: Node2D) -> void:
	if _t < d.wait:
		return
	if _locked:  # 모인 빛이 머리 위에서 발밑까지 한 획으로 내리꽂힌다
		var fall := clampf((_t - strike_at() + d.gather_lock) / d.gather_lock, 0.0, 1.0)
		var gone := clampf((_t - strike_at()) / d.gather_flash, 0.0, 1.0)
		if gone >= 1.0:
			return
		var light := StarThread.new()
		var top := heart() + Vector2(0, -d.gather_fall)
		var tip := top.lerp(Vector2.ZERO, fall * fall)
		for h in HAIRS:  # 다 꽂힌 뒤에는 가닥이 가늘어지며 위아래가 함께 걷힌다
			var way := PackedVector2Array()
			for q in SEG:
				var f := lerpf(h.z + 0.25 * gone, 1.0 - h.w - 0.1 * gone, float(q) / (SEG - 1))
				# 끝으로 모이며 저마다 조금씩 휜다 (자로 그은 줄이 되지 않게)
				way.append(top.lerp(tip, f) + Vector2(h.x * d.gather_flash_px * lerpf(1.0, 0.5, f * f) * (1.0 - 0.35 * gone) + 5.0 * sin(f * 5.0 + h.x * 9.0), 0))
			light.line(way, d.gather_flash_px * h.y * (1.0 - 0.7 * gone), Color(StarThread.WHITE.lerp(PALE, absf(h.x) * 2.0), (1.0 - 0.5 * absf(h.x)) * (1.0 - gone * gone)))
		light.flush(c, StarThread.LINE)
		if fall < 1.0:  # 획이 지나갈 때까지 모인 빛은 그 자리에
			var orb := StarThread.new()
			orb.dot(heart(), d.gather_dot * 2.4, 1.0 - fall * fall)
			orb.flush(c, StarThread.glow())
		return
	var out := StarThread.new()
	var all := 0.0
	for i in pts.size():
		all += came(i) / pts.size()
		out.dot(spot(i), d.gather_dot, 1.0 if came(i) < 1.0 else 0.4)
	out.dot(heart(), d.gather_dot * 2.4, all * all * all)  # 한 점으로
	out.flush(c, StarThread.glow())
