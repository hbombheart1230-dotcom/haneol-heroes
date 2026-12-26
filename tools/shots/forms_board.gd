extends SceneTree
## 변형 점검판 (32, 12-26): 네 영웅의 완성과 변형을 모두 같은 조건으로 — 한산 바닥, 졸병 열넷 + 대장 하나, 같은 카메라, 두 줄 다 채움.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/forms_board.gd -- <out> <영웅+영웅|all> <bare+full+forms>
## 장면마다 새로 띄운다 (앞 장면의 장판·벌레가 남지 않게). 파일: <영웅>_<칸>_<full|sweep|focus>.jpg (치는 순간 앞뒤 여섯 틀), _all.jpg (0.1초마다), _hit.jpg (가장 세게 칠 때 맞은 적에 점), .txt

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const SLOTS := {&"tap": SkillCaster.Slot.TAP, &"dash": SkillCaster.Slot.DASH, &"charge": SkillCaster.Slot.CHARGE, &"counter": SkillCaster.Slot.COUNTER}
const LEN := {&"tap": 270, &"dash": 210, &"charge": 330, &"counter": 330}
const LEAD := 12  ## 쓰기 전 틀
const SIZE := 480
const TALL := 600


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 3 and a[3] == "one":
		_one(a[0], StringName(a[1]), StringName(a[2]), a[4], a.size() > 5)
	else:
		_all(a)


func _all(a: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(a[0])
	for hero: String in (HEROES if a[1] == "all" else Array(a[1].split("+"))):
		var h: HeroData = load("res://data/heroes/%s.tres" % hero)
		for slot: StringName in SLOTS:
			var want := Array(a[2].split("+"))
			if want.any(func(w: String) -> bool: return SLOTS.has(StringName(w))) and not String(slot) in want:
				continue
			var ids: Array[String] = []
			for id: String in ["bare", "full"]:
				if id in a[2].split("+"):
					ids.append(id)
			if "forms" in a[2].split("+"):
				for side: StringName in [&"sweep", &"focus"]:
					for u in h.major_pool.upgrades:
						if u.get("form_of") == slot and u.get("side") == side and (want.all(func(w: String) -> bool: return w in ["bare", "full", "forms", "few"] or SLOTS.has(StringName(w))) or String(u.id) in want):
							ids.append(String(u.id))
			for id in ids:
				var said: Array = []
				var code := OS.execute(OS.get_executable_path(), ["--path", ".", "--rendering-driver", "opengl3", "--resolution", "720x1280", "--fixed-fps", "60", "-s", "res://tools/shots/forms_board.gd", "--", a[0], hero, slot, "one", id] + (["few"] if "few" in a[2].split("+") else []), said, true)
				var bad := "\n".join(said).split("\n")
				print("[판] %s %s %s 끝 %d %s" % [hero, slot, id, code, " / ".join(Array(bad).filter(func(l: String) -> bool: return l.contains("SCRIPT ERROR") or l.begins_with("[한 장]")).slice(0, 4))])
	quit()


func _one(out: String, hero: StringName, slot: StringName, id: String, few := false) -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/forms_board_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	seed(7)
	var main: Node = await ShotStage.open(self, &"hansan_1592", hero)
	for x in main.find_children("*", "Node", true, false):
		if x is StageHazards or x is AllyShow or x is BattleEvent:
			x.process_mode = Node.PROCESS_MODE_DISABLED
			if x is AllyShow:
				(x as CanvasItem).visible = false
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	(player.get_node("AutoAttack") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	main.get_node("TouchController").process_mode = Node.PROCESS_MODE_DISABLED
	spawner.max_alive = 99
	spawner.waves.phase = WaveRunner.Phase.BOSS
	var b: RunBuild = main.build
	for row in ([&"wide", &"many"] if id != "bare" else []):  # 두 줄 다 채움 (완성이 저절로)
		var c := b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == slot)[0] as UpgradeDef
		for i in SkillRows.full():
			b.apply(c)
	var side := id if id in ["bare", "full"] else "form"
	for u in b.hero.major_pool.upgrades:
		if String(u.id) == id:
			side = String(u.get("side"))
			b.apply(u)
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 260)
	ShotStage.move_hero(main, spot)
	FxLayer.numbers_hidden = true
	var boss := spawner.spawn_at(load("res://data/enemies/boss_general.tres"), spot + Vector2(0, -190))
	var chop: EnemyAttackData = boss.attack.patterns[0] if boss.attack and not boss.attack.patterns.is_empty() else boss.data.attack
	var foes: Array[Enemy] = [boss]
	for i in (4 if few else 14):  # few: 그림이 떼에 가려지지 않게 넷만
		foes.append(spawner.spawn_at(load("res://data/enemies/waegun_soldier.tres"), spot + Vector2.from_angle(i * 2.4 + 0.9) * lerpf(105.0, 330.0, sqrt(i / 13.0))))
	for e in foes:
		e.speed_mult = 0.0
		e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999
	for i in 30:
		await process_frame
	boss.attack = EnemyAttack.new(chop, 0.0)  # 대장의 예고 하나: 기술과 함께 떠서 가려지나 본다
	boss.attack.set_patterns([chop])
	VfxRng.seed_for_test(5)
	seed(5)
	player.facing = Vector2.UP
	caster.aim.active = slot == &"charge"
	caster.aim.dir = Vector2.UP
	if slot == &"dash":
		ShotStage.move_hero(main, spot - Vector2(player.dash_distance * 0.5, 0))
	var mid := spot + Vector2(0, -80)
	var shots: Array[Image] = []
	var lost: Array[int] = []
	var hits: Array = []
	var was: Array = foes.map(func(e: Enemy) -> int: return e.health.current)
	var cast_f := LEAD
	for f in LEAD + int(LEN[slot]):
		if f == LEAD:
			caster.reset_cooldown(SLOTS[slot])
			if slot == &"dash":
				player.request_dash(Vector2.RIGHT)
				cast_f = -1
			else:
				if slot == &"counter":
					caster.open_counter(1.0)
				caster.cast(SLOTS[slot], 1.0 if slot == &"charge" else 0.0)
		if cast_f < 0 and not player.is_dashing():  # 내닫기가 끝나자마자
			cast_f = f
			caster.cast(SLOTS[slot])
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var k := img.get_width() / root.get_visible_rect().size.x
		var to := root.get_canvas_transform()
		var w := img.get_width()
		var tall := w * TALL / SIZE
		var top := clampi(int((to * mid).y * k) - tall / 2, 0, img.get_height() - tall)
		img = img.get_region(Rect2i(0, top, w, tall))
		img.resize(SIZE, TALL, Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGB8)
		shots.append(img)
		var sum := 0
		for i in foes.size():
			var e := foes[i]
			if not is_instance_valid(e):
				continue
			var now := e.health.current
			if now < was[i]:
				sum += was[i] - now
				var at := (to * e.global_position * k - Vector2(0, top)) * SIZE / float(w)
				hits.append([f, i, int(at.x), int(at.y), was[i] - now])
			was[i] = now
		lost.append(sum)
	_save(out, "%s_%s_%s%s" % [hero, slot, side, "_few" if few else ""], shots, lost, hits, cast_f)
	quit()


func _save(out: String, tag: String, shots: Array[Image], lost: Array[int], hits: Array, cast_f: int) -> void:
	var first := cast_f
	for f in lost.size():
		if lost[f] > 0 and f >= LEAD:
			first = f
			break
	var peak := first
	var best := -1
	for f in range(first, lost.size()):
		var n := 0
		for g in range(f, mini(f + 6, lost.size())):
			n += lost[g]
		if n > best:
			best = n
			peak = f
	var at: Array = [peak - 6, peak + 1, peak + 7, peak + 15, peak + 26, peak + 45]
	if peak - first > 20:  # 첫 타와 가장 센 때가 따로인 기술: 둘 다
		at = [first + 2, (first + peak) / 2, peak - 6, peak + 2, peak + 10, peak + 28]
	at = at.map(func(f: int) -> int: return clampi(f, 0, shots.size() - 1))
	var strip := Image.create(SIZE * 6, TALL, false, Image.FORMAT_RGB8)
	for i in 6:
		strip.blit_rect(shots[at[i]], Rect2i(0, 0, SIZE, TALL), Vector2i(SIZE * i, 0))
	strip.save_jpg("%s/%s.jpg" % [out, tag], 0.88)
	var cells := range(maxi(cast_f - 6, 0), shots.size(), 6)
	var small := 240
	var high := 300
	var grid := Image.create(small * 10, high * ceili(cells.size() / 10.0), false, Image.FORMAT_RGB8)
	for i in cells.size():
		var s := shots[cells[i]].duplicate() as Image
		s.resize(small, high, Image.INTERPOLATE_BILINEAR)
		grid.blit_rect(s, Rect2i(0, 0, small, high), Vector2i(small * (i % 10), high * (i / 10)))
	grid.save_jpg("%s/%s_all.jpg" % [out, tag], 0.82)
	var fast := Image.create(small * 10, high * 3, false, Image.FORMAT_RGB8)  # 몸짓과 획이 함께인가: 쓴 뒤 0.03초마다
	for i in 30:
		var s := shots[mini(cast_f - 2 + i * 2, shots.size() - 1)].duplicate() as Image
		s.resize(small, high, Image.INTERPOLATE_BILINEAR)
		fast.blit_rect(s, Rect2i(0, 0, small, high), Vector2i(small * (i % 10), high * (i / 10)))
	fast.save_jpg("%s/%s_fast.jpg" % [out, tag], 0.85)
	var near := Image.create(384 * 5, TALL * 384 / SIZE * 4, false, Image.FORMAT_RGB8)  # 가장 셀 때 앞뒤 0.033초마다 (크게)
	for i in 20:
		var s := shots[clampi(peak - 10 + i * 2, 0, shots.size() - 1)].duplicate() as Image
		s.resize(384, 480, Image.INTERPOLATE_BILINEAR)
		near.blit_rect(s, Rect2i(0, 0, 384, 480), Vector2i(384 * (i % 5), 480 * (i / 5)))
	near.save_jpg("%s/%s_peak.jpg" % [out, tag], 0.88)
	var mark := shots[mini(peak + 2, shots.size() - 1)].duplicate() as Image
	for h: Array in hits:
		if absi(h[0] - peak) <= 8:
			mark.fill_rect(Rect2i(h[2] - 6, h[3] - 6, 12, 12), Color.BLACK)
			mark.fill_rect(Rect2i(h[2] - 4, h[3] - 4, 8, 8), Color.CYAN)
	mark.save_jpg("%s/%s_hit.jpg" % [out, tag], 0.9)
	var ms := func(f: int) -> int: return roundi((f - cast_f) * 1000.0 / 60.0)
	var line := "%s|틀 %s|첫 타 %d|가장 셀 때 %d|대장 %d|졸병 %d|맞은 적 %d" % [tag, ",".join(at.map(func(f: int) -> String: return str(ms.call(f)))), ms.call(first), ms.call(peak),
		hits.reduce(func(n: int, h: Array) -> int: return n + (h[4] if h[1] == 0 else 0), 0), hits.reduce(func(n: int, h: Array) -> int: return n + (h[4] if h[1] > 0 else 0), 0), hits.map(func(h: Array) -> int: return h[1]).reduce(func(m: Dictionary, i: int) -> Dictionary: m[i] = 1; return m, {}).size()]
	print("[한 장] " + line)
	var fl := FileAccess.open("%s/%s.txt" % [out, tag], FileAccess.WRITE)
	fl.store_string(line + "\n")
	for h: Array in hits:
		fl.store_line("%d %d %d" % [ms.call(h[0]), h[1], h[4]])
	fl.close()
