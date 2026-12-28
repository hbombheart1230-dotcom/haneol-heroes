class_name AnswerSide
extends RefCounted
## 필살 답 글(BigBeatCueView, 위 띠)이 위쪽에 선 대장의 몸을 덮지 않게 (12-29): 대장이 그 자리에 있으면 비어 있는 아래 자리에 띄운다.
## 자리는 글이 뜰 때 한 번 정한다 — 떠 있는 글이 대장을 따라 오르내리지 않는다.

const TOP := 0.2  ## 늘 자리 (화면 높이의 몫, 부르는 쪽이 모두 이 값)
const LOW := 0.72  ## 비켜난 자리: 영웅 발 아래 (이만주 '걸려들었다' 글과 같은 높이)
const FEET := 28.0  ## 큰 단추를 켰을 때 글과 겹쳐도 되는 영웅 발밑 (px)
const EDGE := 0.7  ## 그림 칸의 빈 둘레를 뺀 몸 너비 (GuardIcon.half_width의 몫)


## 대장에게 다는 표: [마지막 답 글의 자리, 그 자리를 이어 쓰는 끝 (ms)]. '삼·이·일'처럼 사이가 빈 글도 까닭 없이 위아래로 튀지 않게.
const LAST := &"answer_side_last"
const KEEP := 1.0  ## 글이 걷힌 뒤 자리를 기억하는 초


## 이 글의 자리. y가 위 띠가 아니면 부른 그대로. plate = 글이 차지하는 자리 (첫 줄 밑줄이 0일 때, plate_of), secs = 떠 있는 초.
static func pick(b: Enemy, y: float, plate: Rect2, secs: float) -> float:
	if b == null or not b.is_inside_tree():
		return y
	if not is_equal_approx(y, TOP):
		return minf(y, low_of(b.get_viewport_rect().size, plate)) if GameSettings.skill_button_enabled else y  # 높이를 스스로 정한 글도 큰 단추 위로
	var now := Time.get_ticks_msec()
	var last: Array = b.get_meta(LAST, [TOP, 0])
	var was: float = last[0] if int(last[1]) >= now else TOP
	var hero := MetaRef.valid(b.target) as Player
	var at := choose(body(b), body(hero) if hero else Rect2(), b.get_viewport_rect().size, plate, was)
	b.set_meta(LAST, [at, now + int((secs + KEEP) * 1000.0)])
	return at


## 순수: 있던 자리가 비어 있으면 그대로, 대장 몸이 걸리면 다른 쪽이 비었을 때만 옮긴다. 둘 다 막히면 위 띠.
static func choose(boss: Rect2, hero: Rect2, vp: Vector2, plate: Rect2, was: float) -> float:
	var low := low_of(vp, plate)
	if GameSettings.skill_button_enabled:
		hero = hero.grow_side(SIDE_BOTTOM, -FEET)  # 올라온 글은 영웅 발치에 닿을 만큼 바짝
	for y: float in [low, TOP] if was > TOP + 0.01 else [TOP, low]:
		var r := Rect2(plate.position + Vector2(vp.x * 0.5, vp.y * y), plate.size)
		if not r.intersects(boss) and not r.intersects(hero):
			return y
	return TOP


## 순수: 아래 자리. 큰 기술 단추를 켠 설정이면 글이 단추 위에 오게 올린다 (끄면 LOW 그대로).
static func low_of(vp: Vector2, plate: Rect2) -> float:
	return clampf((BigButtonRoom.floor_y(vp.y) - plate.end.y) / maxf(vp.y, 1.0), 0.3, LOW) if GameSettings.skill_button_enabled else LOW


## 글과 뒤 먹 번짐이 차지하는 자리 (가로 가운데·첫 줄 밑줄이 0). 옅은 둘레는 뺀다. text = 이미 옮긴 글.
static func plate_of(text: String, px: int) -> Rect2:
	return InkPlate.around(0.0, 0.0, px, text.count("\n") + 1, InkPlate.wide_of(text, px)).grow_individual(-px * 0.7, -px * 0.45, -px * 0.7, -px * 0.45)


## 몸 그림이 화면에서 차지하는 자리 (머리 끝 ~ 발).
static func body(n: Node2D) -> Rect2:
	var t := n.get_global_transform_with_canvas()
	var k := t.get_scale().abs().y
	if n is Enemy:
		var e := n as Enemy
		var d := GuardIconData.get_default()
		var half := GuardIcon.half_width(e, d) * EDGE * k
		var top := GuardIcon.head_top(e, d) * EnemyBars.HEAD_K * k
		return Rect2(t.origin.x - half, t.origin.y + top, half * 2.0, -top)
	return Rect2(t.origin + Vector2(-34, -96) * k, Vector2(68, 110) * k)
