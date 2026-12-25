class_name StarDiveFx
extends Node2D
## 유성 몰아치기 '꽂히는 별' (32): 영웅 둘레를 돌던 별이 하나씩 떨어져 나와 가장 센 적에게 휘어 날아가 꽂힌다. 마지막 별이 가장 크다.
## 나는 별은 몸 위 (예고 테 아래), 꽂힌 별은 적의 등 뒤 바닥 층에서 빛난다. 피해는 별마다 그 적에게만 한 번. 그리기 셋 (꼬리, 별, 꽂힌 별).

const SPIN := 5.0  ## 떠나기 전 도는 빠르기 (라디안/초)

var ctx: SkillContext
var art: Texture2D
var foe: Enemy
var damage := 0
var orbit := 120.0
var d: MeteorFormData
var hits := 0
var stuck := 0
var _t := 0.0
var _turn := 0.0
var _aim := Vector2.ZERO  # 꽂힐 자리 (세계)
var _tall := 90.0
var _ground := Node2D.new()


static func spawn(p_ctx: SkillContext, s: MeteorSkill, p_foe: Enemy, p_damage: int) -> StarDiveFx:
	var fx := StarDiveFx.new()
	fx.ctx = p_ctx
	fx.art = s.orbit_art
	fx.foe = p_foe
	fx.damage = p_damage
	fx.orbit = s.orbit_radius
	fx.d = MeteorFormData.get_default()
	fx._turn = VfxRng.f() * TAU
	fx._track()
	fx.z_as_relative = false
	fx.z_index = 5
	p_ctx.add_to_world(fx, p_ctx.player.global_position)
	p_ctx.add_to_world(fx._ground, fx._aim)
	SjBrushMesh.under(fx._ground)
	fx._ground.draw.connect(fx._draw_ground)
	return fx


func leaves(i: int) -> float:
	return d.dive_wait + d.dive_gap * i


func life() -> float:
	return leaves(d.dive_stars - 1) + d.dive_time + d.dive_stay


## 꽂힐 자리: 적의 가슴께. 쓰러졌으면 둘레의 다음 센 적, 없으면 그 자리.
func _track() -> void:
	if not (is_instance_valid(foe) and foe.health.is_alive()):
		var next: Enemy = StrongestFoe.of(ctx.enemies_in_radius(_aim, 260.0)) if is_instance_valid(ctx.player) else null
		if next == null:
			return
		foe = next
	_tall = clampf(-GuardIcon.head_top(foe, GuardIconData.get_default()), 45.0, 170.0)
	_aim = foe.global_position + Vector2(0, -_tall * 0.45)


func _exit_tree() -> void:
	if is_instance_valid(_ground):
		_ground.queue_free()


func _physics_process(delta: float) -> void:
	_t += delta
	if is_instance_valid(ctx.player):
		global_position = ctx.player.global_position
	if stuck < d.dive_stars:
		_track()
	_ground.global_position = _aim
	while stuck < d.dive_stars and _t >= leaves(stuck) + d.dive_time:
		stuck += 1
		if is_instance_valid(ctx.player) and is_instance_valid(foe) and JeongForms.strike(ctx, foe, damage, stuck == d.dive_stars):
			hits += 1
			ctx.shake(d.dive_shake * (1.0 if stuck == d.dive_stars else 0.5))
	queue_redraw()
	_ground.queue_redraw()
	if _t >= life():
		queue_free()


## 별 i가 나이 t에 있는 자리 (노드 기준). 돌다가, 도는 쪽으로 휘어 나가 적에게 꽂힌다.
func spot(i: int, t: float) -> Vector2:
	var go := leaves(i)
	var a := _turn + TAU * i / d.dive_stars + SPIN * minf(t, go)
	var from := Vector2.from_angle(a) * orbit
	if t <= go:
		return from
	var k := pow(clampf((t - go) / d.dive_time, 0.0, 1.0), 1.5)
	var to := _aim - global_position
	var mid := from + Vector2.from_angle(a + PI * 0.5) * (to - from).length() * d.dive_bow
	return from.lerp(mid, k).lerp(mid.lerp(to, k), k)


func _draw() -> void:
	var tails := StarTail.new()
	var fade := clampf(_t / 0.12, 0.0, 1.0)
	for i in range(stuck, d.dive_stars):
		var way := PackedVector2Array()
		for q in 12:
			way.append(spot(i, maxf(_t - q * 0.014, 0.0)))
		tails.add(way, d.dive_tail_px, fade)
	tails.flush(self)
	for i in range(stuck, d.dive_stars):
		StarTail.star(self, art, spot(i, _t), Vector2.ONE * _px(i), Color(1, 1, 1, fade))


func _px(i: int) -> float:
	return lerpf(d.dive_px.x, d.dive_px.y, float(i) / maxi(d.dive_stars - 1, 1))


## 꽂힌 별: 적의 등 뒤에서 꽂힐 때마다 더 크게 빛난다.
func _draw_ground() -> void:
	if stuck == 0:
		return
	var since := _t - leaves(stuck - 1) - d.dive_time
	var size := _tall * d.dive_stick * (0.7 + 0.3 * stuck) * (1.0 + 0.35 * exp(-since * 16.0))
	var k := clampf(since / d.dive_stay, 0.0, 1.0)
	StarTail.star(_ground, art, Vector2.ZERO, Vector2.ONE * size, Color(1, 1, 1, 1.0 - k * k))
