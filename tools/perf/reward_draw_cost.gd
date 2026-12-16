extends SceneTree
## 갈래 간판 6장 그리기 호출 전후 (규칙 12-02 '화려해지는 그림은 전후 호출 수', 메인 12-16): 영웅 무대에서 적 무리 가운데
## 같은 기술을 간판 끔(값 0)과 켬(패 값)으로 번갈아 내고, 낸 뒤 프레임마다 그리기 호출을 잰다. 렌더러가 있어야 함 (headless면 0).
## godot --path . --resolution 720x1280 -s res://tools/perf/reward_draw_cost.gd -- <영웅> [적수=16 반복=3]
## 결과 줄: REWARDCOST <카드> <off|on> base <n> draws_avg <n> draws_max <n>

const ENEMIES := ["res://data/enemies/waegun_soldier.tres", "res://data/enemies/waegun_gunner.tres"]
const WINDOW := 150  # 낸 뒤 물리 프레임 (떠도는 별 4초·벌 수명 일부까지)
## 영웅: 무대, [카드, 칸, 속성, 켠 값, (재는 프레임 — 없으면 WINDOW; 스물여덟 자는 고리 3.2초가 끝난 뒤라 길게)]
const CARDS := {
	"gwanggaeto": [&"manchuria_395", [
		[&"path_bolts", SkillCaster.Slot.DASH, &"path_bolts", 5],
		[&"earth_split", SkillCaster.Slot.TAP, &"split_lines", 4]]],
	"sejong": [&"gyeongbokgung_1433", [
		[&"orbit_stars", SkillCaster.Slot.DASH, &"orbit_stars", 3],
		[&"glyph_burst", SkillCaster.Slot.TAP, &"burst_glyphs", 28, 300]]],
	"shin_saimdang": [&"chochungdo", [
		[&"ink_splash", SkillCaster.Slot.DASH, &"splash_drops", 4],
		[&"flower_bees", SkillCaster.Slot.COUNTER, &"flower_bees", 4]]],
}

var main: Node
var caster: SkillCaster
var spawner: EnemySpawner


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var hero := args[0] if args.size() > 0 else "gwanggaeto"
	var count := int(args[1]) if args.size() > 1 else 16
	var reps := int(args[2]) if args.size() > 2 else 3
	var stage: StringName = CARDS[hero][0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/reward_cost_settings.cfg"
	GameSettings.hero_stages = {}
	ShotStage.skip_menus(stage, StringName(hero))
	GameSettings.save_settings(GameSettings.settings_path)
	main = await ShotStage.open(self, stage, StringName(hero))
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	caster = player.get_node("SkillCaster") as SkillCaster
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	spawner.max_alive = 999
	spawner.waves.phase = WaveRunner.Phase.BOSS
	await _physics(180)
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	for card in CARDS[hero][1]:
		var s: Object = caster.def_of(card[1])
		for r in reps:
			for mode in ["off", "on"]:
				s.set(card[2], card[3] if mode == "on" else 0)
				ShotStage.move_hero(main, spot)
				_crowd(spot, count)
				await _physics(48)
				var base := _draws()
				caster.reset_cooldown(card[1])
				caster.cast(card[1], 1.0)
				var win: int = card[4] if card.size() > 4 else WINDOW
				var d := 0
				var dmax := 0
				for f in win:
					await physics_frame
					var n := _draws()
					d += n
					dmax = maxi(dmax, n)
				print("REWARDCOST %s %s base %d draws_avg %.1f draws_max %d" % [card[0], mode, base, float(d) / win, dmax])
				GameTime.reset()
				for c in spawner.get_children():
					if c is Enemy:
						c.queue_free()
				await _physics(120)
		s.set(card[2], 0)
	quit()


func _draws() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _crowd(spot: Vector2, count: int) -> void:
	for i in count:
		var d := load(ENEMIES[i % ENEMIES.size()]).duplicate() as EnemyData
		d.xp = 0  # 경지 오름 창이 끼지 않게
		var e := spawner.spawn_at(d, spot + Vector2.RIGHT.rotated(TAU * i / float(count)) * (110.0 + (i % 4) * 55.0))
		e.target = null
		e.attack = null
		e.health.max = 999999
		e.health.current = 999999


func _physics(n: int) -> void:
	for i in n:
		await physics_frame
