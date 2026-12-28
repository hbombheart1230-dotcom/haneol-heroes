extends SceneTree
## 예고가 치는 적의 몸짓을 덮나 (12-29): 같은 무대·같은 자리에서 끔(0)·옅게(1)·앞 가장자리부터(2)를 차례로 찍는다. 물결 글이 지나간 뒤에.
## args="{OUT} <적.적> <무대> <영웅> <0.1.2> <자리 번호.번호 (0 오른쪽부터 시계 45도)> [거리 px]"
## 결과: truth/k_<적>_<자리>_<안>_<때>.png (때: 0 시작 1 가장 든 끝 2 치는 틀 3 그 뒤), clip/ = 첫 적 첫 자리를 안마다 이어서.

const SIZE := 480
const LIMIT_MSEC := 780000


func _initialize() -> void:
	_run()


func _process(_delta: float) -> bool:
	return Time.get_ticks_msec() > LIMIT_MSEC


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_own_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, StringName(a[2]), StringName(a[3]))
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	player.set_physics_process(false)
	for n in ["AutoAttack", "SkillCaster"]:
		var c := player.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	sp.set_physics_process(false)  # 물결만 멈춤 (_process는 적 그림을 넘긴다)
	for k in 330:  # 물결 글이 뜨고 지나갈 때까지
		await process_frame
	DirAccess.make_dir_recursive_absolute(a[0] + "/clip")
	DirAccess.make_dir_recursive_absolute(a[0] + "/truth")
	var far := float(a[6]) if a.size() > 6 else 105.0
	var keep := TelegraphStyleData.default().own_alpha
	var rows := PackedStringArray(["foe,spot,mode,start,strike,draws"])
	var times := PackedStringArray()
	for id in a[1].split("."):
		for spot in a[5].split("."):
			for mode in a[4].split("."):
				TelegraphStyleData.default().own_alpha = 1.0 if mode == "0" else keep
				TellOwnBody.front_cut = mode == "2"
				var clip := id == a[1].split(".")[0] and spot == a[5].split(".")[0]
				rows.append(await _one(a[0], sp, player, id, int(spot), mode, far, times if clip else null))
				print("[own] ", rows[-1])
	for p: Array in [["clip/times.txt", times], ["truth/own.csv", rows]]:
		var f := FileAccess.open(a[0] + "/" + p[0], FileAccess.WRITE)
		f.store_string("\n".join(p[1]) + "\n")
		f.close()
	quit()


func _one(out: String, sp: EnemySpawner, player: Player, id: String, spot: int, mode: String, far: float, times: Variant) -> String:
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var foes: Array[Enemy] = []
	for i: int in [spot, (spot + 3) % 8, (spot + 5) % 8]:  # 치는 것 하나와 곁의 둘
		var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, player.global_position + Vector2.from_angle(i * TAU / 8.0) * far)
		e.move_speed = 0.0
		e.health.max = 999999
		e.health.current = 999999
		e.attack.hold(9999.0)
		foes.append(e)
	for k in 30:
		await process_frame
	var e := foes[0]
	e.attack.state = EnemyAttack.State.READY
	e.attack.hold_left = 0.0
	EnemyAttackPhase.begin(e.attack, e.global_position, player)
	var peak: Image = null
	var strike := -1
	var draws := 0
	for n in 110:
		await process_frame
		await RenderingServer.frame_post_draw
		var up := e.attack.state == EnemyAttack.State.WINDUP
		var want := n == 0 or strike < 0 or n == strike + 9 or times != null
		var img: Image = _shot(player) if want else null
		if n == 12:
			draws = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		if n == 0:
			_save(img, out, id, spot, mode, 0)
		if up and e.attack.windup_ratio() < 0.8:
			peak = img
		elif not up and strike < 0:
			strike = n
			_save(peak, out, id, spot, mode, 1)
			_save(img, out, id, spot, mode, 2)
		if times != null:
			img.save_png("%s/clip/f_%03d.png" % [out, times.size()])
			times.append(str(roundi(times.size() * 1000.0 / 60.0)))
		if strike >= 0 and n == strike + 9:
			_save(img, out, id, spot, mode, 3)
			break
	return "%s,%d,%s,0,%d,%d" % [id, spot, mode, strike, draws]


func _save(img: Image, out: String, id: String, spot: int, mode: String, k: int) -> void:
	if img:
		img.save_png("%s/truth/k_%s_%d_%s_%d.png" % [out, id, spot, mode, k])


func _shot(player: Player) -> Image:
	var img := root.get_texture().get_image()
	var c := Vector2i(player.get_global_transform_with_canvas().origin * Vector2(img.get_size()) / root.get_visible_rect().size)
	c = c.clamp(Vector2i(SIZE, SIZE) / 2, img.get_size() - Vector2i(SIZE, SIZE) / 2)
	return img.get_region(Rect2i(c - Vector2i(SIZE, SIZE) / 2, Vector2i(SIZE, SIZE)))
