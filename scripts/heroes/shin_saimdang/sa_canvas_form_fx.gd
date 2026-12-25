class_name SaCanvasFormFx
extends Node2D
## 화폭 변형 그림 (32). 모두 있는 붓 획 한 장(SaBrushBatch.STROKE: 뾰족한 끝과 말린 꼬리)을 휜 길에 편 것, 그리기 한 번, 적 아래 층.
## 풀림(unroll): 안으로 감긴 먹이 반대로 돌며 긴 가닥들로 바깥까지 풀려 나간다.
## 병풍(clamp_on): 화폭의 먹이 가장 센 적에게 흘러들어 양옆에 획이 서고, 세 번 좁혀 들다 맞부딪쳐 엇갈린다.

const INKS: Array[Color] = [SaBrushBatch.INK, SaBrushBatch.VIOLET, SaBrushBatch.LIGHT]
const ARMS: Array[Vector2] = [Vector2(0.1, 1.0), Vector2(1.45, 0.86), Vector2(2.5, 1.0), Vector2(3.85, 0.9), Vector2(5.05, 0.98)]  ## 자리 각, 닿는 몫 (고르지 않게)
const TURN := 2.2       ## 가닥이 바깥까지 도는 각
const DRY := 0.4
const TALL := 300.0     ## 병풍 획의 키
const GAPS: Array[float] = [150.0, 96.0, 48.0, -26.0]  ## 몸 옆에서 떨어진 틈: 선 때, 한 번, 두 번, 세 번 조인 뒤 (음수 = 엇갈림)
const SNAP := 0.06
const PANELS := 3

var reach := 0.0
var half := 0.0
var home := Vector2.ZERO
var foe: Node2D
var spot: Array = []    ## CanvasForms가 못박는 자리 (조임과 같은 것)
var _from := PackedVector2Array()
var _spin := 0.0
var _t := 0.0
var _low: Node2D


static func unroll(ctx: SkillContext, at: Vector2, p_reach: float) -> SaCanvasFormFx:
	var n := _make(ctx, at)
	if n:
		n.reach = p_reach
		n._spin = VfxRng.range_f(0.0, TAU)
	return n


static func clamp_on(ctx: SkillContext, p_foe: Node2D, p_half: float, p_home: Vector2, center: Vector2, r: float) -> SaCanvasFormFx:
	var n := _make(ctx, p_foe.global_position)
	if n:
		n.foe = p_foe
		n.half = p_half
		n.home = p_home
		for i in PANELS * 2:  # 화폭 가장자리에서 흘러드는 먹의 처음 자리
			n._from.append(center + Vector2.from_angle(TAU * (i + 0.5) / (PANELS * 2.0)) * r * 0.8 - n.global_position)
	return n


static func _make(ctx: SkillContext, at: Vector2) -> SaCanvasFormFx:
	if ctx == null or not is_instance_valid(ctx.fx):
		return null
	var n := SaCanvasFormFx.new()
	ctx.add_to_world(n, at)
	n._low = Node2D.new()
	n.add_child(n._low)
	SaBrushBatch.under(n._low)
	n._low.draw.connect(n._paint)
	return n


func _process(delta: float) -> void:
	_t += delta
	if foe != null and is_instance_valid(foe):
		_follow()
	if _t >= life():
		queue_free()
		return
	_low.queue_redraw()


## 적을 따라가되 조이기 직전에는 못박은 자리에 선다 (CanvasForms.LOCK과 같은 때).
func _follow() -> void:
	for b in CanvasForms.BEATS:
		if _t >= b - CanvasForms.LOCK and _t <= b + SNAP and not spot.is_empty():
			global_position = spot[0]
			return
	if _t < CanvasForms.BEATS[-1]:
		global_position = InkForms.leash(home, foe.global_position)


func life() -> float:
	return (CanvasForms.BEATS[-1] if half > 0.0 else CanvasForms.SPREAD) + DRY + 0.1


func _paint() -> void:
	var b := SaBrushBatch.new()
	if half > 0.0:
		_paint_screen(b)
	else:
		_paint_arms(b)
	b.flush(_low, SaBrushBatch.STROKE)


## 풀리는 가닥: 뾰족한 끝이 앞장서 바깥으로 돌아 나가고, 다 나가면 꼬리부터 마른다.
func _paint_arms(b: SaBrushBatch) -> void:
	var dry := clampf((_t - CanvasForms.SPREAD) / DRY, 0.0, 1.0)
	var out := CanvasForms.front(_t / CanvasForms.SPREAD)
	for layer in 3:
		for i in ARMS.size():
			var far := reach * ARMS[i].y
			var way := PackedVector2Array()
			for j in 19:
				var u := j / 18.0
				way.append(Vector2.from_angle(_spin + ARMS[i].x - TURN * u) * lerpf(reach * 0.16, far, pow(u, 0.8)))
			b.ribbon(way, reach * [0.52, 0.34, 0.11][layer], Color(INKS[layer], (1.0 - dry) * [1.0, 0.85, 0.7][layer]), maxf(out - 0.7, dry * 0.75), out)


## 병풍의 지금 틈 (몸 옆 px).
func gap(t: float) -> float:
	var g := GAPS[0]
	for i in CanvasForms.BEATS.size():
		var k := clampf((t - CanvasForms.BEATS[i] + SNAP) / SNAP, 0.0, 1.0)  # 닿는 순간에 다 좁혀져 있다
		g = lerpf(g, GAPS[i + 1], k * k)
	return g


func _paint_screen(b: SaBrushBatch) -> void:
	var up := clampf(_t / CanvasForms.STAND, 0.0, 1.0)
	var last := CanvasForms.BEATS[-1]
	var dry := clampf((_t - last - 0.08) / DRY, 0.0, 1.0)
	var g := gap(_t)
	for layer in 3:
		for i in PANELS * 2:
			var side := -1.0 if i % 2 == 0 else 1.0
			var row := i / 2
			var root := Vector2(side * (half * 0.55 + maxf(g, 0.0) * (1.0 + 0.32 * row) + 26.0 * row) + side * minf(g, 0.0), 34.0 - 30.0 * row)
			var tip := root + Vector2(-side * (30.0 + 40.0 * (1.0 - clampf(g / GAPS[0], 0.0, 1.0)) + (-g * 3.0 if g < 0.0 else 0.0)), -TALL * (1.0 - 0.1 * row))
			if _t < CanvasForms.STAND + 0.1 and layer < 2:  # 흘러드는 먹 줄기
				b.ribbon(SaBrushBatch.arc(_from[i], root, 0.2 * side), 80.0 if layer == 0 else 44.0, Color(INKS[layer], 1.0), clampf((_t - 0.1) / CanvasForms.STAND, 0.0, 1.0), up)
			b.ribbon(SaBrushBatch.arc(root, tip, -0.26 * side), [118.0, 78.0, 26.0][layer], Color(INKS[layer], (1.0 - dry) * [1.0, 0.9, 0.75][layer]), dry * 0.7, sqrt(clampf((_t - 0.06) / CanvasForms.STAND, 0.0, 1.0)))
