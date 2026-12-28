class_name HeroArtHush
extends RefCounted
## 붙잡힌 동안 영웅의 공격 그림을 옅게 (33, 메인 12-27: "갑자기 끄지 말고 0.1초에 옅게"). 갈다합 손에 매달린 채 나간 제 칼 획이
## 처음 보는 눈에는 "적의 올가미인지 내 칼인지" 모를 푸른 호였다. 그림만 — 공격·피해는 그대로, 적의 효과 층·바닥 맞음·졸병 섬광(몸 위 층)·피해 숫자는 안 건드린다
## (Feedback.decals는 영웅 기술 층이라 옅게: 그 층을 빌려 쓰는 적의 바닥 자국은 같이 옅어진다).
## FxLayer 아래 영웅 기술 그림 노드들의 투명도만 (BigBeatCueView._fx_dim과 같은 길).

const LOW := 0.12
const TIME := 0.1  ## 옅어지는·돌아오는 초

var _k := 1.0


## on = 옅게. 다 돌아왔으면 true (부르는 쪽이 놓아도 된다).
func tick(on: bool, delta: float) -> bool:
	var was := _k
	_k = move_toward(_k, LOW if on else 1.0, (1.0 - LOW) * delta / TIME)
	if was != 1.0 or _k != 1.0:
		_paint(was)
	return _k >= 1.0


## 곧바로 되돌림 (부르는 쪽이 사라질 때).
func clear() -> void:
	var was := _k
	_k = 1.0
	if was != 1.0:
		_paint(was)


## 지난번에 우리가 준 값이거나 손대지 않은(1) 노드만: 스스로 투명도를 움직이는 그림은 그대로 둔다.
func _paint(was: float) -> void:
	var fb := Feedback.instance
	if fb == null or not is_instance_valid(fb.fx):
		return
	var foe := MetaRef.live(fb, EnemyAttackFx.LAYER_META)
	for n in fb.fx.get_children():
		var c := n as CanvasItem
		if c and c != foe and not foes(c) and (is_equal_approx(c.modulate.a, was) or is_equal_approx(c.modulate.a, 1.0)):
			c.modulate.a = _k


## 순수: 적·전장의 그림 층인가 (졸병이 치는 섬광·땅에 맞은 자국·띠 조각·손질한 대장 기술).
static func foes(c: CanvasItem) -> bool:
	return c is PaintFlashLayer or c is GroundHitFx or c is BandScatterFx or String(c.name).begins_with("ArtTrim")
