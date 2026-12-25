class_name CanvasBranches
extends Node2D
## 화폭 '더 넓게' (31): 화면 폭 때문에 반경은 282 → 340까지만 커져 장 수가 안 보였다 (메인 12-25). 넓게 한 장마다 화폭 테를 따라 매화 가지가
## 두 갈래씩 더 피어난다. 그림만 (가두는 넓이·피해는 CanvasSkill). 있는 매화 그림 한 장이라 그리기는 한 번, 적 아래 층 (SkillArtLayer).

const TEX := preload("res://assets/vfx/plum.png")
const PER_CARD := 2
const STEP := 0.03     ## 가지 사이 늦춤(초)
const DRAW_ON := 0.16  ## 한 갈래가 피는 초
const DRY := 0.3       ## 마르는 초
const SIZE := 0.4      ## 가지 크기 (화폭 반경의 몫)
const SEAT := 0.84     ## 가지 가운데 자리 (반경의 몫): 가지 끝이 가두는 끝에 닿는다

var r := 300.0
var secs := 0.84
var count := 0
var _t := 0.0


## 넓게를 고른 장 수만큼. 0장이면 아무것도 없다 (기본 모습 그대로).
static func start(ctx: SkillContext, center: Vector2, p_r: float, p_secs: float, cards: int) -> CanvasBranches:
	if ctx == null or not is_instance_valid(ctx.fx) or cards <= 0:
		return null
	var n := CanvasBranches.new()
	n.r = p_r
	n.secs = p_secs
	n.count = cards * PER_CARD
	ctx.add_to_world(n, center)
	return n


func _process(delta: float) -> void:
	_t += delta
	if _t >= secs + DRY:
		queue_free()
	queue_redraw()


## 갈래 i의 (핀 정도, 진하기). 순수 계산.
func bloom(i: int) -> Vector2:
	var k := clampf((_t - STEP * i) / DRAW_ON, 0.0, 1.0)
	return Vector2(1.0 - pow(1.0 - k, 3.0), minf(k * 2.0, 1.0) * clampf((secs + DRY - _t) / DRY, 0.0, 1.0))


func _draw() -> void:
	var s := Vector2.ONE * r * SIZE
	for i in count:
		var b := bloom(i)
		if b.y <= 0.0:
			continue
		var a := -PI * 0.5 + TAU * i / float(count)
		draw_set_transform(Vector2.from_angle(a) * r * SEAT, a + PI, Vector2.ONE * lerpf(0.4, 1.0, b.x))
		draw_texture_rect(TEX, Rect2(-s * 0.5, s), false, Color(1, 1, 1, b.y))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
