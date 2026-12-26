class_name SaInkPathFx
extends Node2D
## 발묵 '넓은 먹'(1장부터)의 붓길 (32, 사용자 12-26 "너무 두꺼워지면 멋이 없더라"): 진한 먹은 폭의 25%만, 양옆은 붓 자국이 갈라진 옅은 먹. 장마다 길이가 더 빠지고 끝이 갈라진다.
## 그림은 있는 붓 획 한 장 (SaBrushBatch.LINE: 뾰족한 끝에서 들어가 갈라진 끝으로 빠진다), 그리기 한 번, 몸 아래 층. 맞는 자리는 InkBleedSkill의 웅덩이.

const CORE := 0.25          ## 진한 먹의 몫 (폭에 견줌, 아스트라 검토 12-26)
const DRAW := 0.18          ## 붓이 끝까지 가는 초
const SIDE := 0.34          ## 옅은 먹의 진하기
const DARK := 0.86
const TAILS: Array[int] = [0, 2, 3, 4]  ## 넓게 1~4장: 끝에서 갈라지는 가는 획
const FAN: Array[float] = [-0.15, 0.13, -0.05, 0.24, -0.27, 0.05]  ## 갈라지는 각
const OUT: Array[float] = [0.85, 0.95, 1.1, 0.75, 0.7, 1.2]       ## 갈라진 획의 길이 (폭에 견줌)
const GONE := 0.16          ## 다음 번짐이 오면 걷히는 초

var way := PackedVector2Array()
var tails: Array[PackedVector2Array] = []
var wide := 100.0
var tint := Color.WHITE
var life := 3.0
var _t := 0.0
var _off := -1.0
var _low: Node2D


## a → b의 붓길. cards = 넓게 몇 장, bloom = 완성 (끝이 더 갈라진다).
static func start(ctx: SkillContext, a: Vector2, b: Vector2, p_wide: float, cards: int, bloom: bool, p_life: float) -> SaInkPathFx:
	if ctx == null or not is_instance_valid(ctx.fx) or cards <= 0 or a.is_equal_approx(b):
		return null
	var n := SaInkPathFx.new()
	ctx.add_to_world(n, a)
	n.wide = p_wide
	n.life = p_life
	n.tint = ctx.skill.fx_color if ctx.skill else SaBrushBatch.INK
	n._plan(b - a, cards, bloom)
	n._low = Node2D.new()
	n.add_child(n._low)
	SaBrushBatch.under(n._low)
	n._low.draw.connect(n._paint)
	return n


## 길을 정한다: 폭의 반쯤 앞뒤로 더 빠지고 (장마다 조금 더), 살짝 휜다.
func _plan(to: Vector2, cards: int, bloom: bool) -> void:
	var dir := to.normalized()
	var tip := to + dir * wide * (0.6 + 0.08 * cards)
	way = SaBrushBatch.arc(-dir * wide * 0.55, tip, VfxRng.range_f(0.03, 0.06) * (1.0 if VfxRng.f() < 0.5 else -1.0), 16)
	var root := SaBrushBatch.along(way, 0.86)
	for i in TAILS[mini(cards, TAILS.size()) - 1] + (2 if bloom else 0):
		var out := dir.rotated(FAN[i] + VfxRng.range_f(-0.05, 0.05)) * wide * OUT[i]
		tails.append(SaBrushBatch.arc(root - dir * wide * 0.25, root + out, 0.12 * signf(FAN[i]), 8))


## 다음 번짐이 같은 길을 새로 긋는다: 이 붓길은 걷힌다.
func leave() -> void:
	if _off < 0.0:
		_off = _t


func _process(delta: float) -> void:
	_t += delta
	if _t >= life or (_off >= 0.0 and _t >= _off + GONE):
		queue_free()
		return
	_low.queue_redraw()


## 지금 진하기: 짙게 그어 반쯤까지 버티고 마른다.
func shade() -> float:
	var k := 1.0 - clampf((_t / life - 0.35) / 0.65, 0.0, 1.0)
	return k * (1.0 - clampf((_t - _off) / GONE, 0.0, 1.0) if _off >= 0.0 else 1.0)


func _paint() -> void:
	var b := SaBrushBatch.new()
	var go := sqrt(clampf(_t / DRAW, 0.0, 1.0))
	var a := shade()
	var wet := SaBrushBatch.INK.lerp(SaBrushBatch.VIOLET, 0.3)  # 검은 그림자가 아니라 젖은 보라 먹으로
	b.ribbon(way, wide, Color(tint, SIDE * a), 0.0, go, true)
	var late := clampf((_t - DRAW * 0.7) / 0.14, 0.0, 1.0)
	for t in tails:
		b.ribbon(t, wide * CORE * 0.45, Color(wet, DARK * 0.85 * a), 0.0, late)
	b.ribbon(way, wide * CORE, Color(wet, DARK * a), 0.0, go, true)
	b.flush(_low, SaBrushBatch.LINE)
