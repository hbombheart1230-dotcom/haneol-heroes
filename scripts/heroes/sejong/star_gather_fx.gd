class_name StarGatherFx
extends Node2D
## 성좌진 몰아치기 '모이는 별빛' (32, 메인 12-26 세 번째): 완성의 별 띠가 그대로 한 번 더 그어지고 (그림만), 그 위에서 별자리의 가는 금빛 줄과 별이 그대로 센 적에게 모여들어 팽팽해지고,
## 그 몸에서 큰 별 하나로 터진다 (완성의 큰 별과 같은 붓 빛살 StarRayFx). 먹 털획도, 내리꽂는 흰 줄도 없다: 완성의 줄이 움직일 뿐.
## 닿기 gather_lock초 전에 자리를 못박는다: 그 뒤에 뛰어 피하면 빗나간다. 고른 자리에서 PICK 안에서만 따라간다. 그 적만 한 번. 그리기 셋까지 (먹 테, 금빛 줄, 별빛).

const DOTS := 7
const SEG := 9
const LINE_K := 0.3  ## 완성의 줄 굵기의 몫: 모일수록 줄이 겹쳐, 굵으면 흰 막대로 뭉친다
const STAR := preload("res://assets/vfx/star_burst.png")  ## 세종이 도는 별로 쓰는 그 별

var ctx: SkillContext
var pts := PackedVector2Array()  # 빛점이 떠나는 별 (세계)
var foe: Enemy
var damage := 0
var gold := Color(1.0, 0.82, 0.35)  ## 완성의 줄 색·굵기 (ConstellationSkill.fx_color · line_core: 넓게를 따라 굵어진다)
var line_px := 14.0
var d: StarFormData
var hits := 0
var struck := false
var _from := Vector2.ZERO  ## 고른 때의 자리 (여기서 PICK 안에서만)
var _t := 0.0
var _tall := 90.0
var _locked := false
var _dots: Node2D
var _skill: ConstellationSkill
var _band := PackedVector2Array()  ## 완성의 별 띠를 다시 긋는 길 (떠난 자리 → 별들), 그은 마디 수
var _linked := 0


static func spawn(p_ctx: SkillContext, s: ConstellationSkill, p_pts: PackedVector2Array, p_foe: Enemy, p_damage: int, origin := Vector2.INF) -> StarGatherFx:
	var fx := StarGatherFx.new()
	fx.ctx = p_ctx
	fx._from = p_pts[-1]
	fx.pts = p_pts.slice(maxi(p_pts.size() - DOTS, 0))
	fx.foe = p_foe
	fx.damage = p_damage
	fx._skill = s
	if origin.is_finite():
		fx._band = PackedVector2Array([origin]) + p_pts
	fx.gold = s.fx_color
	fx.line_px = LINE_K * s.line_core * s.thick()
	fx.d = StarFormData.get_default()
	fx.z_as_relative = false
	fx.z_index = 5
	p_ctx.add_to_world(fx, p_foe.global_position)
	fx._dots = StarThread.light(fx, fx._draw_dots)
	fx._dots.z_as_relative = false
	fx._dots.z_index = 5
	return fx


func strike_at() -> float:
	return d.wait + d.gather_late + d.gather_flow


func _physics_process(delta: float) -> void:
	_t += delta
	if ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
		queue_free()
		return
	while _linked + 1 < _band.size() and _t >= _skill.star_step * (1.0 + _linked * _skill.redraw_k):  # 완성이 거듭 긋는 그 박자
		StarForms.band(_skill, ctx, _band[_linked], _band[_linked + 1], ctx.player.global_position)
		_linked += 1
	if not _locked:
		_track()
		if _t >= strike_at() - d.gather_lock:
			_locked = true
	if not struck and _t >= strike_at():
		struck = true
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


## 터지는 별 안에 그 적이 있나 (몸 반지름까지).
func lands() -> bool:
	return is_instance_valid(foe) and foe.health.is_alive() and foe.global_position.distance_to(global_position) <= d.gather_hit + foe.body_radius * foe.size_mult


func _strike() -> void:
	if lands() and JeongForms.strike(ctx, foe, damage, true):
		hits += 1
	StarRayFx.burst(global_position + heart(), d.gather_star)
	ctx.shake(d.gather_shake)
	if Feedback.instance:
		Feedback.instance.play(&"gugak_big", 0.0)


## 별 i가 모인 정도: 차례로 떠나 닿는 순간 모두 모인다.
func came(i: int) -> float:
	var late := d.gather_late * i / maxf(pts.size() - 1, 1)
	var k := clampf((_t - d.wait - late) / (d.gather_flow + d.gather_late - late), 0.0, 1.0)
	return k * k  # 갈수록 빨라진다


## 모이는 자리: 그 적의 몸 가운데.
func heart() -> Vector2:
	return Vector2(0, -_tall * 0.5)


func spot(i: int) -> Vector2:
	var k := came(i)
	var from := pts[i] - global_position
	return from.lerp(heart(), k) + (heart() - from).orthogonal() * d.gather_bow * sin(PI * k) * (1.0 if i % 2 == 0 else -1.0)


## 별 사이의 줄: 모일수록 짧고 팽팽해진다. px 굵기, 모인 만큼 밝다.
func _strings(px: float, c: Color) -> StarThread:
	var out := StarThread.new()
	for i in pts.size() - 1:
		var a := spot(i)
		var b := spot(i + 1)
		var way := PackedVector2Array()
		for q in SEG:
			way.append(a.lerp(b, float(q) / (SEG - 1)))
		out.line(way, px, c)
	return out


func _draw() -> void:
	if _t < d.wait:
		return
	if not struck:
		_strings(line_px * 1.7, Color(StarThread.INK, 0.5)).flush(self, StarThread.LINE)  # 먹 테: 밝은 바닥에서도 금빛 줄이 읽힌다
		_strings(line_px, gold).flush(self, StarThread.LINE)
		return
	var k := (_t - strike_at()) / d.gather_glow  # 큰 별 하나: 단숨에 벌어졌다 야위며 꺼진다
	var px := d.gather_star * 2.0 * (1.0 - pow(1.0 - minf(k / 0.2, 1.0), 3.0)) * (1.0 - 0.35 * k)
	draw_texture_rect(STAR, Rect2(heart() - Vector2(px, px) * 0.5, Vector2(px, px)), false, Color(gold.lightened(0.35), 1.0 - k * k))


func _draw_dots(c: Node2D) -> void:
	if _t < d.wait:
		return
	var out := StarThread.new()
	if struck:  # 큰 별 하나로 터지는 순간의 빛: 곧 꺼진다 (빛살은 StarRayFx)
		var gone := clampf((_t - strike_at()) / d.gather_flash, 0.0, 1.0)
		out.dot(heart(), d.gather_dot * lerpf(4.0, 2.0, gone), (1.0 - gone) * (1.0 - gone))
	else:
		var all := 0.0
		for i in pts.size():
			all += came(i) / pts.size()
			out.dot(spot(i), d.gather_dot, 1.0 - 0.6 * came(i))
		out.dot(heart(), d.gather_dot * 3.0, pow(all, 6.0))  # 한 점으로
	out.flush(c, StarThread.glow())
