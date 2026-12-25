class_name FoePairLook
extends RefCounted
## 협공 보이기 (FoePairs, 메인 12-24 정함): 외치는 순간 둘이 함께 반응한다 — 몰이는 외치는 몸짓, 위쪽에 짧은 안내 띠 (FoePairNote, 처음 몇 번만),
## 두 적 발밑에 같은 붓 표시 하나를 0.6초만. 늘 떠 있는 줄·표시는 없다 (영웅 몸을 지나가 칼금처럼 보였음).
## 깨지면 같은 띠에 "협공이 깨졌다" (금빛). 고리·빨강 없음. 시뮬에서는 안 그린다.


const LANE_WIDE := 200.0  ## 가장 넓은 첫 예고 띠 (px)
const LANE_PAST := 100.0

## 협공 글이 떠 있는 동안 (실제 시각 ms): 타수 글·'경지 오름'이 잠깐 비킨다 (읽힘이 첫째, 메인 12-24).
static var loud_until := 0


static func loud() -> bool:
	return Time.get_ticks_msec() < loud_until


static func _fx() -> FxLayer:
	if GameTime.clock.is_valid():
		return null
	var fb := Feedback.instance
	return fb.fx if fb else null


static func called(p: FoePairs, hero: Node2D) -> void:
	again(p, p.data.call_time)  # 몸짓은 시뮬에서도 같게 (그림만). 외침 칸이 없는 적(방패 든 이)은 선 채로 — 없는 동작을 불러 오류가 났다 (12-25)
	var d := p.data
	if _fx() == null:
		return
	if FoePairNote.fresh(p.last, d.note_times) and _say(p.call_text(), UiStyle.PAPER, p, hero):
		FoePairNote.count_up(p.last, d.note_times)


## 글 없는 외침 신호: 외치는 몸짓과 한패 표식.
static func again(p: FoePairs, secs: float) -> void:
	EnemySprite.show_pose(p.herder, &"shout", secs)  # 몸짓은 시뮬에서도 같게 (그림만). 외침 칸이 없는 적(방패 든 이)은 선 채로 — 없는 동작을 불러 오류가 났다 (12-25)
	if _fx():
		for e: Enemy in [p.herder, p.waiter]:  # 같은 순간 같은 머리 위 표식: 둘이 한패라는 것 (발밑 표시는 뺌, 사용자 12-24)
			HeadMark.put(e, HeadMark.Kind.PAIR, p.data.mark_time)


static func broke(p: FoePairs, hero: Node2D) -> void:
	if _fx() and hero and is_instance_valid(hero):
		_say(p.data.break_text, UiStyle.GOLD, p)


## hero를 주면 (외칠 때) 곧 뜰 첫 붉은 예고의 길도 비킨다: 띠가 떠 있는 동안 (note_time) 먼저 치는 쪽의 예고가 시작된다.
static func _say(text: String, col: Color, p: FoePairs, hero: Node2D = null) -> bool:
	var avoid: Array[Rect2] = []
	for one in [p.herder, p.waiter]:  # 지금 자리와 뛰어갈 자리의 머리·이름표
		if FoePairs._alive(one):
			var e: Enemy = one
			avoid.append(_head(e, e.global_position))
			if e.has_meta(FoePairMoves.GOAL):
				avoid.append(_head(e, (e.get_meta(FoePairMoves.GOAL) as Array)[0]))
	if hero and FoePairs._alive(p.herder):
		var ct := p.herder.get_viewport().get_canvas_transform()
		var from := p.herder.global_position
		if p.move and p.move.kind == FoePairMoveData.Kind.SHIELD and p.waiter.has_meta(FoePairMoves.GOAL):  # 방패와 활의 첫 예고는 물러난 활에서 온다
			from = (p.waiter.get_meta(FoePairMoves.GOAL) as Array)[0]
		avoid.append_array(lane(ct * from, ct * hero.global_position))
	if not FoePairNote.show_line(text, col, p.data, avoid):
		return false
	loud_until = Time.get_ticks_msec() + int(p.data.note_time * 1000.0)
	return true


## 순수: from에서 to를 지나 LANE_PAST까지의 길을 덮는 네모들 (서로 반씩 겹쳐 머리보다 무겁게 센다).
static func lane(from: Vector2, to: Vector2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var dir := (to - from).normalized()
	var far := from.distance_to(to) + LANE_PAST
	var at := 0.0
	while at <= far:
		out.append(Rect2(from + dir * at - Vector2.ONE * LANE_WIDE * 0.5, Vector2.ONE * LANE_WIDE))
		at += LANE_WIDE * 0.5
	return out


## e가 at에 섰을 때 머리와 이름표가 차지하는 화면 자리.
static func _head(e: Enemy, at: Vector2) -> Rect2:
	var ct := e.get_viewport().get_canvas_transform()
	var top := ct * (at + GuardIcon.spot(e, GuardIconData.get_default()))
	return Rect2(top + Vector2(-80, -30), Vector2(160, 130))
