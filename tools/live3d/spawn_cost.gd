extends SceneTree
## 3D 적 첫 등장 비용 나눠 재기 (CPU): 모델 읽기·인스턴스 · 동작 묶음 만들기 · 트리 만들기 · 적 붙이기 전체(첫·둘째).
## godot --headless --path . -s res://tools/live3d/spawn_cost.gd -- <적 id> [--warm]
## 졸병 하나를 먼저 띄워 공용 비용을 뺀다. --warm: 판 시작처럼 EnemySprite3D.warm을 먼저 부르고 모델 읽기가 끝난 뒤 잰다.
## --no-rig: warm 뒤 첫 그리기 예열(warm_rigs) 없이. --off: 구운 그림.
## --parts: warm 뒤 첫 붙이기를 조각으로 (모델·리그 setup·한 칸 프레임·재질·구운 시트).
## 결과 줄: SPAWN <적> load=… inst=… lib=… tree=… attach1=… attach2=… (ms)

const Lib := preload("res://scripts/art/live3d/live3d_library.gd")
const TreeBuilder := preload("res://scripts/art/live3d/live3d_tree.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var e: EnemyData = load("res://data/enemies/%s.tres" % a[0])
	var warm := a.has("--warm")
	ProjectSettings.set_setting("hh/art/live3d", not a.has("--off"))  # --off: 구운 그림으로 (견줌)
	if warm:
		EnemySprite3D.warm([e])
		if not a.has("--no-rig"):
			EnemySprite3D.warm_rigs(root)  # 판 시작 첫 그리기 예열 (--no-rig: 끄고 견줌)
		for i in 120:  # 뒤에서 읽기가 끝나게
			await process_frame
	var out := {}
	if not warm:
		var d := EnemySprite3D.live_data(e)
		var t := Time.get_ticks_usec()
		var ps := load(d.model_path) as PackedScene
		out["load"] = _ms(t)
		t = Time.get_ticks_usec()
		var m := ps.instantiate()
		out["inst"] = _ms(t)
		t = Time.get_ticks_usec()
		var lib := Lib.get_or_build(d, m, EnemySprite3D.durations(e.sprite_sheet, d))
		out["lib"] = _ms(t)
		t = Time.get_ticks_usec()
		var tr := TreeBuilder.build(m, d, lib)
		out["tree"] = _ms(t)
		m.free()
		Lib._cache.clear()
		Lib._partial.clear()
	e.sprite_sheet.shared_sprite_frames()  # 게임은 판 시작에 SheetPreload가 시트를 읽어 둔다
	var grunt: Enemy = ENEMY_SCENE.instantiate()  # 판처럼 졸병이 먼저 나와 공용 비용(장면·스크립트·셰이더)을 치른 뒤
	grunt.data = load("res://data/enemies/yodong_soldier.tres")
	root.add_child(grunt)
	for i in 5:
		await process_frame
	var d0 := EnemySprite3D.live_data(e)
	out["lib_ready"] = Lib.has_built(d0) if d0 else false
	if a.has("--parts"):  # attach_data 안을 나눠 (warm 뒤 첫 번)
		var d1 := EnemySprite3D.live_data(e)
		var t1 := Time.get_ticks_usec()
		var rs := load(EnemySprite3D.RIG_SCRIPT) as GDScript
		var model: Node3D = rs.call("load_model", d1.model_path)
		out["p_model"] = _ms(t1)
		t1 = Time.get_ticks_usec()
		var rig: Node = rs.new()
		root.add_child(rig)
		rig.setup(d1, EnemySprite3D.durations(e.sprite_sheet, d1), model)
		out["p_setup"] = _ms(t1)
		t1 = Time.get_ticks_usec()
		var sf := EnemySprite3D.PV3D.single_frames(e.sprite_sheet, rig.texture())
		out["p_frames"] = _ms(t1)
		t1 = Time.get_ticks_usec()
		var mat := EnemySprite3D.material_for(e, d1, null)
		out["p_mat"] = _ms(t1)
		t1 = Time.get_ticks_usec()
		var sheet_frames := e.sprite_sheet.shared_sprite_frames()
		out["p_sheet"] = _ms(t1)
		rig.queue_free()
	for k in ["attach1", "attach2"]:
		var t := Time.get_ticks_usec()
		var en: Enemy = ENEMY_SCENE.instantiate()
		en.data = e
		root.add_child(en)
		await process_frame  # 그 프레임 안 일(_ready·첫 갱신)까지
		out[k] = _ms(t)
		en.queue_free()
	print("SPAWN %s warm=%s %s" % [a[0], warm, JSON.stringify(out)])
	quit()


func _ms(t: int) -> float:
	return snappedf((Time.get_ticks_usec() - t) / 1000.0, 0.01)
