extends SceneTree
## 중장 효과 '강하게' 그리기 비용 (규칙 12-02: 전후 그리기 호출·도형 수, 메인 12-13).
## 무대에 전장 중장 셋을 세우고 영웅(무적)이 그 가운데 300px 둘레를 천천히 돌게 해 수를 다 쓰게 한 뒤, 10초 동안 프레임마다 잰다.
## 전 = 중장 효과 벌 단계 '지금'(맞는 순간 그대로), 후 = '강하게'(hit_boost). 같은 판, 같은 씨앗.
## godot --path . --resolution 330x587 -s res://tools/perf/mid_fx_cost.gd -- <out(무시)> <hansan|manchuria|chochungdo> <now|strong> [shape]
## 결과 줄: MCOST <무리> <단계> frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n> alive <n>
## alive = 재는 끝에 살아 있는 중장 수 — 지금·강하게 두 판이 다르면 일한 양이 달라 비교가 흐려진다.

const TRIOS := {
	"hansan": ["waegun_elite", "waegun_gunner_captain", "waegun_drummer"],
	"manchuria": ["elite_warrior", "khitan_bow_captain", "khitan_shaman"],
	"chochungdo": ["cc_mantis", "cc_hopper_captain", "cc_beetle_drummer"],
}
const SETS := ["res://data/vfx/enemy/waegun_mid_fx.tres", "res://data/vfx/enemy/north_mid_fx.tres",
	"res://data/vfx/enemy/garden_mid_fx.tres"]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var trio := a[1] if a.size() > 1 else "hansan"
	var grade := a[2] if a.size() > 2 else "strong"
	var by_move := not (a.size() > 3 and a[3] == "shape")  # 넷째 인자 shape = 기술별 그림 끔 (모양별, 12-14 move_tag 전후)
	MoveVfxTable.data().by_move = by_move
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for p: String in SETS:  # 캐시된 벌 하나를 모든 중장이 같이 쓴다
		(load(p) as EnemyFxSet).grade = EnemyFxSet.Grade.NOW if grade == "now" else EnemyFxSet.Grade.STRONG
	seed(5)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.horde_enabled = false
	var centre := player.global_position
	var mids: Array = []
	var i := 0
	for id: String in TRIOS[trio]:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		mids.append(sp.spawn_at(d, centre + Vector2.from_angle(TAU * i / 3.0) * 260.0))
		i += 1
	var rows: Array = []
	for f in 900:
		await RenderingServer.frame_post_draw
		player.global_position = centre + Vector2.from_angle(f / 60.0 * 0.6) * 300.0
		if f < 300:  # 앞 5초는 수가 한 바퀴 돌게 두고, 뒤 10초를 잰다
			continue
		rows.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	var dsum := 0.0
	var psum := 0.0
	var dm := 0
	var pm := 0
	for r in rows:
		dsum += r[0]
		psum += r[1]
		dm = maxi(dm, r[0])
		pm = maxi(pm, r[1])
	var n := maxi(rows.size(), 1)
	var alive := mids.filter(func(m) -> bool: return is_instance_valid(m) and m.health and not m.health.is_dead()).size()
	print("MCOST %s %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f prims_max %d alive %d%s" % [trio, grade, rows.size(), dsum / n, dm, psum / n, pm, alive, "" if by_move else " shape"])
	quit()
