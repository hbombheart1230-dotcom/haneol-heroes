class_name PlayerSpriteLook
extends RefCounted
## 영웅 그림 꾸미기 한 틱 (PlayerView에서 나눔, 파일 400줄 규칙 — build/plan/file_size_review.md P1): 무적·내닫기·맞음 색,
## 기술 위 그리기 층, 동작 빠르기(달리기·서기·한 번 동작), 모으는 자세·내닫기 자세 붙잡기, 칼 박힘 풀림 빠르기, 몸 자세(PlayerPose).
## 상태(_sprite·_oneshot*·_posing…)는 PlayerView에 그대로 (PlayerPose와 같은 방식). _update_sprite가 동작을 고른 뒤 부른다.


static func apply(v: PlayerView, delta: float, feel: CombatFeelData) -> void:
	var tint := Color(1, 1, 1)
	var ds := v.player.hero.dash_style if v.player.hero else null
	if v.player.skill_invuln_left() > 0.0 and not v.player.is_dashing():
		tint = EvadeRim.body_tint()  # 무적: 옅은 금빛 (테두리가 주 표시, EvadeRimData)
	elif v.player.is_dashing():
		tint = ds.body_tint if ds else Color(0.75, 0.9, 1.0)
		tint.a = ds.body_alpha if ds else 1.0  # 광개토 번개 순간이동·사임당 먹으로 흩어짐
	var mod := v.hurt_tint(tint)
	if v._sprite.modulate != mod:  # 같은 값은 다시 쓰지 않는다 (쓸 때마다 그리기 알림, 2026-12-03 한가한 틀)
		v._sprite.modulate = mod
	var cur := v.current_anim()
	var z := feel.cast_over_fx_z if v._over_fx and cur == v._oneshot and v._oneshot_left > 0.0 else 0
	if v.player.art_over_left > 0.0:  # 시전이 끝난 뒤의 기술 그림(분신의 획)도 몸 뒤로
		v.player.art_over_left -= delta
		if not HeroOcclusion.hero_covered:
			z = maxi(z, feel.cast_over_fx_z)
	if v.player.hurt_beat.over_left > 0.0:  # 적장에게 맞은 첫 순간: 몸이 먹 튐·불 획에 안 묻히게
		v.player.hurt_beat.over_left -= delta
		if HeroOcclusion.hero_covered:  # 큰 적 몸에 가린 채 맞음: 가리는 규칙이 먼저
			v.player.hurt_beat.over_left = 0.0
		else:
			z = maxi(z, HurtFeelData.get_default().over_fx_z)
	HurtCue.own_z = z
	if HurtCue.lift_z > 0 and not HeroOcclusion.hero_covered:  # 맞은 순간 세상이 어두워질 때 영웅만 그대로 (HurtCue)
		z = maxi(z, HurtCue.lift_z)
	if v.z_index != z:
		v.z_index = z
	var speed := v.run_anim_speed() if cur == "run" else (feel.idle_anim_speed if cur == "idle" 		else (v._oneshot_speed if cur == v._oneshot else 1.0))
	if cur == v._oneshot and v._oneshot_left > 0.0:  # 평타 재생 곡선: 칼 닿은 때부터 느리게 (SwingFollow, 지난 시간으로 — 3D는 칸이 늘 0)
		speed = SwingFollow.speed_at(v._oneshot_total - v._oneshot_left, v._follow_at, speed, v._follow_speed)
	var frame := -1
	if v._posing and v._oneshot_left <= 0.0:  # 모으는 자세: 첫 칸에 멈춤
		frame = 0
		speed = 0.0
	var hold := DashLook.pose_frame(v.player, v._sheet)  # 내닫기 자세: 내지르기·낮추기 한 칸을 붙잡는다
	if hold >= 0:
		frame = mini(hold, v._sprite.sprite_frames.get_frame_count(v._sprite.animation) - 1)
		speed = 0.0
	if v._hitstop_left > 0.0 and cur == v._oneshot:
		speed = 0.0
	elif v.player.bite.releasing() and cur == v._oneshot:  # 풀리면서 잠깐 빠르게 (멈춘 만큼 되찾기)
		speed *= v.player.bite.anim_speed()
	if cur == "death":  # 쓰러지는 한 박자(DeathBeat) 동안 세상은 느려도 영웅은 제 빠르기로 쓰러진다 (16.1 안 '다')
		speed = DeathBeatData.get_default().fall_speed / maxf(Engine.time_scale, 0.05)
	if frame >= 0:
		v._sprite.frame = frame
	if v._sprite.speed_scale != speed:
		v._sprite.speed_scale = speed
	if v.player.hero:
		PlayerPose.tick(v, delta)
