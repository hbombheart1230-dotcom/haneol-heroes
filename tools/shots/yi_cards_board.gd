extends SceneTree
## 순신 패를 켠 모습 (패 v4): 한 기술을 패 없이 / 넓게 3장 / 많이 3장 / 변형 둘로 같은 자리·같은 씨에서 차례로 쓰고, 정한 틀마다 한 장씩.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/yi_cards_board.gd -- <out 폴더> <tap+dash+charge+counter> [plain]
## <기술>_<패>_<틀>.png. plain = 패 없는 모습만 (예전 판 견줌). 줄: SJCARD <기술> <패> 잃은 체력, 맞은 적

const CARDS := {"tap": ["", "haeryong_wide*3", "haeryong_deep*3", "major_whirl", "sign_storm"], "dash": ["", "pado_long*3", "pado_more*3", "major_trail", "major_tide"],
	"charge": ["", "haeil_big*3", "haeil_more*3", "major_lance", "major_triple"], "counter": ["", "counter_power*3", "counter_more*3", "major_follow", "major_radial"]}
const TIDE := "res://data/upgrades/synergies/yi_sun_sin_tide_form.tres"
const AT := {"tap": [14, 50, 85, 120, 165], "dash": [24, 42, 60, 80, 120], "charge": [150, 186, 194, 202, 214], "counter": [20, 40, 75, 130, 190]}
const SLOT := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "counter": SkillCaster.Slot.COUNTER}
const STAGE := 2


func _initialize() -> void:
	_run()


func _card(id: String) -> UpgradeDef:
	for f in ["", "_major"]:
		for u: UpgradeDef in (load("res://data/upgrades/yi_sun_sin%s.tres" % f) as UpgradePool).upgrades:
			if String(u.id) == id:
				return u
	return null


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/yicard_%d.cfg" % OS.get_process_id()
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	seed(3)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	var caster := player.get_node("SkillCaster") as SkillCaster
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.max_alive = 999
	spawner.waves.phase = WaveRunner.Phase.BOSS
	(player.get_node("AutoAttack") as AutoAttack).set_physics_process(false)
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	for slot: String in a[1].split("+"):
		for set_v: String in CARDS[slot].slice(0, 1 if a.size() > 2 else 9):
			ShotStage.move_hero(main, spot)
			player.facing = Vector2.UP
			var foes: Array[Enemy] = []
			for i in 14:
				var r: float = [70.0, 120.0, 170.0, 215.0, 265.0][i % 5]
				var d := load("res://data/enemies/waegun_soldier.tres").duplicate() as EnemyData
				d.xp = 0
				var e := spawner.spawn_at(d, spot + Vector2(0, -150) + Vector2.RIGHT.rotated(TAU * i / 14.0 + 0.2) * r)
				e.target = null
				if slot != "counter":
					e.attack = null
				e.health.max = 9999999
				e.health.current = 9999999
				foes.append(e)
			for i in 50:
				await process_frame
			var sk := caster.def_of(SLOT[slot])
			var keep := {}
			if set_v != "":
				var part := set_v.split("*")
				for n in int(part[1]) if part.size() > 1 else 1:
					for m: StatMod in _card(part[0]).mods:
						for prop: StringName in [m.property, m.scale_with]:
							if prop != &"" and not keep.has(prop):
								keep[prop] = sk.get(prop)
						var old: Variant = sk.get(m.property)
						sk.set(m.property, m.apply_to(old))
						if m.scale_with != &"":
							sk.set(m.scale_with, StatMod.scaled(sk.get(m.scale_with), float(old), float(sk.get(m.property))))
			if set_v == "major_tide":
				SynergyState.active.append(load(TIDE) as SynergyDef)
			var lv := 0
			while GrowthStep.stage(lv) < STAGE and lv < 30:
				lv += 1
			sk.vfx_level = lv
			VfxRng.seed_for_test(9)
			seed(9)
			caster.reset_cooldown(SLOT[slot])
			if slot == "counter":
				caster.on_evade()
			caster.cast(SLOT[slot], 1.0)
			if slot == "counter":  # 느려짐과 멈춤은 걸어오는 적이라야 보인다
				for e in foes:
					e.target = player
			var want: Array = AT[slot]
			for f in int(want[-1]) + 1:
				for e in foes:
					if is_instance_valid(e) and e.attack:
						e.attack.hold_left = 1.0
				await RenderingServer.frame_post_draw
				if want.has(f):
					root.get_texture().get_image().save_png("%s/%s_%s_%03d.png" % [a[0], slot, set_v.replace("*3", "") if set_v != "" else "plain", f])
			var lost := 0
			var hit := 0
			for e in foes:
				if is_instance_valid(e):
					lost += e.health.max - e.health.current
					hit += int(e.health.current < e.health.max)
			print("YICARD %s %s lost %d hit %d/14" % [slot, set_v if set_v != "" else "plain", lost, hit])
			if set_v == "major_tide":
				SynergyState.active.clear()
			for prop in keep:
				sk.set(prop, keep[prop])
			for e in spawner.get_children():
				if e is Enemy:
					e.queue_free()
			for i in 170:
				await process_frame
	quit()
