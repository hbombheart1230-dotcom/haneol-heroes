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
	v._sprite.modulate = v.hurt_tint(tint)
	var cur := v.current_anim()
	v.z_index = feel.cast_over_fx_z if v._over_fx and cur == v._oneshot and v._oneshot_left > 0.0 else 0
	v._sprite.speed_scale = v.run_anim_speed() if cur == "run" else (feel.idle_anim_speed if cur == "idle" 		else (v._oneshot_speed if cur == v._oneshot else 1.0))
	if v._posing and v._oneshot_left <= 0.0:  # 모으는 자세: 첫 칸에 멈춤
		v._sprite.frame = 0
		v._sprite.speed_scale = 0.0
	var hold := DashLook.pose_frame(v.player, v._sheet)  # 내닫기 자세: 내지르기·낮추기 한 칸을 붙잡는다
	if hold >= 0:
		v._sprite.frame = mini(hold, v._sprite.sprite_frames.get_frame_count(v._sprite.animation) - 1)
		v._sprite.speed_scale = 0.0
	if v._hitstop_left > 0.0 and v.current_anim() == v._oneshot:
		v._sprite.speed_scale = 0.0
	elif v.player.bite.releasing() and v.current_anim() == v._oneshot:  # 풀리면서 잠깐 빠르게 (멈춘 만큼 되찾기)
		v._sprite.speed_scale *= v.player.bite.anim_speed()
	if v.player.hero:
		PlayerPose.tick(v, delta)
