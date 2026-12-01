class_name ParryFx
extends RefCounted
## 회피 성공(튕김)·반격(한칼) 연출 (ParryFeelData): 흰 불꽃, 튕김 소리, 멈춤, 자세 무너짐, 칼자국.
## 피해·체력은 건드리지 않는다 (자세 무너짐 = 기존 Enemy.stun만).


static func on_evade(fb: Feedback, d: ParryFeelData) -> void:
	if fb == null or d == null or fb.player == null:
		return
	var pos := fb.player.global_position
	for i in d.spark_count:
		var ang := TAU * (float(i) + VfxRng.f() * 0.5) / float(maxi(d.spark_count, 1))
		var dir := Vector2.from_angle(ang)
		var len := d.spark_len * VfxRng.range_f(0.6, 1.0)
		Feedback.vfx_stroke(pos + dir * 26.0, pos + dir * len, d.spark_width, d.spark_time, d.spark_color)
	if d.clang_sfx != &"":
		fb.play(d.clang_sfx, 0.0, d.clang_pitch)
	if d.evade_stop_time > 0.0 and stop_allowed(fb):
		GameTime.stop(fb.get_tree(), d.evade_stop_time, d.evade_stop_scale)
	if d.stagger_radius > 0.0 and d.stagger_time > 0.0:
		stagger_near(fb.get_tree(), pos, d.stagger_radius, d.stagger_time)
	if d.screen_flash_alpha > 0.0:
		flash(fb, d)


## 화면 번쩍: 바로 밝아져 머문 뒤 걷힌다 (보스 마무리와 같은 한지색 판). 시험이 밀어 볼 수 있게 트윈을 돌려준다.
static func flash(fb: Feedback, d: ParryFeelData) -> Tween:
	var rect := ImpactFx.flash_rect(fb)
	rect.color = fb.feel.impact_data().finisher_flash_color
	rect.modulate.a = d.screen_flash_alpha
	var tw := rect.create_tween().set_ignore_time_scale(true)
	tw.tween_interval(d.screen_flash_hold)
	tw.tween_property(rect, "modulate:a", 0.0, d.screen_flash_fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return tw


static func on_counter(fb: Feedback, d: ParryFeelData) -> void:
	if fb == null or d == null or fb.player == null:
		return
	var pos := fb.player.global_position
	if d.slash_len > 0.0:
		var dir := _toward_nearest(fb.get_tree(), pos)
		if fb.fx:  # 폭발 그림 위에 (FxLayer 획은 그 아래에 그려져 가려졌다)
			ParrySlash.spawn(fb.fx, pos - dir * d.slash_len * 0.15, pos + dir * d.slash_len * 0.85, d.slash_width, d.slash_time, d.slash_color)
	if d.counter_stop_time > 0.0 and stop_allowed(fb):
		GameTime.stop(fb.get_tree(), d.counter_stop_time, d.counter_stop_scale)


## 멈춤을 걸어도 되나: 이 영웅의 SkillCaster.hit_stop_enabled (시뮬·같이 싸우기 도우미는 끔, FeedbackKill과 같은 규칙).
static func stop_allowed(fb: Feedback) -> bool:
	return fb == null or fb.player == null or fb.get_tree() == null or SkillCaster.hit_stop_on_for(fb.get_tree(), fb.player)


## 반경 안 적을 비틀거리게 (기절). 센 적(우두머리)도 기존 stun 규칙을 따른다. 흔든 수를 돌려준다.
static func stagger_near(tree: SceneTree, pos: Vector2, radius: float, seconds: float) -> int:
	var n := 0
	if tree == null:
		return n
	for node in tree.get_nodes_in_group(Enemy.GROUP):
		var e := node as Enemy
		if e and is_instance_valid(e) and e.global_position.distance_to(pos) <= radius:
			e.stun(seconds)
			n += 1
	return n


static func _toward_nearest(tree: SceneTree, pos: Vector2) -> Vector2:
	var best: Node2D = null
	var best_d := INF
	if tree:
		for node in tree.get_nodes_in_group(Enemy.GROUP):
			var e := node as Node2D
			if e and is_instance_valid(e):
				var dd := e.global_position.distance_squared_to(pos)
				if dd < best_d:
					best_d = dd
					best = e
	return (best.global_position - pos).normalized() if best else Vector2.RIGHT
