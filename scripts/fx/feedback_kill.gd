class_name FeedbackKill
extends RefCounted
## 적 처치 반응 (Feedback.enemy_died): 소리·처치한 영웅 속성 모습, 시체 날리기 (쓰러져 남는 몸은 빼고),
## 정예·보스 마무리 (확인음·국악·진동·흔들림·밀기·슬로모션·확대), 잡몹 처치 흔들림·밀기·처치 멈춤.
## 상태(_last_kill_freeze)는 Feedback에. feedback.gd에서 나눔 (400줄, 동작 같음).


static func on_enemy_died(f: Feedback, e: Enemy, dir: Vector2, last_damage: int, posed: bool) -> void:
	var feel := f.feel
	f.play(&"die")
	var d := e.data
	var finisher := d != null and (d.is_boss or d.is_elite)
	var elem := DeathCause.burst(f, e, last_damage, finisher)  # 처치한 영웅의 속성 모습 (물·번개·글자·먹)
	if f.kill_fx and not posed:
		var tex := EnemySprite3D.corpse_texture(e)  # 3D 적은 구운 칸 (화면 텍스처는 적과 함께 지워진다)
		# 시체 그림만 칼 쪽으로. 화면 차기·흔들림은 예전 쪽 (카메라 자리가 스폰·화면 안 판정에 들어가 싸움이 바뀐다, 12-23)
		f.kill_fx.launch(e.global_position, HitBlow.corpse_dir(e), last_damage, tex, d.sprite_scale if d else 1.0,
			d.sprite_offset if d else Vector2.ZERO, d.sprite_tint if d else Color.WHITE,
			&"none" if elem else (d.death_style if d else &"smoke"), d.launch_scale if d else 1.0, finisher)
	if finisher:
		f.play(&"confirm_kill", 0.0)
		f.play(&"gugak_kill", 0.0)  # 국악 북·징 (파일이 있을 때만)
		HapticPlayer.cue(f, &"finisher", feel.haptic_finisher_ms, feel.haptic_finisher_amp)
		f.add_trauma(feel.finisher_trauma, dir)
		f.kick(dir, feel.finisher_kick_px)
		if f.is_inside_tree():
			GameTime.stop_world(f.get_tree(), feel.finisher_time, feel.finisher_time_scale, 0.0, true, 0.0, &"finisher_kill")  # 마무리 처치 (큰 순간: 기술 규칙 밖)
			ImpactFx.finisher(f)  # 확대·흰 번쩍임 (B7)
		return
	f.add_trauma(feel.kill_trauma, dir)
	HapticPlayer.cue(f, &"kill")  # 잡몹 처치: 지금(설정 0)은 진동 없음
	f.kick(dir, feel.kill_kick_px)
	var now := GameTime.now_ms() / 1000.0  # 게임 시각 (게임은 실제 시각 그대로, 시뮬·자동 조작은 판 시각 — 처치 멈춤 간격이 기계 빠르기를 타지 않게, 12-08)
	# 돌진 타격 처치는 멈추지 않는다 (지나가며 베기). 칼 박힘 중에도 처치 멈춤은 건다
	if feel.kill_freeze > 0.0 and now - f._last_kill_freeze >= feel.kill_freeze_min_gap and f.is_inside_tree() \
			and not DashDirection.striking and _hit_stop_on(f):  # 칼 박힘 중에도 처치 멈춤 (순신만 처치 순간이 밋밋하던 원인, docs/research/yi_swing_frames.md)
		f._last_kill_freeze = now
		GameTime.stop(f.get_tree(), feel.kill_freeze, 0.05, 0.0, false, 0.0, &"kill")


## 처치 멈춤을 걸어도 되나: 영웅의 SkillCaster.hit_stop_enabled (시뮬은 끔, caster 자리와 상관없이 무리로 찾음), 영웅 없으면 켬.
## 트리 안·간격 확인 뒤에 부른다 (무리 훑기는 멈춤을 걸 때만).
static func _hit_stop_on(f: Feedback) -> bool:
	return f.player == null or SkillCaster.hit_stop_on_for(f.get_tree(), f.player)
