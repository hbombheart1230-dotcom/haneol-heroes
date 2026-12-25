class_name FoePairLook
extends RefCounted
## 협공 보이기 (FoePairs, 메인 12-24 정함): 외치는 순간 둘이 함께 반응한다 — 몰이는 외치는 몸짓, 위쪽에 짧은 안내 띠 (FoePairNote, 처음 몇 번만),
## 두 적 발밑에 같은 붓 표시 하나를 0.6초만. 늘 떠 있는 줄·표시는 없다 (영웅 몸을 지나가 칼금처럼 보였음).
## 깨지면 같은 띠에 "협공이 깨졌다" (금빛). 고리·빨강 없음. 시뮬에서는 안 그린다.


## 협공 글이 떠 있는 동안 (실제 시각 ms): 타수 글·'경지 오름'이 잠깐 비킨다 (읽힘이 첫째, 메인 12-24).
static var loud_until := 0


static func loud() -> bool:
	return Time.get_ticks_msec() < loud_until


static func _fx() -> FxLayer:
	if GameTime.clock.is_valid():
		return null
	var fb := Feedback.instance
	return fb.fx if fb else null


static func called(p: FoePairs, _hero: Node2D) -> void:
	EnemySprite.show_pose(p.herder, &"shout", p.data.call_time)  # 몸짓은 시뮬에서도 같게 (그림만). 외침 칸이 없는 적(방패 든 이)은 선 채로 — 없는 동작을 불러 오류가 났다 (12-25)
	if _fx() == null:
		return
	var d := p.data
	for e: Enemy in [p.herder, p.waiter]:  # 같은 순간 같은 머리 위 표식: 둘이 한패라는 것 (발밑 표시는 뺌, 사용자 12-24)
		HeadMark.put(e, HeadMark.Kind.PAIR, d.mark_time)
	if FoePairNote.fresh(p.last, d.note_times) and _say(p.call_text(), UiStyle.PAPER, d):
		FoePairNote.count_up(p.last, d.note_times)


static func broke(p: FoePairs, hero: Node2D) -> void:
	if _fx() and hero and is_instance_valid(hero):
		_say(p.data.break_text, UiStyle.GOLD, p.data)


static func _say(text: String, col: Color, d: FoePairData) -> bool:
	if not FoePairNote.show_line(text, col, d):
		return false
	loud_until = Time.get_ticks_msec() + int(d.note_time * 1000.0)
	return true
