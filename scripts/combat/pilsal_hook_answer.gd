class_name PilsalHookAnswer
extends RefCounted
## 필살 답 HOOK (구루시마 '갈고리 걸기', 12-17 메인 고름 (a)): 기 모으는 동안 영웅 곁에 울돌목 소용돌이가 일고,
## hook_at초에 구루시마가 영웅에게 뱃전 갈고리를 던진다. 갈고리 줄(우두머리 → 영웅)이 소용돌이를 지나면 갈고리가 물살에 걸려
## 배가 기운다 → 기세를 꺾었다 + 그로기 (BossPilsalAnswer.tick). 못 걸리면 갈고리는 영웅에게 닿고 (피해 없음) 창이 끝나 마지막 타는 반드시 맞는다.
## 고정 거인이라 우두머리가 물살로 들어오지 않아도 된다 (영웅이 자리를 잡는 답).

const WHIRLS := &"pilsal_hook_whirls"
const HOOK_AT := &"pilsal_hook_at"
const CAUGHT := &"pilsal_hook_caught"


static func is_hook(d: PilsalAnswerData) -> bool:
	return d != null and d.kind == PilsalAnswerData.Kind.HOOK


## 답 창 열림: 소용돌이를 영웅 양옆(우두머리 → 영웅 줄에 가로로 whirl_px)에 세운다.
static func start(e: Enemy, d: PilsalAnswerData) -> void:
	var p := MetaRef.valid(e.target) as Player
	if p == null or e.get_parent() == null:
		return
	var list: Array = []
	for at in spots(e.global_position, p.global_position, d.whirl_px, d.count):
		var w := PilsalWhirl.new()
		w.radius = d.whirl_radius
		w.add_to_group(BossPilsalAnswer.GROUP)
		e.get_parent().add_child(w)
		e.get_parent().move_child(w, 0)  # 바닥 (몸 아래)
		w.global_position = (e.get_parent() as EnemySpawner).bounded(at) if e.get_parent() is EnemySpawner else at
		list.append(w)
	e.set_meta(WHIRLS, list)
	e.set_meta(HOOK_AT, EnemyAttack.now_sec() + d.hook_at)
	e.remove_meta(CAUGHT)


## 순수: 영웅 곁 소용돌이 자리 — 우두머리 → 영웅 줄에 가로로 px (둘이면 양옆, 하나면 한쪽).
static func spots(boss: Vector2, hero: Vector2, px: float, n: int) -> PackedVector2Array:
	var dir := (hero - boss).normalized() if hero.distance_squared_to(boss) > 1.0 else Vector2.DOWN
	var side := dir.orthogonal()
	var out := PackedVector2Array()
	for i in maxi(n, 1):
		out.append(hero + side * px * (1.0 if i % 2 == 0 else -1.0))
	return out


## 순수: 갈고리 줄 a→b가 소용돌이(c, r)를 지나나 — 소용돌이가 영웅보다 r 이상 앞(우두머리 쪽)에 있어야 (곁으로 조금 밀린 것은 아님, 12-17 영상).
static func crosses(a: Vector2, b: Vector2, c: Vector2, r: float) -> bool:
	var len := a.distance_to(b)
	if len < 1.0 or (c - a).dot((b - a) / len) > len - r:
		return false
	return Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) <= r


## 남은 답 수: 걸렸으면 0.
static func left(e: Enemy) -> int:
	return 0 if e.has_meta(CAUGHT) else 1


## 매 틱: 때가 되면 갈고리를 던진다.
static func tick(e: Enemy) -> void:
	if not e.has_meta(HOOK_AT) or EnemyAttack.now_sec() < float(e.get_meta(HOOK_AT)):
		return
	e.remove_meta(HOOK_AT)
	var p := MetaRef.valid(e.target) as Player
	if p == null:
		return
	var from := e.global_position
	var hit: PilsalWhirl = null
	for w: Variant in e.get_meta(WHIRLS, []):
		if is_instance_valid(w) and crosses(from, p.global_position, (w as PilsalWhirl).global_position, (w as PilsalWhirl).radius):
			hit = w
			break
	var to := hit.global_position if hit else p.global_position
	Feedback.vfx_stroke(from, to, 14.0, 0.7, Color(0.1, 0.08, 0.06, 0.95))  # 갈고리 줄 (먹)
	if Feedback.instance:
		Feedback.instance.play(&"tell_pull", 0.0, 0.9)  # 갈고리 던짐
		if hit:
			Feedback.instance.play(&"mat_water", 0.0, 0.8)  # 물살에 걸림
			Feedback.instance.play(&"e_heavy", 0.0, 0.7)
	if hit:  # 줄이 소용돌이에 감김 (Codex 12-17: 걸린 인과가 보이게) — 소용돌이 둘레 짧은 먹 획 셋
		for i in 3:
			var ang := TAU * float(i) / 3.0
			Feedback.vfx_stroke(to + Vector2.from_angle(ang) * hit.radius * 0.6, to + Vector2.from_angle(ang + 1.6) * hit.radius * 0.6, 10.0, 0.6, Color(0.1, 0.08, 0.06, 0.9))
		hit.caught = true
		e.set_meta(CAUGHT, true)
		if Feedback.instance:
			Feedback.instance.add_trauma(Feedback.instance.feel.poise_trauma)


static func clear(e: Enemy) -> void:
	for w: Variant in e.get_meta(WHIRLS, []):
		if is_instance_valid(w):
			(w as Node).queue_free()
	e.remove_meta(WHIRLS)
	e.remove_meta(HOOK_AT)
	e.remove_meta(CAUGHT)
