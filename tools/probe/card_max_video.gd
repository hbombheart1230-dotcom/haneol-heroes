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
	GameTime.set_base(1.0)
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
	while t < seconds:
		if step < ORDER.size() and t >= float(ORDER[step][0]):
			var slot: int = SLOTS[ORDER[step][1]]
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
		t_prev = Time.get_ticks_usec()  # 저장 시간은 게임 시간에서 뺀다
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	print("MAXV draws %.0f max %d cover %.1f max %.1f frames %d" % [dsum / maxf(i, 1), dmax, csum / maxf(i, 1), cmax, i])
