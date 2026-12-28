extends SceneTree
## 한산: 순신 기술과 적 바람이 한 화면에 겹친 순간 (12-27 사용자 "순신이랑 적 스킬 색이나 모양이 좀 많이 비슷하던데… 특히 한산").
## 같은 장면을 색 벌마다: now = 지금 게임 (먹잿빛, 12-28 고름) / old = 12-28까지의 옥빛 (now 다음에). 와키와 정예의 치는 순간을 맞추고 그 직전에 순신이 기술을 쓴다.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/hero_foe_mix.gd -- <out> [벌 …]   → <벌>_<장면>_<칸>.jpg
## 벌 대신 전장:영웅[:중장·정예 공격 꼴 번호들, 예 46 = 돌진·찌르기] (예 noryang_1598:yi_sun_sin) 하나 = 그 전장 대장·중장과 그 영웅 (색 벌 없음, 헷갈리는 짝 훑기).

const SAVE := [3, 5, 7, 9, 12, 15, 18, 22, 26]
const LEAD := 0.12  ## 치는 순간 영웅 옆에 뜨는 희끄무레한 초승달은 영웅의 막기 획(GuardStroke)
const SCENES := [
	{"slot": SkillCaster.Slot.COUNTER, "boss": "duel_combo1", "elite": ["waegun_elite", 3], "at": Vector2(120, -110), "by": Vector2(-150, -40), "lead": 0.12},
	{"slot": SkillCaster.Slot.DASH, "boss": "duel_combo2", "elite": ["waegun_elite", 3], "at": Vector2(130, -120), "by": Vector2(-160, -60), "lead": 0.1},
	{"slot": SkillCaster.Slot.CHARGE, "boss": "beat_wind_sweep", "elite": ["waegun_captain", 0], "at": Vector2(150, -230), "by": Vector2(-150, 60), "lead": 0.3},
	{"slot": SkillCaster.Slot.COUNTER, "boss": "read_pull", "elite": ["waegun_elite", 3], "at": Vector2(130, -260), "by": Vector2(-150, -40), "lead": 0.12},
	{"slot": SkillCaster.Slot.DASH, "boss": "chain_cut1", "elite": ["waegun_captain", 0], "at": Vector2(130, -200), "by": Vector2(-150, 40), "lead": 0.1},
	{"slot": SkillCaster.Slot.COUNTER, "boss": "commit_dash", "elite": ["waegun_captain", 0], "at": Vector2(120, -260), "by": Vector2(-150, 40), "lead": 0.12},
	{"slot": SkillCaster.Slot.TAP, "boss": "", "frenzy": true, "save": [2, 5, 9, 15, 22, 30, 38, 46, 54, 62, 70, 78, 86, 94, 102, 110, 118, 126], "elite": ["waegun_elite", 3], "at": Vector2(120, -230), "by": Vector2(-150, -40), "lead": 0.12}]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	FightRng.seed_run(7)
	VfxRng.seed_for_test(7)
	var pair := a[1].split(":") if a.size() > 1 and a[1].contains(":") else PackedStringArray(["hansan_1592", "yi_sun_sin"])
	var main: Node = await ShotStage.open(self, StringName(pair[0]), StringName(pair[1]))
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var hero := main.get_node("Player") as Player
	sp.active = false
	sp.waves.phase = WaveRunner.Phase.BOSS
	hero.get_node("AutoAttack").process_mode = Node.PROCESS_MODE_DISABLED
	hero.grant_invulnerability(99999.0)
	var hud := main.get_node_or_null("HUD") as CanvasLayer
	if hud:
		hud.visible = false
	var spot := ShotStage.dark_spot(main, 600.0)
	if a.size() > 1 and a[1].contains(":"):
		var home := load("res://data/stages/%s.tres" % pair[0]) as StageTheme
		var all := _scenes_of(home, pair[2] if pair.size() > 2 else "")
		for k in all.size():
			await _scene(main, sp, hero, spot, all[k], "%s/%s_%s_%d" % [a[0], pair[0], pair[1], k])
		print("MIX done")
		quit()
		return
	for look in (a.slice(1) if a.size() > 1 else PackedStringArray(["now"])):
		_wear(look)
		for k in SCENES.size():
			await _scene(main, sp, hero, spot, SCENES[k], "%s/%s_%d" % [a[0], look, k])
	print("MIX done")
	quit()


const OLD_RAMP := [Color(0.075, 0.095, 0.11), Color(0.5, 0.61, 0.65), Color(0.5, 0.61, 0.65), Color(0.77, 0.85, 0.88), Color(0.94, 0.97, 0.98), Color.WHITE]


## 색 벌을 입힌다: now = 자료 그대로, old = 12-28까지의 옥빛 (모양·자리·시간은 같다).
func _wear(look: String) -> void:
	if look != "old":
		return
	var fx := load("res://data/vfx/enemy/waki_fx.tres") as EnemyFxSet
	fx.element = load("res://data/vfx/element/waki_wind.tres")
	fx.core_color = Color(0.85, 0.95, 1)
	fx.link_color = Color(fx.core_color, 0.9)
	for v: SkillVfxData in fx.flip_swap.values():
		v.flip_cue = load("res://data/vfx/flipbook/waki_gale_cue.tres")
	EnemyFxSet.stage_now = load("res://data/vfx/element/waki_wind_troop.tres")
	var was := Gradient.new()
	was.offsets = PackedFloat32Array([0, 0.08, 0.35, 0.62, 0.85, 1])
	was.colors = PackedColorArray(OLD_RAMP)
	var img := VfxRamp.atlas().get_image()
	for x in VfxRamp.ATLAS_W:
		for y in 2:
			img.set_pixel(x, 38 + y, was.sample(float(x) / (VfxRamp.ATLAS_W - 1)))
	VfxRamp.atlas().update(img)
	EnemyAttackFx._tinted.clear()
	BossElementFx._marks.clear()
	BossFxFrame.data()._made.clear()
	BossFxFrame.data()._links.clear()


func _scene(main: Node, sp: EnemySpawner, hero: Player, spot: Vector2, s: Dictionary, path: String) -> void:
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	ShotStage.move_hero(main, spot)
	for i in 150:  # 앞 장면의 그림이 다 걷힐 때까지
		paused = false
		await process_frame
	var bd: EnemyData = s.get("bd", load("res://data/enemies/waegun_commander.tres"))
	var boss := sp.spawn_at(bd, spot + (s["at"] as Vector2))
	var foe := sp.spawn_at((s["elite"][0] if s["elite"][0] is EnemyData else load("res://data/enemies/%s.tres" % s["elite"][0])) as EnemyData, spot + (s["by"] as Vector2))
	for e: Enemy in [boss, foe]:
		e.health.max = 999999
		e.health.current = 999999
		e.speed_mult = 0.0
		e.attack.hold(9999.0)
	for i in 50:
		_keep(hero, boss, foe, spot, s)
		await process_frame
	var ba: EnemyAttackData = s["boss"] if s["boss"] is EnemyAttackData else _find(bd, String(s["boss"]))
	if s.get("frenzy", false):  # 광폭: 기운을 두르고 광폭 새 기술
		BossFrenzy.check(boss, 0.01)
		ba = BossFrenzySkill.built(BossFrenzySkill.data_of(boss), boss)
		for i in 90:
			paused = false
			_keep(hero, boss, foe, spot, s)
			await process_frame
	var fa: EnemyAttackData = null
	for x: EnemyAttackData in _all(foe.data):
		if x.kind == int(s["elite"][1]):
			fa = x
			break
	if ba == null or fa == null:
		print("MIX missing ", s)
		return
	_begin(boss, ba, hero)
	var saves: Array = s.get("save", SAVE)
	var begun := false
	var cast := false
	var hit := -1
	for f in 400:
		paused = false
		_keep(hero, boss, foe, spot, s, cast)
		var left := boss.attack.windup_left() if boss.attack.state == EnemyAttack.State.WINDUP else 0.0
		if not begun and left <= fa.windup:
			begun = true
			_begin(foe, fa, hero)
		if begun and foe.attack.state == EnemyAttack.State.WINDUP and left > 0.0:  # 둘이 같은 순간에 친다
			foe.attack._timer = left
			foe.attack.late_hold = 0.0
		if not cast and begun and left <= float(s.get("lead", LEAD)):
			cast = true
			if s["slot"] == SkillCaster.Slot.DASH:  # 적 사이를 뚫고 지나온 길
				hero._dash_start_pos = hero.global_position + Vector2(-60, 190)
				hero._since_dash_start = 0.0
			var sc := hero.get_node("SkillCaster") as SkillCaster
			hero.facing = Vector2(0.2, -1).normalized()
			sc.aim.active = true
			sc.aim.dir = hero.facing
			sc.reset_cooldown(s["slot"])
			if s["slot"] == SkillCaster.Slot.COUNTER:
				sc.open_counter(1.0)
			sc.cast(s["slot"], 1.0)
		if hit < 0 and boss.attack.state != EnemyAttack.State.WINDUP:
			hit = f
			for e: Enemy in [boss, foe]:
				if e == foe or not s.has("save"):  # 이어지는 기술은 끝까지
					e.attack.hold(9999.0)
			print("MIX %s strike %d foe %s" % [path.get_file(), f, foe.attack.state])
		await RenderingServer.frame_post_draw
		if hit >= 0:
			if saves.has(f - hit):
				root.get_texture().get_image().save_jpg("%s_%02d.jpg" % [path, f - hit], 0.92)
			if f - hit > int(saves[-1]):
				return
	print("MIX no strike ", path)


## 그 전장 대장의 기술 셋 (꼴이 다른 것부터) + 중장·정예의 베기나 내려찍기.
static func _scenes_of(home: StageTheme, kinds := "") -> Array:
	var foes: Array = []  # [적, 꼴]
	for w in (home.waves.waves if home.waves else []):
		for e: EnemyData in w.enemies + w.elite_group:
			if e == null or e.attack_fx == null or not e.attack_fx.stage_element or foes.any(func(x: Array) -> bool: return x[0] == e):
				continue
			for y: EnemyAttackData in _all(e):
				if (kinds == "" or kinds.contains(str(y.kind))) and y.kind != EnemyAttackData.Kind.SHOOT and not y.leap and y.radius + y.length > 60.0:
					foes.append([e, y.kind])
					break
	var picks: Array = []
	for strict in [true, false]:
		for x: EnemyAttackData in _all(home.boss):
			var same := picks.any(func(q: EnemyAttackData) -> bool: return q == x or (strict and q.kind == x.kind))
			if picks.size() < 3 and not same and x.kind != EnemyAttackData.Kind.SHOOT and not x.leap and x.radius + x.length > 60.0:
				picks.append(x)
	var out: Array = []
	var slots := [SkillCaster.Slot.COUNTER, SkillCaster.Slot.CHARGE, SkillCaster.Slot.TAP]
	for n in picks.size():
		if not foes.is_empty():
			out.append({"slot": slots[n], "bd": home.boss, "boss": picks[n], "elite": foes[n % foes.size()], "at": Vector2(140, -130), "by": Vector2(-150, -40)})
	print("MIX foes %d boss moves %d" % [foes.size(), picks.size()])
	return out


func _keep(hero: Player, boss: Enemy, foe: Enemy, spot: Vector2, s: Dictionary, free := false) -> void:
	hero.grant_invulnerability(9999.0)
	if free:
		return
	hero.global_position = spot
	boss.global_position = spot + (s["at"] as Vector2)
	foe.global_position = spot + (s["by"] as Vector2)


func _begin(e: Enemy, d: EnemyAttackData, hero: Player) -> void:
	e.attack.hold_left = 0.0
	e.attack.state = EnemyAttack.State.READY
	e.attack.data = d
	print("MIX begin %s %s" % [d.resource_name, e.attack.begin_windup(e.global_position, hero)])
	EnemyActions.on_windup(e)


static func _all(d: EnemyData) -> Array:
	var out: Array = d.patterns.duplicate() if not d.patterns.is_empty() else [d.attack]
	for p in d.phases:
		out.append_array(p.patterns)
	for t in d.traits:
		out.append_array([t.get("habit_near_attack"), t.get("habit_far_attack")])
	if d.boss_feel and d.boss_feel.draw_pool:
		out.append_array(d.boss_feel.draw_pool.skills)
	if d.boss_feel and d.boss_feel.big_beat:
		out.append(d.boss_feel.big_beat.attack)
	return out.filter(func(x: Variant) -> bool: return x is EnemyAttackData)


static func _find(d: EnemyData, id: String) -> EnemyAttackData:
	for x: EnemyAttackData in _all(d):
		var y := x
		for i in 6:  # 이어치기 안쪽까지
			if y and (y.resource_name == id or y.move_name == id):
				return y
			if y and y.commit and y.commit.extra_hit and y.commit.extra_hit.resource_name == id:  # 덧붙는 한 대
				return y.commit.extra_hit
			y = y.follow_up if y else null
	return null
