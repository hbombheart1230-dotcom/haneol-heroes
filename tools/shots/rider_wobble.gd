extends SceneTree
## 말 탄 적이 휘청이나 (35): 옆에서 달려와 서고 → 순신이 진짜 평타로 연달아 치고 → 반대쪽으로 돌아 달린다. 6초쯤.
## godot --path . --resolution 756x840 --fixed-fps 60 -s res://tools/shots/rider_wobble.gd -- <out> <적 id>
## HH_MOUNT_OLD=1 이면 네 발 몸 상한을 끈다 (앞뒤 견줌). 줄: WB <물리 틀> <단계> at x,y (화면) rot 그림째 · body 3D 온몸 · spine 윗몸 · 까닭별 (모두 도) sq x,y dx

var _n := 0
var _f := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	seed(7)
	VfxRng.seed_for_test(7)
	if OS.get_environment("HH_MOUNT_OLD") == "1":
		EnemyMotionData.get_default().mount_tilt_deg = -1.0
	var main: Node = await ShotStage.open(self, &"four_garrisons_1443", &"yi_sun_sin")
	var p := main.get_node("Player") as Player
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	for i in 200:
		await process_frame
	if main.call("is_choosing"):
		(main.get("seal_choice") as SealChoice).pick(0)
	paused = false
	sp.active = false
	for e in sp.get_children():
		if e is Enemy:
			e.queue_free()
	p.health.max = 99999
	var spot := p.global_position
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % a[1]) as EnemyData, spot + Vector2(-380, 0))
	e.health.max = 999999
	e.health.current = 999999
	for i in 40:
		e.global_position = spot + Vector2(-380, 0)
		p.global_position = spot
		await _step(e, p, a[0], "")
	for i in 80:
		p.global_position = spot
		await _step(e, p, a[0], "run")
	spot = e.global_position + Vector2(84, 6)
	for i in 190:
		p.global_position = spot  # 영웅은 제자리: 말이 서서 맞는다
		await _step(e, p, a[0], "hit")
	spot = e.global_position + Vector2(-60, 330)
	for i in 110:
		p.global_position = spot
		await _step(e, p, a[0], "turn")
	print("WB done %d" % _n)
	quit()


func _step(e: Enemy, p: Player, out: String, what: String) -> void:
	p.health.current = 99999
	e.attack.hold(1.0)
	await RenderingServer.frame_post_draw
	if what == "":
		return
	_f += 1
	var r := e.reaction
	var l := r.lean if r else null
	var v := l.value().length() if l else 0.0
	var g: Array = EnemyGait.pose(e)
	var rec: Array = EnemyMotion.recover_pose(e)
	var s := e.sprite.scale / EnemySprite.base_scale(e)
	var at := e.get_global_transform_with_canvas().origin
	print("WB %d %s at %.0f,%.0f rot %.2f body %.2f spine %.2f tilt %.2f gait %.2f recover %.2f gallop %.2f boss %.2f sq %.3f,%.3f dx %.1f hp %d" % [_f, what, at.x, at.y,
		rad_to_deg(e.sprite.rotation), rad_to_deg(v * (l.body if l else 0.0)), rad_to_deg(v), rad_to_deg(r.tilt() if r else 0.0), rad_to_deg(float(g[1])), rad_to_deg(float(rec[1])),
		rad_to_deg(GallopRun.pose(e).y), rad_to_deg(float(BossMotion.pose(e)[2])), s.x, s.y, e.sprite.position.x, e.health.current])
	if _f % 2 == 0:
		root.get_texture().get_image().save_jpg("%s/f_%03d.jpg" % [out, _n], 0.88)
		_n += 1
