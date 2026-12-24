class_name InkSplat
extends Node2D
## 발묵 '먹 튀김' 방울이 떨어진 자리 (패 v4): 속이 찬 보랏빛 먹 얼룩이 툭 퍼졌다 마른다 (메인 12-24: 까만 고리 넷으로 보이던 것).
## 그림만 — 있는 붓 튐 그림에 발묵의 보랏빛을 입힘, 적 아래 층 (SkillArtLayer). 크기 = 맞는 끝.

const TEX := preload("res://assets/vfx/brush_splat.png")
const INK := Color(0.17, 0.07, 0.25)
const VIOLET := Color(0.47, 0.24, 0.66)
const FILL := 0.72   ## 그림에서 속이 찬 얼룩의 몫 (가는 튐은 그 밖으로)
const POP := 0.1
const HOLD := 0.7
const DRY := 0.5

var r := 60.0
var _turn := 0.0
var _t := 0.0


static func spawn(ctx: SkillContext, at: Vector2, p_r: float) -> void:
	if ctx == null or not is_instance_valid(ctx.fx):
		return
	var n := InkSplat.new()
	n.r = p_r
	n._turn = VfxRng.f() * TAU
	ctx.add_to_world(n, at)


func _process(delta: float) -> void:
	_t += delta
	if _t >= POP + HOLD + DRY:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var a := clampf((POP + HOLD + DRY - _t) / DRY, 0.0, 1.0)
	var s := Vector2.ONE * r * 2.0 / FILL * lerpf(0.45, 1.0, sqrt(clampf(_t / POP, 0.0, 1.0)))
	for k in 3:  # 먹 → 보라 (돌려 겹쳐 속을 채운다, 같은 그림 한 묶음)
		draw_set_transform(Vector2.ZERO, _turn + 1.1 * k, Vector2.ONE * (1.0 if k < 2 else 0.86))
		draw_texture_rect(TEX, Rect2(-s * 0.5, s), false, Color(INK if k < 2 else VIOLET, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
