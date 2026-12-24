class_name FinisherBite
extends RefCounted
## 넷째 탭 마무리의 칼 박힘 (BladeBiteData 마무리 칸, 지금은 순신 해룡참): 기술이 처음 닿는 순간 한 번
## 멈춤(finisher_stop·finisher_stop_scale) + 흔들림 + 무거운 소리 + 진동, 풀릴 때 쉭 (release_sfx).
## 휘감기 기술은 적마다 멈추지 않으므로(defer_stop) 예전엔 마무리 멈춤이 끝 0.3배 느려짐뿐이었다
## (폴드 7 0570b0b "4타가 진동이랑 타격감이 없다", 사용자 (가) 1<2<3<4).

static var _last_ms: int = -1000000  # 판 시작에 비움 (Main → reset)


## 이 발동에서 처음 닿았을 때만 (SkillContext._thud_done 앞에서 부른다). 반환: 멈췄으면 true.
static func on_contact(ctx: SkillContext, en: Enemy) -> bool:
	var b := ctx.finisher_bite
	if b == null or ctx.bite_done:
		return false
	ctx.bite_done = true
	var fb := Feedback.instance
	if fb:
		if ctx.skill == null or ctx.skill.shake_once <= 0.0:  # 흔들림 한 번 기술은 땅에 닿을 때 제가 흔든다
			fb.add_trauma(b.finisher_contact_trauma, en.global_position - ctx.player.global_position)
		elif ctx.skill.shake_on_contact:
			ctx.skill.shake_land()
		if b.finisher_contact_sfx != &"":
			fb.play(SoundSlots.skill(b.finisher_contact_sfx), 0.0)
		fb.haptic(b.finisher_haptic_ms, b.finisher_haptic_amp)
	var now := GameTime.now_ms()  # 멈춤 간격은 GameTime 시각 (시뮬레이션 판 시각과 같게)
	if not ctx.hit_stop_enabled or not ctx.player.is_inside_tree() or not gap_ok(now, _last_ms, b.finisher_min_gap):
		return false
	_last_ms = now
	var tree := ctx.player.get_tree()
	GameTime.stop(tree, b.finisher_stop, b.finisher_stop_scale, 0.0, true, 0.0, &"finisher_bite")  # 넷째 탭 마무리
	if b.release_sfx != &"" and fb:
		var kind := b.release_sfx
		var pitch := b.release_pitch
		tree.create_timer(b.finisher_stop, true, false, true).timeout.connect(func() -> void:
			if Feedback.instance:
				Feedback.instance.play(kind, 0.03, pitch))
	return true


## 누르는 순간 (TapChain이 마무리 시전 직전에): 짧은 멈칫 (finisher_cast_stop > 0일 때만).
## stops: 시전자의 멈춤 켬 (SkillCaster.hit_stop_enabled — 시뮬·같이 싸우는 영웅은 끔, 다른 멈춤과 같은 규칙).
static func on_cast(p: Player, b: BladeBiteData, stops: bool = true) -> void:
	if not stops or b == null or b.finisher_cast_stop <= 0.0 or p == null or not p.is_inside_tree():
		return
	GameTime.stop(p.get_tree(), b.finisher_cast_stop, b.finisher_cast_stop_scale, 0.0, true, 0.0, &"finisher_cast")


## 이 영웅의 넷째 탭 마무리 박힘 (없거나 꺼졌거나 마무리 칸을 안 쓰면 null = 예전 기술 멈춤). TapChain이 부른다.
static func for_hero(h: HeroData) -> BladeBiteData:
	var b := h.blade_bite if h else null
	return b if b and b.enabled and b.finisher else null


## 순수: 앞 마무리 멈춤에서 gap초(실제)가 지났는지.
static func gap_ok(now_ms: int, last_ms: int, gap: float) -> bool:
	return now_ms - last_ms >= int(gap * 1000.0)


## 휘감기 끝 느려짐을 뺄지 (칼 박힘 마무리면 닿을 때 멈춤으로 바꿨다).
static func skips_sweep_slow(ctx: SkillContext) -> bool:
	return ctx.finisher_bite != null and ctx.finisher_bite.finisher_skip_sweep_slow


static func reset() -> void:
	_last_ms = -1000000
