extends SceneTree
## 반격 신호 전후 판 (사용자 12-16 '추천' 가: 가운데 아이콘·외침·막대를 빼고 오른쪽 아래 기술 단추로).
## 한산 무대, 영웅 둘레에 적 6(멈춤), 위로 내닫아 피한 뒤 반격 시간이 열린 채로 TIMES초마다 화면 전체를 찍는다.
## 단추 모드(설정 '기술 단추' 켬)와 손 모드(끔, 기본) 둘 다. 반격을 누르지 않고 시간이 흘러가게 둔다.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/counter_prompt_board.gd -- <out 폴더> <tag>
## 결과: <out>/<tag>_<btn|hand>_<n>.png, 줄: CPDRAW <tag> <btn|hand> open_avg <n> closed_avg <n>

const TIMES := [0.05, 0.4, 0.8]
const COST_FRAMES := 50

var main: Node
var player: Player
var caster: SkillCaster
var tc: TouchController


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://counter_prompt_board"
	var tag: String = a[1] if a.size() > 1 else "now"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	main = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 200:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	caster = player.get_node("SkillCaster") as SkillCaster
	tc = main.get_node("TouchController") as TouchController
	player.grant_invulnerability(9999.0)
	spawner.active = false
	var st: StageTheme = load("res://data/stages/hansan_1592.tres")
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for i in 6:
		var e := spawner.spawn_at(d, player.global_position + Vector2.from_angle(TAU * i / 6.0 + 0.3) * 230.0)
		if e:
			e.speed_mult = 0.0
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	for mode in ["hand", "btn"]:
		tc.skill_button_enabled = mode == "btn"
		await _case(tag, mode, out)
	quit()


func _case(tag: String, mode: String, out: String) -> void:
	for i in 60:
		await process_frame
	var closed := 0.0
	for i in COST_FRAMES:  # 반격 시간이 닫힌 같은 장면 (비교 바탕)
		await RenderingServer.frame_post_draw
		closed += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	player.request_dash(Vector2.UP)
	for i in 14:
		await process_frame
	player.register_evade()
	caster.on_evade()
	var shot := 0
	var opened := 0.0
	var n := 0
	var f := 0
	while caster.counter_time_left() > 0.0 and (n < COST_FRAMES or shot < TIMES.size()):
		await RenderingServer.frame_post_draw
		if n < COST_FRAMES:
			opened += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			n += 1
		if shot < TIMES.size() and f >= int(round(float(TIMES[shot]) * 60.0)):
			root.get_texture().get_image().save_png("%s/%s_%s_%d.png" % [out, tag, mode, shot])
			shot += 1
		f += 1
	print("CPDRAW %s %s open_avg %.1f closed_avg %.1f" % [tag, mode, opened / maxf(n, 1.0), closed / COST_FRAMES])
