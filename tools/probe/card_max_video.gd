extends "res://tools/probe/card_fx_audit.gd"
## 패를 다 먹은 3단계 영상 (12-18 메인 '패 효과 정리' 전후): 순신 일반 패 최대 겹 + 갈래 보상·큰 변형 하나씩(HH_MAX_CARDS, - 로),
## 네 기술 모습 단계 6(3단계), 4타 마무리 → 파도격 → 칼바람 → 울돌목 → 4타를 실속으로 쓰며 칸마다 찍는다 (<폴더>/f_000.png + times.txt).
## 같은 장면이라 전·후 판을 나란히 놓을 수 있다. 끝에 MAXV draws <평균> max <최대> cover <평균> max <최대>.

const ORDER := [[0.0, &"tap"], [1.3, &"dash"], [2.5, &"charge"], [3.9, &"counter"], [5.3, &"tap"]]


func _shoot(_slot: SkillCaster.Slot, out: String, seconds: float, _scale: float) -> void:
	var pool := player.hero.upgrade_pool
	var picks := OS.get_environment("HH_MAX_CARDS").split("-", false)
	var cards: Array[UpgradeDef] = []
	for u in pool.upgrades:
		if u:
			cards.append(u)
	for br in pool.branches:
		if br.reward and String(br.reward.id) in picks:
			cards.append(br.reward)
	for u in player.hero.major_pool.upgrades:
		if String(u.id) in picks:
			cards.append(u)
	for c in cards:
		for m in c.mods:
			if not SLOTS.has(m.target):
				continue
			var d: Object = caster.def_of(SLOTS[m.target])
			for k in maxi(c.max_stacks, 1):
				d.set(m.property, m.apply_to(d.get(m.property)))
	for s in SLOTS.values():
		caster.def_of(s).vfx_level = 6
	await _reset_scene(SkillCaster.Slot.TAP)
	GameTime.set_base(_scale)  # 1.0 = 실속, 0.25 = 느린 영상 (촘촘히)
	for i in 6:
		await RenderingServer.frame_post_draw
	_base = root.get_texture().get_image()
	var t := 0.0
	var i := 0
	var step := 0
	var lines: PackedStringArray = []
	var dsum := 0.0
	var dmax := 0
	var csum := 0.0
	var cmax := 0.0
	var t_prev := Time.get_ticks_usec()
	# HH_HOLD_CHARGE=<초>: 칼바람을 바로 쓰지 않고 기술 단추를 실제로 그만큼 눌렀다 뗀다 (모으기 표시가 영상에 나옴, 12-19 메인).
	# 모으기는 벽시계로 차므로 그림 저장 시간과 느린 배속만큼 누른 시각을 뒤로 민다.
	var hold := float(OS.get_environment("HH_HOLD_CHARGE")) if OS.get_environment("HH_HOLD_CHARGE") != "" else 0.0
	var release_at := -1.0
	while t < seconds:
		var shift := hold if step > 2 else 0.0
		if release_at >= 0.0:
			player.facing = Vector2.UP
			if caster.aim.active:
				caster.aim.dir = Vector2.UP  # 잡은 뒤에도 위(적 쪽)로 겨눈 채 (손가락으로 끌어 겨눈 것처럼)
		if release_at >= 0.0 and t >= release_at:
			caster.on_release(0, Time.get_ticks_usec() / 1_000_000.0)
			release_at = -1.0
		if step < ORDER.size() and t >= float(ORDER[step][0]) + shift:
			var slot: int = SLOTS[ORDER[step][1]]
			if hold > 0.0 and ORDER[step][1] == &"charge":
				_ring(8)
				caster.reset_cooldown(slot)
				player.facing = Vector2.UP  # 실제 손처럼 적 쪽(위)을 겨누고 모은다
				caster.on_press(0, Time.get_ticks_usec() / 1_000_000.0)
				release_at = t + hold
				step += 1
				continue
			_ring(8)
			caster.reset_cooldown(slot)
			if slot == SkillCaster.Slot.TAP:
				caster.finisher_bite = FinisherBite.for_hero(player.hero)
				FinisherBite.on_cast(player, caster.finisher_bite, caster.hit_stop_enabled)
				caster.cast(slot, 1.0)
				caster.finisher_bite = null
			else:
				caster.cast(slot, 1.0)
			step += 1
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var u := Time.get_ticks_usec()
		t += (u - t_prev) / 1_000_000.0 * Engine.time_scale
		if release_at >= 0.0:
			caster.input._press_time += (u - t_prev) / 1_000_000.0 * (1.0 - Engine.time_scale)
		t_prev = u
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var cv := _cover(img)
		dsum += dc
		dmax = maxi(dmax, dc)
		csum += cv
		cmax = maxf(cmax, cv)
		img.save_png("%s/f_%03d.png" % [out, i])
		lines.append(str(roundi(t * 1000.0)))
		i += 1
		var u2 := Time.get_ticks_usec()
		if release_at >= 0.0:
			caster.input._press_time += (u2 - u) / 1_000_000.0  # 저장 시간만큼 모으기도 멈춘다
		t_prev = u2  # 저장 시간은 게임 시간에서 뺀다
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	print("MAXV draws %.0f max %d cover %.1f max %.1f frames %d" % [dsum / maxf(i, 1), dmax, csum / maxf(i, 1), cmax, i])
