extends SceneTree
## 시마즈 필살의 글이 읽히나 (사용자 12-25 "공격 피하는거 기꺽 뭐 안걸려"): 길이 차오를 때 안내 (hint) · 굳을 때 (lock) · 내닫기로 피한 바로 뒤와 한마디 (dodge·dodge_tip).
## 이어서 화약 연기를 깔고 바로 필살을 걸어, 마지막 칼 예고·창이 열린 동안 연기가 남는지 센다 ([smoke] 줄, smoke_*).
## godot --path . --fixed-fps 60 --resolution 540x1260 -s res://tools/shots/shimazu_answer_shot.gd -- <out 폴더>

const DODGE_AFTER := 0.3  # 굳은 뒤 내닫기까지 초

var out := ""
var p: Player
var e: Enemy


func _initialize() -> void:
	_run()


func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"noryang_1598", &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	p = main.get_node("Player") as Player
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	e = sp.spawn_boss()
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	await _pilsal("", false)
	await _pilsal("smoke_", true)
	quit()


func _pilsal(tag: String, smoke: bool) -> void:
	var home := p.global_position
	for i in 420:
		await process_frame
		p.health.current = p.health.max
		e.attack.hold_left = 9.0
		p.global_position = home
		e.global_position = home + Vector2(0, -300)
	if smoke:
		var b := (load("res://data/enemies/frenzy_skill/shimazu.tres") as BossFrenzySkillData).trade_in.debuff
		SlipField.lay(e, b, e.global_position, Vector2.DOWN, 340.0, 340.0)
		for i in 40:
			await process_frame
		await _snap(tag + "before")
	e.set_meta(BossBigBeat.COUNT, 0)
	e.attack.hold_left = 0.0
	e.attack._cooldown = 0.0
	var bb := BossBigBeat.of(e)
	bb.state = BossBigBeat.State.WAIT
	bb.clock.pending = true
	bb.clock.gap_left = 0.0
	bb.left = 0.0
	var began := -1.0
	var locked := -1.0
	var dodged := -1.0
	var dashed := false
	var took := {}
	var smoke_after := 0.0
	var smoke_tell := 0
	for i in 1500:
		await process_frame
		p.health.current = p.health.max
		var now := EnemyAttack.now_sec()
		if began < 0.0 and bb.state == BossBigBeat.State.RUN:
			began = now
		if began < 0.0:
			p.global_position = home
			continue
		var alive := e.get_parent().get_children().any(func(n: Node) -> bool: return n is PowderSmoke)
		if alive:
			smoke_after = now - began
		if PilsalCounterAnswer.on(e) and PilsalCounterAnswer._final(e):
			smoke_tell += int(alive)
			var k := PilsalCounterAnswer.fill_k(now, float(e.get_meta(PilsalCounterAnswer.FILL_FROM, now)), float(e.get_meta(PilsalCounterAnswer.FILL_TO, now)), 1.0)
			if k > 0.35 and not took.has("hint"):
				took["hint"] = true
				print("[answer] final tell at %.2f" % (now - began))
				await _snap(tag + "hint")
			if k >= 1.0 and not took.has("open"):
				took["open"] = true
				await _snap(tag + "open")
		if e.has_meta(PilsalRange.LOCKED) and locked < 0.0:
			locked = now
		if locked > 0.0 and not took.has("lock") and now - locked > 0.08:
			took["lock"] = true
			await _snap(tag + "lock")
		if locked > 0.0 and not dashed and now - locked >= DODGE_AFTER:
			dashed = p.request_dash(Vector2.RIGHT)
		if began > 0.0 and not took.has("hint"):
			(p.get_node("SkillCaster") as SkillCaster).open_counter(1.0)  # 앞서 피해서 열려 있던 반격: 예고 동안 흐려야 한다
		var v := BigBeatCueView.of(e)
		if v and v.done_dodge:
			if dodged < 0.0:
				dodged = v._t
			if v._t > 0.15 and not took.has("dodge"):
				took["dodge"] = true
				await _snap(tag + "dodge")
			if v._t > 0.8 and not took.has("tip"):
				took["tip"] = true
				await _snap(tag + "dodge_tip")
				break
	print("[smoke] %s필살 시작 뒤 연기가 남은 초 %.2f · 마지막 칼 예고 동안 연기가 있던 틀 %d · 찍음 %s" % [tag, smoke_after, smoke_tell, took.keys()])
	bb.fold()


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	var v := BigBeatCueView.of(e)
	print("[answer] %s word '%s' tip '%s' draws %d" % [name, v.stagger_word if v else "-", v.dodge_tip if v else "-", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
