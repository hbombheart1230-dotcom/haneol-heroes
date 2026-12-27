class_name SaCanvasFormFx
extends Node2D
## 화폭 변형 그림 (32). 모두 있는 붓 획 한 장(SaBrushBatch.STROKE: 뾰족한 끝과 말린 꼬리)을 휜 길에 편 것 (그리기 한 번, 조임은 먹 튐까지 두 번), 적 아래 층.
## 풀림(unroll): 안으로 감긴 먹이 반대로 돌며 긴 가닥들로 바깥까지 풀려 나간다.
## 감아 조임(clamp_on): 풀림의 정반대. 같은 획 셋이 바깥에서 가장 센 적의 발밑으로 길게 돌며 빨려 들고, 다 감긴 순간 비틀리며 죄었다가 바깥 꼬리부터 적 쪽으로 마른다. 획의 바깥 꼬리가 몸 밖에 늘 보인다.

const INKS: Array[Color] = [SaBrushBatch.INK, SaBrushBatch.VIOLET, SaBrushBatch.LIGHT]
const ARMS: Array[Vector2] = [Vector2(0.1, 1.0), Vector2(1.45, 0.86), Vector2(2.5, 1.0), Vector2(3.85, 0.9), Vector2(5.05, 0.98)]  ## 자리 각, 닿는 몫 (고르지 않게)
const TURN := 2.2       ## 가닥이 바깥까지 도는 각
const DRY := 0.4
const COILS := 3
const FAR := 187.0      ## 감기 시작할 때 획 바깥 끝이 다 조인 자리보다 나가 있는 px
const EDGE := 122.0     ## 막 조이기 직전의 바깥 끝 (적 몸에서 px)
const PINCH := 34.0     ## 죄는 순간 더 파고드는 px
const INNER := 0.72     ## 안쪽 뾰족한 끝 (적 몸 + 60의 몫)
const FLAT := Vector2(1.0, 0.84)
const FOOT := 0.45      ## 감는 가운데는 발치 쪽 (적 몸 + 60의 몫만큼 아래)

var reach := 0.0
var half := 0.0
var spot: FoeSpot       ## 조이는 자리 (피해와 같은 것)
var _spin := 0.0
var _t := 0.0
var _low: Node2D


static func unroll(ctx: SkillContext, at: Vector2, p_reach: float) -> SaCanvasFormFx:
	var n := _make(ctx, at)
	if n:
		n.reach = p_reach
		n._spin = VfxRng.range_f(0.0, TAU)
	return n


static func clamp_on(ctx: SkillContext, p_spot: FoeSpot) -> SaCanvasFormFx:
	var n := _make(ctx, p_spot.at)
	if n:
		n.spot = p_spot
		n.half = p_spot.half
		n._spin = VfxRng.range_f(0.0, TAU)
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
	if spot and _t <= CanvasForms.BEATS[-1]:
		global_position = spot.at
	if _t >= life():
		queue_free()
		return
	if half > 0.0 and _t >= CanvasForms.BEATS[-1] and _low.material == null:
		_low.material = SaBrushBatch.dry_look()  # 다 조인 뒤에는 옅어지지 않고 붓결을 따라 끊겨 마른다
	_low.queue_redraw()


func life() -> float:
	return (CanvasForms.BEATS[-1] if half > 0.0 else CanvasForms.SPREAD) + DRY + 0.1


func _paint() -> void:
	if half > 0.0:  # 다 조인 순간 발밑에서 먹이 한 번 튄다: 감긴 획 아래로 (획이 덮이지 않게)
		var ink := SaBrushBatch.new()
		ink.splat(Vector2(0.0, half * 0.3), Vector2(2.6, 1.8) * half, _spin, _t - CanvasForms.BEATS[-1], SaInkPathFx.WET)
		ink.flush(_low, SaBrushBatch.SPLAT)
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
				var dir := Vector2.from_angle(_spin + ARMS[i].x - TURN * u)
				way.append(dir * lerpf(reach * 0.12, far, u))
			b.ribbon(way, reach * [0.8, 0.6, 0.2][layer], Color(INKS[layer], (1.0 - dry * dry) * [1.0, 0.9, 0.8][layer]), maxf(out - 0.95, dry * 0.6), out)


## 감기는 획: 반지름이 줄수록 몸을 더 길게 감는다 (먹의 길이는 그대로인 셈). 다 감긴 순간 파고든다.
func _paint_screen(b: SaBrushBatch) -> void:
	var last := CanvasForms.BEATS[-1]
	var dry := clampf((_t - last - 0.12) / DRY, 0.0, 1.0)
	var k := clampf(_t / last, 0.0, 1.0)
	var shut := clampf((_t - last) / 0.1, 0.0, 1.0)
	var squeeze := sqrt(shut)
	var swell := 1.0 + 0.2 * clampf(1.0 - absf(_t - last - 0.03) / 0.09, 0.0, 1.0)
	var grown := CanvasForms.front(_t / 0.22)
	var body := half - CanvasForms.ROOM + 60.0
	var out := body - 60.0 + EDGE + FAR * (1.0 - pow(k, 1.6)) - PINCH * squeeze
	var span := 1.9 + pow(k, 1.6) + 0.5 * shut
	var turn := _spin + 2.2 * pow(k, 1.4) + 0.9 * squeeze
	var wide := (out * 0.5 + 62.0 + 8.0 * shut) * swell
	b.gone = dry  # 바깥 꼬리부터 적 쪽으로 마른다
	for layer in 3:
		for i in COILS:
			var way := PackedVector2Array()
			for j in 21:
				var u := j / 20.0
				way.append(Vector2.from_angle(turn + TAU * i / COILS + span * u) * FLAT * lerpf(out, body * INNER, pow(u, 1.3)) + Vector2(0, body * FOOT + 50.0 * dry))
			var a: float = [1.0, 0.9, 0.8][layer]
			var thick: float = wide * [1.0, 0.75, 0.25][layer]
			b.ribbon(way, thick, Color(INKS[layer], a), 0.0, grown)
