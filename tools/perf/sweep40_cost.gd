extends SceneTree
## 전체 훑기 최적화 (40)로 덜어 낸 셈의 값: 덜어 낸 일을 그대로 되풀이해 한 번에 몇 µs인지 잰다 (그리기 없음, headless 가능).
## 돌리기: godot --headless --path . -s res://tools/perf/sweep40_cost.gd   (클라우드: gdunit.yml scripts=res://tools/perf/sweep40_cost.gd)
## 줄: [sweep40] <이름> <몇 µs/ms>. PC 값이라 폰 값이 아니다 (S20은 대략 몇 배 느리다 — 견주기는 비율로).

const STAGES := ["hansan_1592", "manchuria_395", "chochungdo2_garden", "mukpodo_garden"]


func _initialize() -> void:
	_run()


func _us(n: int, f: Callable) -> float:
	var best := INF
	for round in 5:
		var t := Time.get_ticks_usec()
		for i in n:
			f.call()
		best = minf(best, float(Time.get_ticks_usec() - t) / n)
	return best


func _run() -> void:
	for id: String in STAGES:
		_sheets(id)
	print("[sweep40] synth sounds per scene %.1f ms" % (_us(1, func() -> void:
		for k: StringName in SfxSynth.DURATIONS:
			SfxSynth.make(k)) / 1000.0))
	FxWarmup._lazy = PackedStringArray()
	var t := Time.get_ticks_usec()
	FxWarmup.lazy_paths()
	t = Time.get_ticks_usec()
	FxWarmup._lazy = PackedStringArray()
	FxWarmup.lazy_paths()
	print("[sweep40] lazy_paths second run %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	var ball := (load("res://data/enemies/look/musket_ball.tres") as ShotLookData).duplicate() as ShotLookData
	print("[sweep40] musket ball paint %.2f ms" % (_us(1, func() -> void: ball._paint()) / 1000.0))
	GameSettings.settings_path = OS.get_user_data_dir() + "/sweep40_%d.cfg" % OS.get_process_id()
	GameSettings.save_settings()
	print("[sweep40] save_settings (boss card end) %.2f ms" % (_us(3, func() -> void: GameSettings.save_settings()) / 1000.0))
	SafeConfig.remove_all(GameSettings.settings_path)
	_tells()
	_copies()
	await _fight()
	quit()


## 예고 채움: 그릴 때마다 하던 삼각분할, 충격파 고리 다시 만들기.
func _tells() -> void:
	var cone := TelegraphPaint._cone_pts(220.0, 0.7, TelegraphStyleData.default().seg_px)
	print("[sweep40] cone fill triangulation, %d points: %.0f us each draw (two per tell)" % [cone.size(), _us(50, func() -> void: Geometry2D.triangulate_polygon(cone))])
	var s := TelegraphStyleData.default()
	var old := _us(10, func() -> void:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		for r1: float in [380.0, 260.0]:
			TelegraphRing._annulus(pts, cols, uvs, idx, 140.0, r1, 380.0, maxi(32, int(TAU * 380.0 * 0.8 / s.seg_px)), Color.WHITE, Vector2(s.ring_wobble, s.ring_feather), 1.0))
	TelegraphRing._fill_mesh(140.0, 380.0, s, 0.1, 1.0)
	var now := _us(10, func() -> void: TelegraphRing._fill_mesh(140.0, 380.0, s, 0.5, 1.0))
	print("[sweep40] ring fill old %.0f us, new %.0f us each draw" % [old, now])


## 정예 하나가 나올 때 만들고 버리던 난이도 사본.
func _copies() -> void:
	var curve := DifficultyCurve.new()
	for id: String in ["myeongnyang_kurushima", "waegun_commander"]:
		var path := "res://data/enemies/%s.tres" % id
		if ResourceLoader.exists(path):
			var d := load(path) as EnemyData
			print("[sweep40] thrown-away copy of %s: %.2f ms" % [id, _us(5, func() -> void: curve.scaled(d, 1)) / 1000.0])


func _sheets(id: String) -> void:
	SheetPreload.stage(load("res://data/stages/%s.tres" % id))
	var sum := 0.0
	var top := 0.0
	for s: SpriteSheetSet in SheetPreload._live:
		var t := Time.get_ticks_usec()
		s.build_sprite_frames()
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		sum += ms
		top = maxf(top, ms)
	print("[sweep40] sprite frames %s: %d sheets, %.1f ms in all, worst sheet %.1f ms" % [id, SheetPreload._live.size(), sum, top])


## 적 24마리 곁에서: 쉬는 동안 버려지던 대상 고르기, 안 찍을 맞은 글.
func _fight() -> void:
	for hero: StringName in [&"yi_sun_sin", &"sejong"]:
		var main := await ShotStage.open(self, &"hansan_1592", hero)
		var p := main.get_node("Player") as Player
		var sp := main.get_node("EnemySpawner") as EnemySpawner
		sp.max_alive = 999
		var d := load("res://data/enemies/waegun_soldier.tres") as EnemyData
		for i in 24:
			sp.spawn_at(d, p.global_position + Vector2.from_angle(TAU * i / 24.0) * (120.0 + 6.0 * i))
		for i in 40:
			await physics_frame
		var a := p.get_node("AutoAttack") as AutoAttack
		var list := a.enemies()
		print("[sweep40] aim pick %s, %d foes: %.0f us each step while cooling down" % [hero, list.size(), _us(50, func() -> void: RangedAim.target(a, list))])
		if hero == &"yi_sun_sin" and not list.is_empty():
			var e := list[0] as Enemy
			print("[sweep40] unused hit log text: %.1f us each hit" % _us(200, func() -> void:
				var _s := "%s affect=%s type=%s amount=%d incrementer=%d multiplier=%0.4f applied=%d current=%d" \
					% [e, Health.Affect.find_key(0), HealthActionType.Enum.find_key(0), 12, 0, 1.0, 12, 50]))
			var board := main.get_node_or_null("HeroOcclusion") as HeroOcclusion
			if board:
				print("[sweep40] tier and size per foe with no giant: %.0f us each frame" % _us(50, func() -> void:
					for n in list:
						var z := board._threat(n as Enemy)
						z = HeroOcclusion.is_giant(n as Enemy, board.data) or z))
		main.queue_free()
		for i in 5:
			await process_frame
