class_name FoePairLook
extends RefCounted
## 협공 보이기 (FoePairs): 짝 사이 먹 획 한 줄 (한지빛 바탕 + 먹 속줄, 협공 중엔 굵게), 외침 글, 기다리는 짝의 가는 조준선,
## 깨졌을 때 "협공이 깨졌다". 붓 획 (FxLayer.add_slash)과 글자 (add_label)만 — 고리·빨강 없음. 시뮬에서는 안 그린다.

const EVERY := 0.3
const NEXT := &"foe_pair_link_next"


static func _fx() -> FxLayer:
	if GameTime.clock.is_valid():
		return null
	var fb := Feedback.instance
	return fb.fx if fb else null


## 적 머리 위 글 자리: 이름표 (몸의 2.4배 위)보다 lift만큼 더 위 (이름과 안 겹치게).
static func above(e: Enemy, lift: float) -> Vector2:
	return e.global_position + Vector2(0, -e.body_radius * EnemySprite.look(e) * 2.4 - lift)


## 프레임마다: 짝 사이 획을 0.3초마다 다시 긋는다 (둘이 움직여도 따라간다).
static func tick(p: FoePairs, hero: Node2D) -> void:
	var fx := _fx()
	if fx == null or not p.paired(p.herder):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < float(p.get_meta(NEXT, 0.0)):
		return
	p.set_meta(NEXT, now + EVERY)
	var d := p.data
	var w := d.link_px_live if p.live() else d.link_px
	fx.add_slash(p.herder.global_position, p.waiter.global_position, w, EVERY * 1.4, d.link_paper)
	fx.add_slash(p.herder.global_position, p.waiter.global_position, w * 0.4, EVERY * 1.4, d.link_ink)
	if p.step == FoePairs.Step.CALL or p.step == FoePairs.Step.HERD:  # 기다리는 쪽이 겨눈다
		fx.add_slash(p.waiter.global_position, hero.global_position, d.aim_px, EVERY * 1.4, d.aim_color)


static func called(p: FoePairs, _hero: Node2D) -> void:
	var fx := _fx()
	if fx == null:
		return
	p.set_meta(NEXT, 0.0)  # 굵은 획을 바로
	fx.add_label(above(p.herder, p.data.text_lift), p.data.call_text, Ink.SEAL, p.data.text_px)
	p.herder.set_meta(&"pose", ["shout", EnemyAttack.now_sec() + p.data.call_time])


static func broke(p: FoePairs, who: Enemy) -> void:
	var fx := _fx()
	if fx == null or who == null or not is_instance_valid(who):
		return
	fx.add_label(above(who, p.data.text_lift * 1.6), p.data.break_text, UiStyle.GOLD, p.data.break_px, 1.4)
