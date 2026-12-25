class_name BossFinaleFx
extends RefCounted
## 보스 처치 연출 (BossStaging.play_finale): 정예 마무리(ImpactFx.finisher)보다 한 단계 크게.
## 카메라 확대가 들어가 머물렀다 돌아오고, 한지색 번짐이 진하게 덮였다 천천히 빠진다 (실제 시간).
## 화면 흔들림은 더하지 않는다 (마무리 일격이 이미 한 번 흔든다: 큰 순간에만 한 번).
## Feedback이 없으면(테스트) 아무 일도 안 함.


static func play(fb: Feedback, f: BossFeelData) -> void:
	if fb == null or not fb.is_inside_tree() or f == null:
		return
	if fb.camera and f.finale_zoom > 1.0:
		var base: Vector2 = fb.camera.get_meta(&"base_zoom", fb.camera.zoom)
		var old: Tween = fb.camera.get_meta(&"zoom_tween") if fb.camera.has_meta(&"zoom_tween") else null
		if old and old.is_valid():
			old.kill()  # 정예용 짧은 확대 대신 길게
		var tw := fb.camera.create_tween().set_ignore_time_scale(true)
		tw.tween_property(fb.camera, "zoom", base * f.finale_zoom, f.finale_zoom_in) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_interval(f.finale_zoom_hold)
		tw.tween_property(fb.camera, "zoom", base, f.finale_zoom_out).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		fb.camera.set_meta(&"zoom_tween", tw)
	var b := _boss(fb)
	var bd := BossFallData.get_default()
	var falls := BossFall.on(b) != null  # 쓰러지는 몸이 보이는 대장: 하얀 화면은 아주 짧게, 글은 뒤에 (12-24)
	if f.finale_flash_alpha > 0.0:
		ImpactFx.flash(fb, fb.feel.impact_data().finisher_flash_color, bd.flash_alpha if falls else f.finale_flash_alpha, 0.0,
			bd.flash_time if falls else f.finale_flash_time, ImpactFx.FLASH_FINALE)  # 한지색
	var stamp := FinaleStamp.play(fb, b.get_viewport().get_canvas_transform() * b.global_position if b else Vector2(-1, -1))  # 큰 북 + 먹 번짐 + 붓글씨 "승리"
	if falls:
		var lean := fb.create_tween().set_ignore_time_scale(true)
		lean.tween_property(fb, "look", look_to(b), bd.hush + bd.hush_back).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		lean.tween_interval(maxf(f.finale_time - bd.hush - bd.hush_back - 0.9, 0.0))
		lean.tween_property(fb, "look", Vector2.ZERO, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if stamp and falls:
		stamp.ink_at = Vector2(-1, -1)
		stamp.late = bd.word_at - stamp.data.delay + 0.35
		stamp.hold_k = 0.45
		stamp.y_at = bd.words(spots(b)).y
	HapticPlayer.request(fb, fb.feel.haptic_finisher_ms * 3, 1.0, true)  # 길게 한 번 (흔들림 대신 손에)


## 화면을 기울이는 만큼 (world px): 쓰러진 대장과 영웅이 함께 가운데에 오게.
static func look_to(b: Enemy) -> Vector2:
	var p := MetaRef.valid(b.target) as Node2D
	return ((b.global_position - p.global_position) * BossFallData.get_default().look).limit_length(260.0) if p else Vector2.ZERO


## 글이 피할 높이들 (화면 몫): 기울인 뒤 대장의 몸 가운데와 영웅.
static func spots(b: Enemy) -> Array:
	var p := MetaRef.valid(b.target) as Node2D
	var view := b.get_viewport()
	var k := view.get_canvas_transform().get_scale().y * b.data.boss_feel.finale_zoom / maxf(view.get_visible_rect().size.y, 1.0)
	var mid := (p.global_position if p else b.global_position) + look_to(b)
	var out := []
	for n: Node2D in [b, p]:
		if n:
			out.append(0.5 + (n.global_position.y - 50.0 - mid.y) * k)
	return out


## 쓰러진 우두머리 (없으면 null): 먹이 그 자리에서 번진다. 처치 뒤엔 그룹에서 빠지므로 몸이 남은 노드에서 찾는다.
static func _boss(fb: Feedback) -> Enemy:
	for n in fb.get_tree().root.find_children("*", "", true, false):
		var b := n as Enemy  # 형 이름 검색은 class_name을 못 맞추므로 전부 훑어 거른다
		if b and b.data and b.data.is_boss:
			return b
	return null
