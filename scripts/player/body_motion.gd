class_name BodyMotion
extends RefCounted
## BodyMotionData 실행 (그림만, 사용자 2026-12-08): 영웅 몸 그림(PlayerView)을 돌리거나 벰 쪽으로 번쩍 옮긴다.
## 판정·피해·플레이어 자리(맞는 자리·카메라)·look_dir(적이 읽음)은 건드리지 않는다. 몸 옮김은 BackHop.lift처럼 우리 몫만
## view.position에 더하고 빼서, 구역 넘기(ZoneHop)가 그림 자리를 직접 쓰는 동안과 겹쳐도 틀어지지 않는다.
## 시간은 TickDelay(물리 틱, 시뮬과 같음)를 플레이어 아래에 둔다 → 영웅이 사라지면 같이 사라진다.

## view에 적어 두는 지금 우리 몫 (px, 플레이어 기준).
const META := &"body_motion_off"
## 뛰어오른 몫 (따로 적는다: 그림자는 이 몫을 '뜬 것'으로 읽어 땅에 남는다 — PlayerViewDraw).
const META_LIFT := &"body_motion_lift"
const META_RIG := &"body_rig_key"  ## 지금 한 번 동작이 쓸 3D 동작 이름 (비면 storm1·2·3)
const META_LIFT_TW := &"body_motion_lift_tw"


## 이 기술이 지금 몸 영웅의 제 기술인지 (집 소환으로 다른 영웅 기술을 빌려 쓰면 몸 동작·착지 늦춤 없음). 성장·연타 배율 복사본도 id로 본다.
static func owns(p: Player, def: SkillDef) -> bool:
	var k := p.hero.kit if p and p.hero else null
	if k == null or def == null:
		return false
	for s in [k.tap, k.dash, k.charge, k.counter]:
		if s and (s as SkillDef).id == def.id:
			return true
	return false


static func view_of(p: Player) -> PlayerView:
	return p.get_node_or_null("PlayerView") as PlayerView if p else null


## 시전 시작 (PlayerView._on_skill_started): 방향이 필요 없는 몸 돌려 베기(SPIN)·뛰어올라 내리찍기(LEAP).
## 순간이동(BLINK)·내딛어 베기(LUNGE)는 쪽을 정하는 기술이 blink·lunge를 부른다.
static func on_cast(view: PlayerView, def: SkillDef) -> void:
	var m := def.body_motion if def else null
	var p := view.player if view else null
	if m == null or p == null or not p.is_inside_tree() or not owns(p, def):
		return
	if m.kind == BodyMotionData.Kind.LEAP:
		_leap(view, m, def.hero_over_fx, def.cast_lead)
	elif m.kind == BodyMotionData.Kind.SPIN:
		_spin(view, m, def)


## 바라보는 쪽부터 휘감는 그림(vfx_impact.piece_dir)과 같은 쪽으로 spin_steps칸 돈다.
static func _spin(view: PlayerView, m: BodyMotionData, def: SkillDef) -> void:
	var p := view.player
	_play(view, m, 0, m.spin_sec, def.hero_over_fx, def.cast_lead)
	var start := p.facing.angle() if p.facing.length_squared() > 0.0001 else -PI * 0.5
	var sgn := 1.0 if def.vfx_impact == null or def.vfx_impact.piece_dir >= 0.0 else -1.0
	var n := maxi(m.spin_steps, 1)
	var step := m.spin_sec / n
	for i in n:
		var d := Vector2.from_angle(start + sgn * TAU * i / n)
		_at(p, step * i, func() -> void:
			if is_instance_valid(view):
				look(view, d, step * 1.5))


## 뛰어올라 내리찍기: 뜀 동작으로 leap_up초 동안 몸 그림이 leap_px 떴다가(우리 몫 y) 착지에 내리찍기 동작.
static func _leap(view: PlayerView, m: BodyMotionData, over_fx: bool, lead: float = -1.0) -> void:
	if m.leap_from_frame >= 0 and m.leap_peak_frame > m.leap_from_frame and not m.anims.is_empty():  # 박차기 → 공중 칸을 뜀 시간에 훑는다
		var anim := String(m.anims[0])
		var fps := 12.0
		var sheet := view.player.hero.sprite_sheet if view.player and view.player.hero else null
		if sheet and sheet.has_anim(anim):
			fps = sheet.fps[sheet.anim_names.find(anim)]
		view.play_oneshot(anim, m.leap_up, m.leap_from_frame, float(m.leap_peak_frame - m.leap_from_frame) / fps / maxf(m.leap_up, 0.01))
		view._over_fx = over_fx
	else:
		_play(view, m, 0, m.leap_up, over_fx)
	if m.leap_rise_share > 0.0:  # 부드럽게 떠올랐다 내려온다 (위로 감속, 아래로 가속), 착지는 leap_up 그대로
		var up := m.leap_up * m.leap_rise_share
		var tw := view.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)  # 착지(TickDelay)와 같은 물리 박자
		tw.tween_method(func(y: float) -> void: lift(view, y), 0.0, -m.leap_px, up).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(y: float) -> void: lift(view, y), -m.leap_px, 0.0, maxf(m.leap_up - up, 0.01)) 			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		view.set_meta(META_LIFT_TW, tw)
	else:
		move(view, Vector2(0, -m.leap_px), null, META_LIFT)
	_at(view.player, m.leap_up, func() -> void:
		if is_instance_valid(view):
			var tw0: Tween = view.get_meta(META_LIFT_TW) if view.has_meta(META_LIFT_TW) else null
			if tw0 and tw0.is_valid():
				tw0.kill()
			if m.leap_rise_share > 0.0:
				lift(view, 0.0)  # 착지: 뜬 몫을 반드시 0으로 (그림이 몸 위에 남지 않게)
			else:
				move(view, Vector2.ZERO, null, META_LIFT)
			_play(view, m, 1, m.swing_sec, over_fx, lead))


## 내딛어 베기 (기술이 쪽을 정한 뒤 부른다): 평타 내딛기 곡선(PlayerPose)으로 dir 쪽 lunge_px 나갔다가 동작이 끝나면 돌아온다.
static func lunge(p: Player, def: SkillDef, dir: Vector2) -> void:
	var m := def.body_motion if def else null
	var view := view_of(p)
	if m == null or m.kind != BodyMotionData.Kind.LUNGE or view == null or dir.length_squared() < 0.0001:
		return
	var d := dir.normalized()
	_play(view, m, 0, m.swing_sec, def.hero_over_fx, def.cast_lead)
	look(view, d, m.swing_sec)
	view._lunge_from = view._lunge_now
	view._lunge = d * m.lunge_px
	view._lunge_t = 0.0
	view._lunge_out = m.lunge_out
	view._lunge_back = m.lunge_back


## 순간이동 세 벰 (CounterSlashSkill이 벰마다 쪽을 넘긴다): 벰 k는 k × blink_step초 뒤 그 쪽 blink_px 앞에 번쩍 + anims[k],
## 마지막 벰 뒤 blink_return초에 제자리.
## live: 거짓이 되면 남은 벰을 버린다 (칼바람 도중 떠남 — stop과 같이).
static func blink(p: Player, def: SkillDef, dirs: Array[Vector2], stops: bool = true, live := Callable(), px := -1.0, face := Vector2.ZERO, pull_at := -1.0) -> void:
	var m := def.body_motion if def else null
	var view := view_of(p)
	if m == null or m.kind != BodyMotionData.Kind.BLINK or view == null or not p.is_inside_tree() or dirs.is_empty():
		return
	var pull := pull_at >= 0.0 and m.pull_lead > 0.0 and dirs.size() >= 2
	for k in dirs.size():
		var d := dirs[k].normalized()
		var is_pull := pull and k == dirs.size() - 1  # 마지막 벰 = 당김: 끝 동작을 0번 칸부터, 칼이 앞을 지나는 때가 막타 그림이 떠나는 때
		_at(p, pull_at if is_pull else m.blink_step * k, func() -> void:
			if is_instance_valid(view) and (not live.is_valid() or live.call()):
				_blink_beat(view, m, k, stops)
				move(view, d * (m.pull_px if is_pull and m.pull_px >= 0.0 else (m.blink_px if px < 0.0 else px)), m)
				look(view, face if face != Vector2.ZERO else d, m.blink_step + 0.1)
				if is_pull:
					_play(view, m, m.anims.size() - 1, m.pull_lead + m.pull_tail, def.hero_over_fx, def.cast_lead, 0)
					view.set_meta(META_RIG, String(m.pull_rig))
				else:
					_play(view, m, k, m.blink_step, def.hero_over_fx, def.cast_lead)
					view._oneshot_speed = m.blink_speed)
	_at(p, maxf(m.blink_step * dirs.size(), pull_at + m.pull_lead + 0.1 if pull else 0.0) + m.blink_return, func() -> void:
		if is_instance_valid(view) and (not live.is_valid() or live.call()):
			if m.blink_ghost and offset(view).length() > 1.0 and ghost_fx(view):
				ghost_fx(view).leave_at(p.global_position + offset(view), String(m.anims[(m.anims.size() - 1) if pull else (dirs.size() - 1) % m.anims.size()]) if not m.anims.is_empty() else "", m.blink_ghost_color, m.blink_ghost_life)  # 당김 뒤는 끝 동작 자세
			move(view, Vector2.ZERO, m))


## 벰 하나가 시작될 때: 떠나는 자리에 잔상(blink_ghost), 아주 짧은 멈칫(blink_hold). 첫 벰은 제자리라 잔상 없음.
static func _blink_beat(view: PlayerView, m: BodyMotionData, k: int, stops: bool = true) -> void:
	var p := view.player
	if m.blink_ghost and k > 0:
		var fx := ghost_fx(view)
		if fx:
			fx.leave_at(p.global_position + offset(view), String(m.anims[(k - 1) % m.anims.size()]) if not m.anims.is_empty() else "", m.blink_ghost_color, m.blink_ghost_life)
	if stops and m.blink_hold > 0.0 and p.is_inside_tree():  # 멈춤 끈 시전(시뮬·같이 싸우는 영웅)은 멈칫 없음
		GameTime.stop(p.get_tree(), m.blink_hold, m.blink_hold_scale, 0.0, true, 0.0, &"blink")


## 몸 동작을 지금 그만둔다: 옮긴 몫을 되돌리고 (붓 자국 없이) 벰 자세·돌린 몸도 끝 → 걷기·내닫기 그림이 바로 나온다.
static func stop(view: PlayerView) -> void:
	if view == null:
		return
	move(view, Vector2.ZERO)
	view.body_look_left = 0.0
	view._oneshot_left = 0.0
	view._hold_left = 0.0
	view._over_fx = false


static func ghost_fx(view: PlayerView) -> DashLookFx:
	for ch in view.get_children():
		if ch is DashLookFx:
			return ch
	return null


## 몸 그림을 플레이어 자리 + off로 (지난 우리 몫을 빼고 새 몫을 더함). 옮길 때 지나간 길에 붓 자국.
static func move(view: PlayerView, off: Vector2, m: BodyMotionData = null, key: StringName = META) -> void:
	var p := view.player
	var prev: Vector2 = view.get_meta(key, Vector2.ZERO)
	if p == null or not p.is_physics_processing():
		# 구역 넘기(ZoneHop)가 그림 높이(y)를 직접 쓰고 끝에 0으로 되돌리는 중: y 몫은 잊고, 손대지 않는 x 몫만 뺀다
		# (안 빼면 끝까지 옆으로 밀린 채 남는다, 검토 49fa63b3).
		view.position.x -= prev.x
		view.set_meta(key, Vector2.ZERO)
		return
	if off == prev:
		return
	view.position += off - prev
	view.set_meta(key, off)
	if m:
		_streak(p, p.global_position + prev, p.global_position + off, m)


## 뜬 높이(y, 위가 음수)를 그림에 바로 (부드러운 뜸 전용): move와 달리 물리가 쉬는 틈에도 몫을 버리지 않고 늘 맞춘다.
static func lift(view: PlayerView, y: float) -> void:
	if not is_instance_valid(view):
		return
	var prev: Vector2 = view.get_meta(META_LIFT, Vector2.ZERO)
	view.position.y += y - prev.y
	view.set_meta(META_LIFT, Vector2(prev.x, y))


## 몸 그림만 dir 쪽으로 sec초 (플레이어 look_dir은 그대로 — 적 판단에 안 섞인다).
static func look(view: PlayerView, dir: Vector2, sec: float) -> void:
	if dir.length_squared() > 0.0001:
		view.body_look = dir.normalized()
		view.body_look_left = maxf(view.body_look_left, sec) if view.body_look_left > 0.0 else sec


static func offset(view: PlayerView) -> Vector2:
	return view.get_meta(META, Vector2.ZERO) if view else Vector2.ZERO


static func _streak(p: Player, from: Vector2, to: Vector2, m: BodyMotionData) -> void:
	if not m.streak_on:
		return
	var tex := m.streak_tex
	if tex == null and p.hero and p.hero.dash_style:
		tex = p.hero.dash_style.path_strip  # 회피 자취와 같은 물빛 붓 (새 그림 없음)
	if tex and from.distance_squared_to(to) > 1.0:
		Feedback.vfx_strip(tex, from, to, m.streak_width, m.streak_time, m.streak_time * 0.3)


## 몸 동작 한 번. play_oneshot이 '기술 그림 위' 표시를 끄므로 그 기술 값으로 다시 켠다.
## 부르는 순간이 피해 순간이라 맞닿는 칸에서 lead초 앞 칸부터 튼다 (CastAnim.start_frame, 사용자 12-09 '몸이 피해와 같이 닿게').
## lead < 0이거나 시트를 모르면 첫 칸 (예전 그대로).
static func _play(view: PlayerView, m: BodyMotionData, k: int, sec: float, over_fx: bool, lead: float = -1.0, from_over := -1) -> void:
	if m.anims.is_empty():
		return
	var anim := String(m.anims[k % m.anims.size()])
	var from := from_over if from_over >= 0 else beat_from(view, m, k, anim, lead)
	view.play_oneshot(anim, trimmed_sec(view, anim, sec, from), from)
	view.set_meta(META_RIG, "")
	view.rig_alias = m.rig_alias  # 칼바람 전용 3D 동작 (play_oneshot이 늘 먼저 끈다)
	view._over_fx = over_fx


## sec초 뒤 (0이면 지금) f. 플레이어가 사라졌으면 부르지 않는다.
static func _at(p: Player, sec: float, f: Callable) -> void:
	if sec <= 0.0:
		f.call()
		return
	TickDelay.after(p, sec, func() -> void:
		if is_instance_valid(p):
			f.call())


## 늦은 칸부터 틀면 건너뛴 칸만큼 짧게 (CastAnim.of와 같이) — 안 그러면 마지막 칸에 멈춰 남은 시간을 서 있는다 (12-10 검토).
static func trimmed_sec(view: PlayerView, anim: String, sec: float, from: int) -> float:
	if from <= 0:
		return sec
	var sheet := view.player.hero.sprite_sheet
	var i := sheet.anim_names.find(anim)
	var fps := sheet.fps[i] if i < sheet.fps.size() else 12.0
	return maxf(sec - from / maxf(fps, 1.0), 1.0 / maxf(fps, 1.0))


## 몸 동작을 맞닿는 칸 lead초 앞부터 틀 칸 (시트·동작이 없거나 lead < 0이면 0).
## 동작 k의 시작 칸: 자료에 칸이 있으면 그것 (anim_from), 없으면 맞닿는 칸 lead초 앞.
static func beat_from(view: PlayerView, m: BodyMotionData, k: int, anim: String, lead: float) -> int:
	var i := k % maxi(m.anims.size(), 1)
	if i < m.anim_from.size() and m.anim_from[i] >= 0:
		return m.anim_from[i]
	return contact_from(view, anim, lead)


static func contact_from(view: PlayerView, anim: String, lead: float) -> int:
	var sheet := view.player.hero.sprite_sheet if view and view.player and view.player.hero else null
	if sheet == null or lead < 0.0 or not sheet.has_anim(anim):
		return 0
	var i := sheet.anim_names.find(anim)
	var fps := sheet.fps[i] if i < sheet.fps.size() else 12.0
	return CastAnim.start_frame(sheet.strike_frame(anim), fps, lead, sheet.frame_count(anim))
