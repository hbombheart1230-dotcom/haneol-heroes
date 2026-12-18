class_name ParryFx
extends RefCounted
## 회피 성공(튕김)·반격(한칼) 연출 (ParryFeelData): 흰 불꽃, 튕김 소리, 멈춤, 화면 번쩍, 칼자국.
## 둘레 적 휘청은 연출이 아니라 전투 쪽 (SkillCaster.on_evade → EnemyHits.parry_near): 시뮬에도 들어가고 우두머리·정예 규칙을 거친다.
## 피해·체력은 건드리지 않는다. 둘레 적 휘청은 여기가 아니라 전투 쪽 (EnemyHits.parry_near).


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
		GameTime.stop_world(fb.get_tree(), d.evade_stop_time, d.evade_stop_scale, 0.0, false, 0.0, &"evade")  # 피하기 = 기술 밖
	if d.screen_flash_alpha > 0.0:
		flash(fb, d)


## 화면 번쩍: 바로 밝아져 머문 뒤 걷힌다 (보스 마무리와 같은 한지색 막, ImpactFx.flash가 트윈 하나를 맡는다).
static func flash(fb: Feedback, d: ParryFeelData) -> Tween:
	return ImpactFx.flash(fb, fb.feel.impact_data().finisher_flash_color, d.screen_flash_alpha, d.screen_flash_hold, d.screen_flash_fade, ImpactFx.FLASH_PARRY)


static func on_counter(fb: Feedback, d: ParryFeelData) -> void:
	if fb == null or d == null or fb.player == null:
		return
	var pos := fb.player.global_position
	if d.slash_len > 0.0 and not own_jet(fb):
		var dir := _toward_nearest(fb.get_tree(), pos)
		if fb.fx:  # 폭발 그림 위에 (FxLayer 획은 그 아래에 그려져 가려졌다)
			ParrySlash.spawn(fb.fx, pos - dir * d.slash_len * 0.15, pos + dir * d.slash_len * 0.85, d.slash_width, d.slash_time, d.slash_color)
	if d.counter_stop_time > 0.0 and stop_allowed(fb):
		GameTime.stop(fb.get_tree(), d.counter_stop_time, d.counter_stop_scale, 0.0, true, 0.0, &"counter")  # 반격 = 이름 붙은 순간


## 반격 기술이 제 물줄기 그림(jet_tex, 순신 울돌목 12-09 '금빛을 물총처럼')을 쏘면 공통 금빛 칼자국 대신 그것만.
static func own_jet(fb: Feedback) -> bool:
	var def := fb.skill_caster.def_of(SkillCaster.Slot.COUNTER) if fb.skill_caster else null
	return def != null and def.get("jet_tex") != null


## 멈춤을 걸어도 되나: 이 영웅의 SkillCaster.hit_stop_enabled (시뮬·같이 싸우기 도우미는 끔, FeedbackKill과 같은 규칙).
static func stop_allowed(fb: Feedback) -> bool:
	return fb == null or fb.player == null or fb.get_tree() == null or SkillCaster.hit_stop_on_for(fb.get_tree(), fb.player)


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
	if best == null:
		return Vector2.RIGHT
	var dir := (best.global_position - pos).normalized()
	return dir if dir.length_squared() > 0.0001 else Vector2.RIGHT  # 적이 영웅과 같은 자리면 오른쪽
