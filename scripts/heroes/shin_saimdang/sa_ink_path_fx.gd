class_name SaInkPathFx
extends Node2D
## 발묵 '넓은 먹'(1장부터)의 붓길 (32, 사용자 12-26 "너무 두꺼워지면 멋이 없더라"): 지나간 길에 남는 한 획.
## 획의 몸이 폭을 거의 채우고 (붓털 몇 줄이 겹친 옅은 먹, 가장자리와 끝은 마른 결), 가운데 CORE만 짙다. 장마다 폭이 커지고 끝이 더 갈라진다.
## 완성은 같은 획의 끝이 크게 치켜 올라가며 세 갈래로 갈라진다. 그 자리의 먹 꽃과 마지막 타는 InkBleedSkill.
## 그림은 있는 붓 획 한 장 (SaBrushBatch.LINE), 그리기 한 번, 몸 아래 층. 맞는 자리는 InkBleedSkill의 웅덩이.

const CORE := 0.3           ## 짙은 먹의 폭 (그림의 빈 가장자리를 빼면 25%)
const DRAW := 0.18          ## 붓이 끝까지 가는 초
const FLICK := 0.28         ## 완성: 붓끝이 다 올라가 먹이 번지는 때
const DARK := 0.9
## 붓털 줄: 가운데에서 옆으로 (폭의 몫), 굵기, 시작을 늦춤, 끝이 더 나감, 진하기
const HAIRS := [[-0.36, 0.26, 0.22, -0.3, 0.5], [0.37, 0.24, 0.3, -0.12, 0.46], [-0.2, 0.36, 0.05, 0.12, 0.5],
	[0.2, 0.36, 0.1, 0.28, 0.5], [0.0, 0.42, 0.0, 0.1, 0.4]]
const TAILS: Array[int] = [0, 1, 2, 3]  ## 넓게 1~4장: 끝에서 갈라지는 가는 획
const FAN: Array[float] = [-0.16, 0.14, -0.04]
const OUT: Array[float] = [0.75, 0.62, 0.95]
## 완성의 붓끝: 첫 획이 크게 치켜 올라가고, 그 끝에서 둘이 갈라져 나온다. 앞으로, 위로 (폭의 몫), 굵기, 갈라지는 자리 (첫 획의 몫)
const FORKS: Array[Vector4] = [Vector4(1.4, 1.1, 0.62, 0.0), Vector4(1.62, 0.74, 0.34, 0.5), Vector4(1.08, 1.2, 0.22, 0.58)]
const GONE := 0.16          ## 다음 번짐이 오면 걷히는 초

var way := PackedVector2Array()
var tails: Array[PackedVector2Array] = []
var forks: Array[PackedVector2Array] = []
var wide := 100.0
var life := 3.0
var _t := 0.0
var _off := -1.0
var _low: Node2D


## a → b의 붓길. cards = 넓게 몇 장, whole = 완성 (끝이 치켜 올라간다).
static func start(ctx: SkillContext, a: Vector2, b: Vector2, p_wide: float, cards: int, whole: bool, p_life: float) -> SaInkPathFx:
	if ctx == null or not is_instance_valid(ctx.fx) or cards <= 0 or a.is_equal_approx(b):
		return null
	var n := SaInkPathFx.new()
	ctx.add_to_world(n, a)
	n.wide = p_wide
	n.life = p_life
	n._plan(b - a, cards, whole)
	n._low = Node2D.new()
	n.add_child(n._low)
	SaBrushBatch.under(n._low)
	n._low.draw.connect(n._paint)
	return n


## 획이 치켜 올라가는 쪽: 길의 옆 가운데 화면 위쪽.
static func lift(dir: Vector2) -> Vector2:
	var side := dir.orthogonal()
	return side if side.y < 0.0 or (is_zero_approx(side.y) and side.x > 0.0) else -side


## 완성의 먹이 번지는 자리 (갈라져 올라간 붓끝의 가운데). 맞는 자리와 그림이 같은 셈.
static func flick_at(a: Vector2, b: Vector2, p_wide: float) -> Vector2:
	var dir := (b - a).normalized()
	return b + (dir * 0.6 + lift(dir) * 0.45) * p_wide


func _plan(to: Vector2, cards: int, whole: bool) -> void:
	var dir := to.normalized()
	var bend := 0.05 * (1.0 if VfxRng.f() < 0.5 else -1.0)
	way = SaBrushBatch.arc(-dir * wide * 0.4, to + dir * wide * (0.3 + 0.05 * cards), bend, 16)
	if whole:
		var up := lift(dir)
		for f in FORKS:
			var tip := to + (dir * f.x + up * f.y) * wide
			if forks.is_empty():
				forks.append(SaBrushBatch.curve(PackedVector2Array([to - dir * wide * 0.45, to + (dir * f.x * 0.5 + up * f.y * 0.06) * wide, to + (dir * f.x * 0.86 + up * f.y * 0.4) * wide, tip]), 5))
			else:
				var root := SaBrushBatch.along(forks[0], f.w)
				forks.append(SaBrushBatch.arc(root - dir * wide * 0.12, tip, 0.14 * signf(dir.cross(up)), 10))
		return
	for i in TAILS[mini(cards, TAILS.size()) - 1]:
		var root := to + dir * wide * 0.05
		tails.append(SaBrushBatch.arc(root, root + dir.rotated(FAN[i] + VfxRng.range_f(-0.04, 0.04)) * wide * (OUT[i] + 0.3), 0.1 * signf(FAN[i]), 8))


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
	var side := (way[-1] - way[0]).orthogonal().normalized() * wide
	var fwd := (way[-1] - way[0]).normalized() * wide
	var pale := SaBrushBatch.INK.lerp(SaBrushBatch.VIOLET, 0.55)
	var wet := SaBrushBatch.INK.lerp(SaBrushBatch.VIOLET, 0.18)  # 검은 그림자가 아니라 젖은 남보라 먹
	for h in HAIRS:
		var line := PackedVector2Array()
		for i in way.size():
			var u := float(i) / (way.size() - 1)
			line.append(way[i] + side * h[0] + fwd * lerpf(h[2], h[3], u))
		b.ribbon(line, wide * h[1], Color(pale, h[4] * a), 0.0, go, true, 1.0, 2.4)
	b.ribbon(way, wide * CORE, Color(wet, DARK * a), 0.0, go, true, 1.0, 2.0)
	var late := clampf((_t - DRAW * 0.7) / (FLICK - DRAW * 0.7), 0.0, 1.0)
	for t in tails:
		b.ribbon(t, wide * 0.16, Color(wet, DARK * 0.8 * a), 0.0, late)
	for i in forks.size():
		var grow := sqrt(late) if i == 0 else clampf(late * 2.0 - 1.0, 0.0, 1.0)  # 첫 획이 오른 뒤 갈라진다
		b.ribbon(forks[i], wide * FORKS[i].z, Color(pale, 0.62 * a), 0.0, grow)  # 옅은 붓결 위에 짙은 심
		b.ribbon(forks[i], wide * FORKS[i].z * 0.5, Color(wet, DARK * a), 0.0, grow * 0.94)
	b.flush(_low, SaBrushBatch.LINE)
