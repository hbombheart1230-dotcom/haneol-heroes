extends SceneTree
## 마무리 기술 흔들림 재기 + 60fps 칸 (12-22 사용자 '3타 뇌진격 흔들림이 계속 크게'): 다 자란 영웅이 실제 연타 길(TapChain)로
## 평타 → 마무리를 세 바퀴 하는 동안 칸마다 화면이 밀린 거리(카메라 offset = 흔들림 + 밀침)를 잰다. 적 여섯은 안 죽고 안 움직임.
## --fixed-fps 60 으로. -- <출력 폴더> <영웅 id> <none|beats|after> [frames]
## none = 패 없음, beats = 뇌진격 '타 +1' 셋, after = 여진 짝 땅울림 마무리 (0.35초 뒤 한 번 더; 적은 늘 기절). frames = 칸을 <출력>/clip/f_0000.png로 (칸마다 한 장).
## 줄: CALM <영웅> <패> fin <n> max <px> over1 <ms> (마무리 닿은 뒤 다음 평타 전까지) · CALMSUM … shaking <몫> (한 바퀴 중 1px 넘게 흔들린 시간) draws_avg draws_max

const FINS := 3
const SPOTS := [Vector2(95, -10), Vector2(140, 50), Vector2(150, -70), Vector2(200, 10), Vector2(110, 100), Vector2(215, -60)]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var hero := StringName(a[1])
	var cards: String = a[2]
	var save := a.size() > 3 and a[3] == "frames"
	DirAccess.make_dir_recursive_absolute(out.path_join("clip"))
	GameSettings.settings_path = OS.get_user_data_dir() + "/quake_calm_%d.cfg" % OS.get_process_id()
	ShotFixed.pin(self, 7)
	var main: Node = await ShotStage.open(self, &"manchuria_395", hero, 7)
	for i in 200:
		await process_frame
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	var atk := player.get_node("AutoAttack") as AutoAttack
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for c in sp.get_children():
		if c is Enemy:
			c.queue_free()
	SkillGrowthData.top_open = true
	var q := caster.kit.tap
	q.vfx_level = 9
	if cards == "beats":
		q.set("beats", int(q.get("beats")) + 3)
	elif cards == "after":
		SynergyState.active.append(load("res://data/upgrades/synergies/gwanggaeto_aftershock.tres"))  # 땅울림 마무리: 기절한 적이 있으면 0.35초 뒤 한 번 더
	var spot := ShotStage.brazier_spot(main) + Vector2(-80, 160)
	ShotStage.move_hero(main, spot)
	player.grant_invulnerability(9999.0)
	player.facing = Vector2.RIGHT
	atk.hold_auto(9999.0)
	var foes: Array[Enemy] = []
	for i in SPOTS.size():
		var e := sp.spawn_at(load("res://data/enemies/waegun_elite.tres" if i == 5 else "res://data/enemies/waegun_soldier.tres"), spot + (SPOTS[i] as Vector2))
		e.health.max = 9999999
		e.health.current = 9999999
		e.data = e.data.duplicate()
		e.data.move_speed = 0.0
		e.attack.hold(9999.0)
		foes.append(e)
	for i in 60:
		await process_frame
	var fb := Feedback.instance
	var fins: Array[int] = []
	var off := PackedFloat32Array()
	var draws := PackedInt32Array()
	var f := 0
	var end := 1 << 30
	var lines := PackedStringArray()
	var at := [0]
	caster.combo_count.connect(func(n: int) -> void:  # 마무리는 기억된 탭이 SkillCaster 안에서 내기도 한다 → 신호로 센다
		if n > caster.kit.combo_hits:
			fins.append(int(at[0])))
	while f < end and f < 600:
		at[0] = f
		if cards == "after":
			for e in foes:
				e.stun(0.2)
		if f % 6 == 0 and (fins.size() < FINS or f < end - 30):  # 마지막 뒤에도 평타로 이어 감
			atk.hold_auto(9999.0)
			TapChain.tap(caster)
		if fins.size() >= FINS and end > 600:
			end = f + 75
		await RenderingServer.frame_post_draw
		off.append(fb.camera.offset.length())
		draws.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		if save:
			root.get_texture().get_image().save_png("%s/clip/f_%04d.png" % [out, f])
			lines.append("%d" % int(f * 1000.0 / 60.0))
		f += 1
	if save:
		var t := FileAccess.open(out.path_join("clip/times.txt"), FileAccess.WRITE)
		t.store_string("\n".join(lines))
		t.close()
	if fins.size() < 2:
		print("CALM 마무리가 안 나옴 %d (칸 %d)" % [fins.size(), f])
		quit(1)
		return
	for k in fins.size():
		var stop: int = fins[k + 1] if k + 1 < fins.size() else off.size()
		var m := 0.0
		var over := 0
		var when := 0
		for i in range(fins[k], mini(fins[k] + 60, stop)):
			if off[i] > m:
				m = off[i]
				when = i - fins[k]
			over += 1 if off[i] > 1.0 else 0
		print("CALM %s %s fin %d at %d max %.1f over1 %d peak_ms %d" % [hero, cards, k, fins[k], m, roundi(over * 1000.0 / 60.0), roundi(when * 1000.0 / 60.0)])
	var shaking := 0
	var big := 0
	var ds := 0
	var dm := 0
	var from: int = fins[0]
	var to: int = fins[fins.size() - 1]
	for i in range(from, to):
		shaking += 1 if off[i] > 1.0 else 0
		big += 1 if off[i] > 5.0 else 0
		ds += draws[i]
		dm = maxi(dm, draws[i])
	var n := maxi(to - from, 1)
	print("CALMSUM %s %s cycle %.2f shaking %.0f big5 %.0f draws_avg %.1f draws_max %d" % [hero, cards, n / 60.0 / maxi(fins.size() - 1, 1),
		100.0 * shaking / n, 100.0 * big / n, float(ds) / n, dm])
	ShotFixed.unpin()
	quit()
