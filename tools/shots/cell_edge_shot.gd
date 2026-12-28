extends SceneTree
## 3D 적의 그림이 제 칸 끝에서 칼로 자른 듯 끊기는지 (12-29): 진짜 무대에 적 둘을 영웅 좌우에 세워 옆으로 쏘게 하고,
## 광개토의 마무리 기술 → 2타 → 3타로 끌고 띄운다. 0.05초마다 적 둘레를 크게 오려 두고, 3D 칸 네 변에 닿은 화소 수도 적는다 (0 = 안 잘림).
## capture.yml: script=res://tools/shots/cell_edge_shot.gd args="{OUT} <적 id> <무대> <영웅>" fixed_fps=60 resolution=1080x1920
## 결과: <OUT>/<shot|lift>_<적>_<칸>.png, <OUT>/truth/edge.csv (장면, 칸, 적, 동작, 변에 닿은 화소, 높이 px)

const LIMIT_MSEC := 900000  # 도구가 멎으면 이때 끝낸다
const CROP := 230.0  # 오리는 네모 (판 px)
const STEP := 3

var _rows := PackedStringArray(["scene,frame,foe,clip,edge,lift"])


func _initialize() -> void:
	_run()


func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > LIMIT_MSEC:
		print("[edge] 시간 넘김")
		return true
	return false


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_edge_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, StringName(a[2]), StringName(a[3]))
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	(player.get_node("AutoAttack") as AutoAttack).hold_auto(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	for k in 600:
		await process_frame
		if k > 40 and not TellUnderUi.banner_holding() and not SetPieceHush.holding():  # 물결 띠 동안은 예고가 안 뜬다
			break
	DirAccess.make_dir_recursive_absolute(a[0] + "/truth")
	var foes: Array[Enemy] = []
	for x: float in [-110.0, 110.0]:
		var e := sp.spawn_at(load("res://data/enemies/%s.tres" % a[1]) as EnemyData, player.global_position + Vector2(x, 0.0))
		e.move_speed = 0.0
		e.health.max = 999999
		e.health.current = 999999
		e.attack.hold(9999.0)
		foes.append(e)
	for i in 40:
		await process_frame
	for e in foes:
		e.attack.state = EnemyAttack.State.READY
		e.attack.hold_left = 0.0
		if not EnemyAttackPhase.begin(e.attack, e.global_position, player):
			print("[edge] 시작 못함")
	await _film(a[0], "shot", foes, 120)
	var caster := player.get_node("SkillCaster") as SkillCaster
	for side: int in [1, 0]:
		for e in foes:
			e.attack.cancel()
			e.attack.hold(9999.0)
		player.facing = Vector2.RIGHT if side == 1 else Vector2.LEFT
		caster.cast(SkillCaster.Slot.TAP, 0.0, caster.kit.combo_finisher_mult, 0.0)
		await _film(a[0], "lift%d" % side, foes, 48)
		for blow: int in [2, 3]:
			(player.get_node("AutoAttack") as AutoAttack).manual_strike(blow, false)
			await _film(a[0], "lift%d_%d" % [side, blow], foes, 48)
	for turn in 4:  # 위 기술에 뜨는 동작이 안 나온 적도: 정복자의 일격이 부르는 "크게 날리기"를 네 쪽으로 그대로 건다
		for i in 60:
			await process_frame
		for e in foes:
			ComboSteps.launch(e, Vector2.RIGHT.rotated(turn * TAU / 4.0), 120.0)
		await _film(a[0], "fly%d" % turn, foes, 30)
	var f := FileAccess.open(a[0] + "/truth/edge.csv", FileAccess.WRITE)
	f.store_string("\n".join(_rows) + "\n")
	f.close()
	quit()


func _film(out: String, scene: String, foes: Array[Enemy], frames: int) -> void:
	for n in frames:
		await process_frame
		if n % STEP != 0:
			continue
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var k := Vector2(img.get_size()) / root.get_visible_rect().size
		for i in foes.size():
			var e := foes[i]
			var rig := EnemySprite3D.rig_of(e)
			_rows.append("%s,%d,%d,%s,%d,%.1f" % [scene, n, i, rig.body_anim() if rig else "-", _edge(rig), e.launch.lift() + AirJuggle.height(e)])
			var c := e.get_global_transform_with_canvas()
			var half := Vector2.ONE * CROP * 0.5 * c.get_scale().x
			var mid := c * Vector2(0.0, -35.0)
			img.get_region(Rect2i((mid - half) * k, half * 2.0 * k).intersection(Rect2i(Vector2i.ZERO, img.get_size()))) \
				.save_png("%s/%s_%d_%03d.png" % [out, scene, i, n])


## 3D 칸 네 변에 닿은 (비치지 않는) 화소 수.
func _edge(rig: Node) -> int:
	if rig == null:
		return -1
	var img: Image = rig.texture().get_image()
	var s := img.get_size()
	var hits := 0
	for x in s.x:
		hits += int(img.get_pixel(x, 0).a > 0.2) + int(img.get_pixel(x, s.y - 1).a > 0.2)
	for y in s.y:
		hits += int(img.get_pixel(0, y).a > 0.2) + int(img.get_pixel(s.x - 1, y).a > 0.2)
	return hits
