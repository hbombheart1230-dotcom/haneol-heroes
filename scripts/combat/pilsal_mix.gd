class_name PilsalMix
extends RefCounted
## 섞은 필살 진행 (PilsalMixData): 어느 것을 낼 차례인가 · ㉯(문제 없는 필살)의 몸짓·모이는 물살·뒤따르는 포격·지친 틈.
## ㉯의 피하기·범위·셈은 지금 있는 작은 필살 길 그대로 (BossPilsalAnswer.SMALL → PilsalRange).

const NOW := &"pilsal_mix_plain"  # 지금 필살이 ㉯다
const VIEW := &"pilsal_mix_view"
const SHELLS := &"pilsal_mix_shells"  # [다음 발 때, 남은 발 수]
const PLAINS := &"pilsal_mix_plains"  # 기록: ㉯를 낸 수


static func data_of(e: Enemy) -> PilsalMixData:
	var f := BossFrame.of(e)
	return f.pilsal_mix if f and f.pilsal_mix and f.pilsal_mix.plain else null


static func on(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and e.has_meta(NOW)


## 순수: nth번째 필살 (1부터)이 ㉯인가. 셋째부터는 둘씩 묶어 앞뒤만 무작위.
static func plain_at(nth: int, seed_id: int) -> bool:
	if nth <= 2:
		return nth == 2
	var second := (nth - 3) % 2 == 1
	return (hash([seed_id, (nth - 3) / 2]) % 2 == 1) != second


## 이번에 걸 큰 박자 (BossBigBeat._arm, 셈하기 전). 섞지 않는 대장은 base 그대로.
static func pick(e: Enemy, base: BigBeatData) -> BigBeatData:
	e.remove_meta(NOW)
	var d := data_of(e)
	if d == null or not plain_at(int(e.get_meta(BossBigBeat.COUNT, 0)) + 1, e._seed_id()):
		return base
	e.set_meta(NOW, true)
	return d.plain


## 시작 소리 (BigMoment).
static func arm_sound(e: Enemy) -> StringName:
	return data_of(e).arm_moment if on(e) else &"big_beat"


## ㉯가 걸렸다 (BossPilsalAnswer.start가 작은 필살로 연 뒤): 몸짓과 모이는 물살.
static func begin(e: Enemy, seconds: float) -> void:
	if not on(e):
		return
	var d := data_of(e)
	e.set_meta(PLAINS, int(e.get_meta(PLAINS, 0)) + 1)
	e.remove_meta(SHELLS)
	if d.pose != "":
		BossHeldPose.hold(e, d.pose, 0.0, d.pose_to, d.pose_raise, seconds)
	if d.look:
		var v := PilsalTyphoonView.make(e, d.look)
		if v:
			e.set_meta(VIEW, v)


## 매 틱 (BossFrame.tick).
static func tick(e: Enemy) -> void:
	if not on(e):
		return
	var d := data_of(e)
	var p := MetaRef.valid(e.target) as Player
	if e.health == null or e.health.is_dead() or p == null or p.is_dead():
		_drop_view(e)
		e.remove_meta(SHELLS)
		return
	var v := MetaRef.live(e, VIEW) as PilsalTyphoonView
	if v:
		if PilsalRange.active(e):  # 덮치는 쪽 (살 곳 반대)에서 물살이 줄을 따라 흐른다
			var out: Vector2 = e.get_meta(PilsalRange.DIR)
			var way := out.orthogonal() if out.orthogonal().y > 0.0 else -out.orthogonal()
			var mid := (e.get_meta(PilsalRange.CENTER) as Vector2) - out * 150.0
			v.feed(PilsalHindrance.Phase.GUST if e.has_meta(PilsalRange.LOCKED) else PilsalHindrance.Phase.TELL, way, mid - way * 260.0, mid + way * 60.0)
		elif not BossPilsalAnswer.answering(e) and not e.has_meta(BossPilsalAnswer.MUST_HIT):
			_drop_view(e)
	if not e.has_meta(SHELLS):
		return
	var s: Array = e.get_meta(SHELLS)
	var now := EnemyAttack.now_sec()
	if now < float(s[0]):
		return
	BossMark.drop(e, d.shell, p.global_position, d.shell_tell, shell_damage(e, d, p))
	if int(s[1]) <= 1:
		e.remove_meta(SHELLS)
	else:
		e.set_meta(SHELLS, [now + d.shell_gap, int(s[1]) - 1])


static func shell_damage(e: Enemy, d: PilsalMixData, p: Player) -> int:
	return roundi(p.health.max * d.shell_frac * BossFrame.level_mult(BossFrame.of(e), e.difficulty_mode)) if p.health else 0


## ㉯의 큰 물살이 쳤다 (BossBigBeat, 마지막 타를 처음 본 틱): 물때 포격이 따라온다.
static func on_struck(e: Enemy) -> void:
	if on(e) and data_of(e).shell and data_of(e).shells > 0:
		_drop_view(e)
		e.set_meta(SHELLS, [EnemyAttack.now_sec(), data_of(e).shells])


## 필살이 끝나 비는 초 (BossBigBeat._finish). ㉯는 난이도마다 다르고, 지친 동안 뱃전이 낮아 제대로 맞는다.
static func tired(e: Enemy, seconds: float) -> float:
	if not on(e):
		return seconds
	var secs := BossFarWindData.at(data_of(e).tired_time, e.difficulty_mode)
	var g := FixedGiant.of(e)
	if g:
		g.open(secs)
	return secs


## 시작도 못 하고 접힌 ㉯ (BossBigBeat._abort): 다시 걸리면 또 ㉯가 되게 셈을 되돌린다 (㉮는 BossPilsalAnswer.give_back).
static func give_back(e: Enemy) -> void:
	if on(e):
		_drop_view(e)
		BossHeldPose.drop(e)
		e.set_meta(BossBigBeat.COUNT, maxi(int(e.get_meta(BossBigBeat.COUNT, 0)) - 1, 0))


static func _drop_view(e: Enemy) -> void:
	var v := MetaRef.live(e, VIEW) as PilsalTyphoonView
	e.remove_meta(VIEW)
	if v:
		v.release()


## ㉮를 풀었다/못 풀었다 (BossPilsalAnswer.tick): 기록하고, 풀었으면 길잡이 글을 거둔다.
static func answered(e: Enemy, ok: bool) -> void:
	var key := BossPilsalAnswer.OK if ok else BossPilsalAnswer.FAIL
	e.set_meta(key, int(e.get_meta(key, 0)) + 1)
	var d := BossPilsalAnswer.data_of(e)
	if ok and d:
		HintRule.solve(e, HintRule.answer_id(d))
