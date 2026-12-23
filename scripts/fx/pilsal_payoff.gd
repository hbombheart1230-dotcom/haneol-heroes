class_name PilsalPayoff
extends RefCounted
## 필살 답이 풀리는 순간의 까닭 보이기 (12-22 사용자 "기깍 먹이는거중에 했는지도 모르는게 있어"): 부서진 답 물체에서 대장으로 획이 달려가고
## 대장이 그쪽 반대로 밀려난 뒤에 '기세를 꺾었다'. 난수 없음 (꺾인 줄은 번호로).

const AT := &"pilsal_payoff_at"  # 우두머리 meta: 마지막에 부서진 답 물체 자리
const BENDS := 6


## 대장이 지금 그려지는 층. 영웅 앞에 선 대장은 층이 높아진다 (HeroOcclusion): 같은 층의 나중 자식은 그의 위, 대장이 뒤면(0) 영웅의 아래.
static func layer_of(e: Enemy) -> int:
	if e == null or not is_instance_valid(e):
		return 0
	return e.z_index + (e.sprite.z_index if is_instance_valid(e.sprite) else 0)


static func note(e: Enemy, at: Vector2) -> void:
	e.set_meta(AT, at)


## 답이 다 풀렸다 (BossPilsalAnswer.tick, 기꺾 바로 앞).
static func play(e: Enemy, d: PilsalAnswerData) -> void:
	if d == null or not e.has_meta(AT):
		return
	var at: Vector2 = e.get_meta(AT)
	e.remove_meta(AT)
	if d.payoff_color.a > 0.0:
		crack(at, e.global_position, d.payoff_color)
	if d.payoff_push > 0.0 and not e.has_meta(PilsalSlumpIn.MOVED):  # 영웅 쪽으로 무너져 오는 중이면 반대로 밀지 않는다
		var away := (e.global_position - at).normalized() if e.global_position.distance_to(at) > 1.0 else Vector2.UP
		e._charge_to(e.global_position + away * d.payoff_push, 0.28)
		var fb := Feedback.instance
		if fb:
			fb.kick(away, 14.0)


## 갈라지는 금 한 줄: from → to로 꺾이며 가는 붓 획들.
static func crack(from: Vector2, to: Vector2, color: Color) -> void:
	var side := (to - from).orthogonal().normalized()
	var a := from
	for i in BENDS:
		var u := float(i + 1) / BENDS
		var b := from.lerp(to, u) + side * (0.0 if i == BENDS - 1 else 22.0 * (1.0 if i % 2 == 0 else -1.0))
		Feedback.vfx_stroke(a, b, lerpf(16.0, 30.0, u), 0.5, color)
		a = b
