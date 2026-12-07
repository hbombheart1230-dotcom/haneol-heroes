extends SceneTree
## 명량 적 다양화 그림 비용 (규칙 12-02 그리기 호출 전후, 적 다양화 4묶음 12-08): 명량에 적을 두고 한 동작 동안 프레임마다 잰다.
## kind: skull(해골 자객 둘 표창 부채) · dark(검은 자객 둘 그림자 걸음+찌르기) · mirror(그림자 중간 하나, 영웅이 돌며 평타 신호).
## mode new = 지금 자료, old = 예전 (졸병 찌르기 / 사본 없음) — 같은 판에서 자료만 바꿔 전후 비교.
## godot --path . --resolution 720x1280 -s res://tools/perf/myeong_variety_cost.gd -- <out(무시)> <skull|dark|mirror> <new|old>
## 결과 줄: MYCOST <kind> <mode> frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n>

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const DATA := {
	"skull": "res://data/enemies/myeong_skull_ninja.tres",
	"dark": "res://data/enemies/myeong_dark_ninja.tres",
	"mirror": "res://data/enemies/myeong_shadow.tres",
}


func _initialize() -> void:
	_run()


func _data(kind: String, mode: String) -> EnemyData:
	var d := (load(DATA[kind]) as EnemyData).duplicate() as EnemyData
	if mode == "old":
		if kind == "mirror":
			d.mirror_copy = null
		else:
			d.attack = SOLDIER.attack
			d.preferred_range = 0.0
	return d


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var kind := a[1] if a.size() > 1 else "skull"
	var mode := a[2] if a.size() > 2 else "new"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"myeongnyang_1597", &"yi_sun_sin")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	player.global_position = Vector2(120, 200)
	var n := 1 if kind == "mirror" else 2
	var es: Array[Enemy] = []
	for i in n:
		var e: Enemy = ENEMY_SCENE.instantiate()
		e.data = _data(kind, mode)
		sp.get_parent().add_child(e)
		e.global_position = Vector2(-60 + 200 * i, 20)
		e.target = player
		es.append(e)
	for i in 30:
		await process_frame
	var rows: Array = []
	if kind == "mirror":  # 영웅이 원을 돌며 0.25초마다 평타 신호 (사본이 걷기·평타를 늦게 되풀이)
		var aa := player.get_node_or_null("AutoAttack") as AutoAttack
		for f in 150:
			await RenderingServer.frame_post_draw
			var ang := f * 0.04
			player.global_position = Vector2(120, 200) + Vector2(cos(ang), sin(ang)) * 120.0
			if aa and f % 15 == 0:
				aa.melee_swung.emit(Vector2.from_angle(ang), 1)
			rows.append(_info())
	else:
		for e in es:
			e.attack.state = EnemyAttack.State.READY
			e.attack.begin_windup(e.global_position, player)
			EnemyActions.on_windup(e)
		for f in 150:  # 예고 + 날아감·이어치기까지 (2.5초)
			await RenderingServer.frame_post_draw
			player.global_position = Vector2(120, 200)
			rows.append(_info())
	var d := 0.0
	var p := 0.0
	var dm := 0
	var pm := 0
	for r in rows:
		d += r[0]
		p += r[1]
		dm = maxi(dm, r[0])
		pm = maxi(pm, r[1])
	var c := maxi(rows.size(), 1)
	print("MYCOST %s %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f prims_max %d" % [kind, mode, rows.size(), d / c, dm, p / c, pm])
	quit()


func _info() -> Array:
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
