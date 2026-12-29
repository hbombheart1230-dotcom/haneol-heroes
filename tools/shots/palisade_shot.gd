extends SceneTree
## 목책 (PalisadeArt) 세 모습: 진짜 판에서 영웅·졸병 곁에 솟는 중 · 서 있음 · 무너지는 중을 나란히 세우고 찍는다 (12-29 입체감).
## 전/후는 같은 스크립트를 두 판(커밋)에서 돌려 견준다. 솟음은 바닥에서 자라는 네 순간을 따로 찍는다.
## godot --path . --resolution 756x840 -s res://tools/shots/palisade_shot.gd -- <출력 폴더> [무대 영웅 | prop 무대 영웅 소품이름… | ally 장면이름 무대]
## ally = 아군 지원 장면의 목책 (data/stages/setpieces의 이름). prop = 흩뿌린 소품 하나 곁에 영웅을 세워 찍기만 한다 (납작한지 보는 눈금). 결과 줄: PALISADE <이름> 그리기 <n>

const WALL := preload("res://data/enemies/gyeongbok_palisade.tres")
const FOE := preload("res://data/enemies/jurchen_soldier.tres")

var main: Node
var p: Player
var scene: AmbushSceneData  # 놓으면 캐시에서 지워져 바꾼 값이 사라진다


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	for t in TipList.get_default().tips:  # 안내 띠가 가리지 않게
		GameSettings.mark_tip_seen(t.id)
	var props := a.size() > 1 and a[1] == "prop"
	if a.size() > 1 and a[1] == "ally":
		await _ally(out, a[2], a[3])
		quit()
		return
	var k := 2 if props else 1
	var stage := StringName(a[k] if a.size() > k else "gyeongbokgung_1433")
	main = await ShotStage.open(self, stage, StringName(a[k + 1] if a.size() > k + 1 else "yi_sun_sin"))
	p = main.get_node("Player") as Player
	for n in ["AutoAttack", "SkillCaster"]:
		var c := p.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(300)  # 첫 물결 알림이 걷힌 뒤
	if props:
		await _props(out, a.slice(k + 2))
	else:
		await _walls(out, String(stage))
	quit()


func _walls(out: String, stage: String) -> void:
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var arts: Array[PalisadeArt] = []
	for x: float in [-190.0, 0.0, 190.0]:
		var w := sp.spawn_at(WALL, p.global_position + Vector2(x, -170))
		w.set_physics_process(false)
		var life := Lifetime.attach(sp, w, 3.0)
		life.set_physics_process(false)
		var art := PalisadeArt.ensure(w)
		art.set_process(false)
		art._process(1.0)
		arts.append(art)
	var foe := sp.spawn_at(FOE, p.global_position + Vector2(105, 30))
	if foe:
		foe.set_physics_process(false)
	arts[2].life.left = PalisadeArt.SINK_TIME * 0.8
	arts[2]._process(0.0)
	for i in 4:  # 왼쪽 것이 솟는 네 순간
		arts[0]._age = 0.0
		arts[0]._process(PalisadeArt.RISE_TIME * [0.15, 0.5, 0.68, 0.8][i])
		await _frames(4)
		await _save(out, "%s_%d" % [stage, i])


## 아군 지원 장면의 목책: 세워지는 차례 여섯 장, 그다음 영웅이 옆으로 달리는 동안 여섯 장 (화면이 움직여도 바닥에 붙어 있는지).
func _ally(out: String, piece: String, stage: String) -> void:
	if piece == "four_garrisons_pajeo":  # 공사장 구역의 숨는 곳 (목책·재목)
		scene = load("res://data/vfx/ally/setpiece/four_ambush_scene.tres") as AmbushSceneData
		scene.covers = [scene.covers[1]] as Array[AmbushCoverData]
	main = await ShotStage.open(self, StringName(stage), &"sejong")
	p = main.get_node("Player") as Player
	p.health.max = 99999
	p.health.current = 99999
	await _frames(300)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var host := (main.get_node("Arena") as Arena).hazards
	var data := load("res://data/stages/setpieces/%s.tres" % piece) as StageHazardData
	for pass_name: String in ["stand", "run"]:
		for c in get_nodes_in_group(Enemy.GROUP):
			c.queue_free()
		for i in 6:
			var e := sp.spawn_at(FOE, p.global_position + Vector2((i % 3 - 1) * 150.0, -230.0 + (i / 3) * 420.0))
			if e:
				e.speed_mult = 0.0
				if e.attack:
					e.attack.hold(9999.0)
		host.setup([data] as Array[StageHazardData])
		await _frames(4)
		var ev := host.get_child(host.get_child_count() - 1) as BattleEvent
		ev.set_piece = null
		ev.begin_warn()
		print("ALLY %s 예고 %.2f초" % [piece, data.warn_time])
		if pass_name == "run":
			await _frames(int(data.warn_time * 60.0) - 20)
		for i in 5 if pass_name == "stand" else 4:
			for k in 24 if pass_name == "stand" else 8:  # 달리기는 손 입력 대신 자리를 민다 (초당 320px)
				if pass_name == "run":
					p.global_position.x += 320.0 / 60.0
				await process_frame
			await _save(out, "%s_%s_%d" % [piece, pass_name, i])


func _props(out: String, names: PackedStringArray) -> void:
	var arena := main.get_node("Arena") as Arena
	for n in names:
		var found := false
		for it in arena.props.items:
			if it[1] != 2:
				continue
			var tex: Texture2D = arena.props.theme.prop_textures[it[3]]
			if tex.resource_path.get_file().get_basename() == n:
				ShotStage.move_hero(main, it[0] + Vector2(150, 60))
				found = true
				break
		if found:
			await _frames(20)
			await _save(out, "prop_" + n)
		else:
			print("PALISADE %s 이 판에 없음" % n)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(out: String, title: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(title + ".png"))
	print("PALISADE %s 그리기 %d" % [title, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
