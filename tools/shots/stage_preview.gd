extends SceneTree
## 2·3장 미리보기 (사용자 확인용, 2026-12-04): 전장 하나를 실제 main 장면으로 열어
## 전경 → 졸병 무리 싸움 → 중간 우두머리 한 수 → 우두머리 등장·한 기술을 느린 배율로 칸마다 찍는다 (times.txt = 게임 시각 ms).
## 구간 시작은 godot.log에 "[preview] seg <이름> <ms>", 적 예고 시작은 "[preview] windup <이름> <ms>".
## 영웅은 죽지 않고 (무적·체력 채움) 졸병·우두머리 구간에서 평타를 친다. 강화 고르기 창은 막는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/stage_preview.gd -- <전장 id> <영웅 id> <출력 폴더> [배율=0.06]

const SEG_VIEW := 1.5
const SEG_GRUNTS := 3.0
const SEG_MID := 5.0
const SEG_BOSS := 6.5
const TAP_EVERY := 0.15

var _main: Node
var _player: Player
var _sp: EnemySpawner
var _caster: SkillCaster
var _out := ""
var _i := 0
var _t := 0.0
var _winding := {}
var _times: FileAccess


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[0])
	_out = a[2]
	var scale := float(a[3]) if a.size() > 3 else 0.06
	DirAccess.make_dir_recursive_absolute(_out)
	_times = FileAccess.open(_out + "/times.txt", FileAccess.WRITE)  # 칸마다 바로 적는다 (시간 상한에 끊겨도 영상이 되게)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_preview_%d.cfg" % OS.get_process_id()
	seed(7)
	ShotStage.skip_menus(stage, StringName(a[1]))
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var st := load("res://data/stages/%s.tres" % stage) as StageTheme
	var stages: Array[StageTheme] = []
	stages.assign(_main.get("stages"))
	if HeroRoute.index_of(stages, stage) < 0:  # 2·3장은 아직 무대 목록에 없다
		stages.append(st)
		_main.set("stages", stages)
	root.add_child(_main)
	for k in 10:
		await process_frame
	print("[preview] stage=", _main.call("run_stage_id"))
	_sp = _main.get_node("EnemySpawner") as EnemySpawner
	_sp.active = false
	_player = _main.get_node("Player") as Player
	_player.grant_invulnerability(99999.0)
	_caster = _player.get_node("SkillCaster") as SkillCaster
	if _main.progress and _main.progress.config:  # 강화 고르기 창이 끼지 않게 (이 판 사본만)
		var cfg := _main.progress.config.duplicate() as RunConfig
		cfg.levels = null
		cfg.xp_base = 1000000000
		_main.progress.config = cfg
	GameTime.set_base(scale)  # 멈춤(히트스톱)이 끝나도 이 배율로 돌아온다
	Engine.time_scale = scale

	_seg("view")
	await _record(SEG_VIEW, false)

	_seg("grunts")
	var grunts := st.waves.waves[0].enemies if st.waves and st.waves.waves.size() > 0 else st.spawn_table
	for k in 12:
		var at := _player.global_position + Vector2.from_angle(TAU * k / 12.0 - PI / 2.0) * (280.0 + 60.0 * (k % 2))
		_sp.spawn_at(grunts[k % grunts.size()], at)
	await _record(SEG_GRUNTS, true)

	_seg("mid")
	_clear()
	var mid := _mid_of(st)
	if mid:
		var m := _sp.spawn_at(mid, _player.global_position + Vector2(40.0, -300.0))
		m.target = _player
		_watch(m, "mid")
	for k in 4:
		_sp.spawn_at(grunts[k % grunts.size()], _player.global_position + Vector2.from_angle(PI * 0.25 + k * PI * 0.5) * 360.0)
	await _record(SEG_MID, false)

	_seg("boss")
	_clear()
	_sp.waves.phase = WaveRunner.Phase.BOSS
	_sp.active = true
	var b := _sp.spawn_boss()
	if b:
		b.global_position = _player.global_position + Vector2(0.0, -320.0)
		_watch(b, "boss")
	await _record(SEG_BOSS, true)

	GameTime.set_base(1.0)
	Engine.time_scale = 1.0
	_times.close()
	print("[preview] frames %d game_ms %d mid %s boss %s" % [_i, roundi(_t * 1000.0), str(mid.resource_path if mid else "-"),
		str(st.boss.resource_path if st.boss else "-")])
	quit()


func _seg(name: String) -> void:
	print("[preview] seg %s %d" % [name, roundi(_t * 1000.0)])


## secs 게임 초를 칸마다 저장. tap이면 평타를 친다.
func _record(secs: float, tap: bool) -> void:
	var end := _t + secs
	var next_tap := _t
	while _t < end:
		if tap and _t >= next_tap:
			next_tap += TAP_EVERY
			_caster.combo_tap()
		_player.health.current = _player.health.max
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [_out, _i])
		_times.store_line("%d" % roundi(_t * 1000.0))
		_times.flush()
		_i += 1
		_check_windups()
		await process_frame
		_t += root.get_process_delta_time()


func _watch(e: Enemy, name: String) -> void:
	_winding[name] = [e, false]


func _check_windups() -> void:
	for name: String in _winding:
		var row: Array = _winding[name]
		var e: Enemy = row[0] if is_instance_valid(row[0]) else null
		var busy := e != null and e.attack != null and e.attack.state == EnemyAttack.State.WINDUP
		if busy and not row[1]:
			print("[preview] windup %s %d" % [name, roundi(_t * 1000.0)])
		row[1] = busy


func _clear() -> void:
	for n in get_nodes_in_group("enemies"):
		(n as Node).queue_free()
	_winding.clear()


## 중간 우두머리: 3물결 정예 묶음의 첫 번째, 없으면 전장 정예.
func _mid_of(st: StageTheme) -> EnemyData:
	if st.waves:
		for w in st.waves.waves:
			if w.elite_group.size() > 0:
				return w.elite_group[0]
	return st.elite
