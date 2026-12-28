class_name FoePairLook
extends RefCounted
## 협공 보이기 (FoePairs, 메인 12-24 정함): 외치는 순간 둘이 함께 반응한다 — 몰이는 외치는 몸짓 + 머리 위 외침 글, 짝은 제자리에 멈춤,
## 두 적 발밑에 같은 붓 표시 하나를 0.6초만. 늘 떠 있는 줄·표시는 없다 (영웅 몸을 지나가 칼금처럼 보였음).
## 깨지면 "협공이 깨졌다"를 영웅 위쪽 빈 자리에. 붓 그림 (FxLayer.add_brush)과 글자만 — 고리·빨강 테 없음. 시뮬에서는 안 그린다.


## 협공 글이 떠 있는 동안 (실제 시각 ms): 타수 글·'경지 오름'이 잠깐 비킨다 (읽힘이 첫째, 메인 12-24).
static var loud_until := 0


static func loud() -> bool:
	return Time.get_ticks_msec() < loud_until


static func _fx() -> FxLayer:
	if GameTime.clock.is_valid():
		return null
	var fb := Feedback.instance
	return fb.fx if fb else null


## 적 머리 위 글 자리: 머리 위 표식 (HeadMark, 이름표 바로 위)보다 lift만큼 더 위 — 몸 크기가 달라도 표식과 안 겹친다.
static func above(e: Enemy, lift: float) -> Vector2:
	var g := GuardIconData.get_default()
	return e.global_position + GuardIcon.spot(e, g) + Vector2(0, -g.size_px * 0.5 - lift)


static func called(p: FoePairs, _hero: Node2D) -> void:
	var sheet := p.herder.data.sprite_sheet if p.herder.data else null
	if sheet and sheet.has_anim("shout"):
		p.herder.set_meta(&"pose", ["shout", EnemyAttack.now_sec() + p.data.call_time])  # 몸짓은 시뮬에서도 같게 (그림만). 외치는 그림이 없는 중장은 하던 동작 그대로
	var fx := _fx()
	if fx == null:
		return
	var d := p.data
	fx.add_label(above(p.herder, d.text_lift), d.call_text, Ink.SEAL, d.text_px)
	loud_until = Time.get_ticks_msec() + int((d.call_time + d.clear_time) * 1000.0)
	for e: Enemy in [p.herder, p.waiter]:  # 같은 순간 같은 머리 위 표식: 둘이 한패라는 것 (발밑 표시는 뺌, 사용자 12-24)
		HeadMark.put(e, HeadMark.Kind.PAIR, d.mark_time)


static func broke(p: FoePairs, hero: Node2D) -> void:
	var fx := _fx()
	if fx == null or hero == null or not is_instance_valid(hero):
		return
	fx.add_label(hero.global_position + Vector2(0, -p.data.break_up), p.data.break_text, UiStyle.GOLD, p.data.break_px, 1.4)
	loud_until = Time.get_ticks_msec() + int((p.data.clear_time + 0.6) * 1000.0)
