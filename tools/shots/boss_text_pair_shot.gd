extends SceneTree
## 대장 글 읽힘 짝 (boss-sig 12-14, 사용자 "시마즈 쪽이 문구나 간판이 잘 보이던데"): 같은 순간을 대장마다 —
##   간판 예고(기술 이름) · 간판 친 뒤 · 필살 외침 + 셈 막대 · 셈 1.6초 뒤 · 단계 외침 — 글 있음/없음 두 장씩.
## 두 장의 차이 = 글 픽셀. 글 자리(바뀐 픽셀 테두리 상자) 안 바탕 밝기·얼룩(표준편차)·글 대비를 수치로.
## 영웅은 무적, 평타 끔 (영웅 효과가 끼지 않게). 판정·데이터는 건드리지 않는다.
## godot --path . --resolution 330x587 -s res://tools/shots/boss_text_pair_shot.gd -- <출력 폴더> <무대 id> [영웅 id]
## 결과 줄: TEXTPAIR <순간> px <글 픽셀> rect <x,y,w,h> bg_mean <0~1> bg_std <0~1> text_mean <0~1> contrast <글-바탕> labels <떠 있는 글>

var out := ""
var main: Node
var boss: Enemy


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(7)
	main = await ShotStage.open(self, StringName(a[1]), StringName(a[2] if a.size() > 2 else "yi_sun_sin"))
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	boss = sp.spawn_boss()
	await _wait(4.5, player)  # 등장 띠·소개
	await _picks()
	var sig: EnemyAttackData = null
	for l in [boss.data.patterns] + boss.data.phases.map(func(p: BossPhaseData) -> Array: return p.patterns):
		for d: EnemyAttackData in l:
			if sig == null and d.move_rank == EnemyAttackData.MoveRank.SIGNATURE:
				sig = d
	var keep := boss.attack.patterns.duplicate()
	boss.phase_invuln = 0.0
	if sig:
		boss.attack.set_patterns([sig])
		await _until(func() -> bool: return _has_label(sig.move_name), 20.0, player)
		print("TEXTPAIR sig ", sig.move_name, " seen ", _has_label(sig.move_name))
		await _wait(0.15, player)
		await _pair("1_sig_tell")
		await _until(func() -> bool: return boss.attack.state != EnemyAttack.State.WINDUP, 4.0, player)
		await _wait(0.5, player)
		await _pair("2_sig_after")
	boss.attack.set_patterns(keep)
	var f := BossFrame.of(boss)
	var line := f.pilsal_lines[0] if f and f.pilsal_lines.size() > 0 else 0.85
	var ent := f.calls.entrance_hp if f and f.calls else 0.0
	if ent > line:  # 실제 판 차례: 등장 부르기 줄을 먼저 넘기고 몇 초 뒤 필살 줄
		boss.health.current = int(boss.health.max * (ent + 0.01))
		boss.health.damage(int(boss.health.max * 0.02))
		await _wait(6.0, player)
	boss.health.current = int(boss.health.max * (line + 0.01))
	boss.health.damage(int(boss.health.max * 0.02))
	var beat := BossBigBeat.of(boss)
	if beat and beat.clock:
		beat.clock.pending = true
	await _until(func() -> bool: return BigBeatCueView.of(boss) != null, 20.0, player)
	print("TEXTPAIR pilsal cue ", BigBeatCueView.of(boss) != null)
	await _wait(0.6, player)
	await _pair("3_pilsal_shout")
	await _wait(1.6, player)
	await _pair("4_pilsal_count")
	if BossBreakCheck.checking(boss):
		BossBreak.chip(boss, boss.poise.gauge_max * 3.0)
	await _wait(5.0, player)
	var ph_frac := 0.0
	for ph: BossPhaseData in boss.data.phases:
		if ph.hp_frac < boss.health.percent() and ph.hp_frac > ph_frac:
			ph_frac = ph.hp_frac
	if ph_frac > 0.0:
		boss.health.current = int(boss.health.max * (ph_frac + 0.01))
		boss.health.damage(int(boss.health.max * 0.02))
		await _wait(0.45, player)
		await _pair("5_phase_shout")
	print("TEXTPAIR done ", out)
	quit()


## 글 있음/없음 두 장: 멈춘 채 같은 화면을 두 번 그린다 (글만 끔).
func _pair(name: String) -> void:
	paused = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var on := root.get_texture().get_image()
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var texts := _labels()
	FxLayer.numbers_hidden = true
	_redraw_fx()
	var views := _views(false)
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var off := root.get_texture().get_image()
	FxLayer.numbers_hidden = false
	_redraw_fx()
	for v: CanvasItem in views:
		v.visible = true
	paused = false
	on.save_png("%s/%s_on.png" % [out, name])
	off.save_png("%s/%s_off.png" % [out, name])
	_measure(name, on, off, texts)
	print("TEXTDRAW %s draws %d" % [name, draws])


func _measure(name: String, on: Image, off: Image, texts: String) -> void:
	var w := on.get_width()
	var h := on.get_height()
	var r := Rect2i(w, h, -w, -h)
	var n := 0
	var tsum := 0.0
	for y in range(0, h, 1):
		for x in range(0, w, 1):
			var c1 := on.get_pixel(x, y)
			var c0 := off.get_pixel(x, y)
			if absf(c1.get_luminance() - c0.get_luminance()) > 0.12:
				n += 1
				tsum += c1.get_luminance()
				r = r.expand(Vector2i(x, y)) if r.size.x >= 0 else Rect2i(x, y, 1, 1)
	var s := 0.0
	var s2 := 0.0
	var m := 0
	if n > 0:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var l := off.get_pixel(x, y).get_luminance()
				s += l
				s2 += l * l
				m += 1
	var mean := s / maxf(m, 1)
	var sd := sqrt(maxf(s2 / maxf(m, 1) - mean * mean, 0.0))
	var tm := tsum / maxf(n, 1)
	print("TEXTPAIR %s px %d rect %d,%d,%d,%d bg_mean %.3f bg_std %.3f text_mean %.3f contrast %.3f labels %s" % [
		name, n, r.position.x, r.position.y, r.size.x, r.size.y, mean, sd, tm, absf(tm - mean), texts])


func _has_label(t: String) -> bool:
	var fx = Feedback.instance.fx if Feedback.instance else null
	if fx == null:
		return false
	for f: Dictionary in fx.get("_fx"):
		if f["kind"] == "number" and String(f["text"]) == Loc.t(t):
			return true
	return false


func _redraw_fx() -> void:
	if Feedback.instance and Feedback.instance.fx:
		Feedback.instance.fx.queue_redraw()


func _labels() -> String:
	var parts: Array[String] = []
	var fx = Feedback.instance.fx if Feedback.instance else null
	if fx:
		for f: Dictionary in fx.get("_fx"):
			if f["kind"] == "number" and not String(f["text"]).is_valid_int():
				parts.append("%s@%d" % [f["text"], int(f["size"])])
	for v: CanvasItem in _views(true):
		parts.append(v.get_class() if v.get_script() == null else String(v.get_script().get_global_name()))
	return "[" + ";".join(parts) + "]"


## 화면 글 겹 (외침·셈·깃발 알림). keep=false면 숨기고 돌려준다.
func _views(keep: bool) -> Array:
	var got: Array = []
	for n in root.find_children("*", "CanvasItem", true, false):
		if n is BigBeatCueView or n is BossFlagPrompt:
			if not keep:
				(n as CanvasItem).visible = false
			got.append(n)
	return got


func _picks() -> void:
	var sc := main.get("seal_choice") as SealChoice
	for i in 10:
		if sc == null or not sc.is_open():
			return
		sc.pick(0)
		paused = false
		await _wait(0.3, null)


func _until(cond: Callable, limit: float, player: Player) -> void:
	var t := 0.0
	while t < limit and not bool(cond.call()):
		await process_frame
		_hold(player)
		t += 1.0 / 60.0


func _wait(seconds: float, player: Player) -> void:
	var t := 0.0
	while t < seconds:
		await process_frame
		if player:
			_hold(player)
		t += 1.0 / 60.0


func _hold(player: Player) -> void:
	if is_instance_valid(boss):
		player.global_position = player.global_position.lerp(boss.global_position + Vector2(0, 130), 0.1)
	var sc := main.get("seal_choice") as SealChoice
	if sc and sc.is_open():
		sc.pick(0)
		paused = false
