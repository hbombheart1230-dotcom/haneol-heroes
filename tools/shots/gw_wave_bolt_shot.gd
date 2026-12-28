extends SceneTree
## 광개토 물결 넘기기 점검 (33, 사용자 "광개토 물결 넘어갈때 이상한 번개 찍혀"): 만주에서 물결의 마지막 적들에게 다 모은 낙뢰를 내고
## 0.4초 뒤 모두 쓰러뜨린다 → 물결 끝 → 패 고르기 → 다음 물결. 2물결 끝에서는 패를 고르자마자 난간으로 내달아 구역을 넘는다.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/gw_wave_bolt_shot.gd -- <출력 폴더> [grown] [press]
##   grown = 낙뢰·벽력돌파 패 모두. press = 구역을 넘기 직전에 새로 누르고 있다 (모으는 채로 넘어감).
## 줄: [bolt] 틀 · 물결 · 단계 · 구역 · 넘기 상태 · 멈춤 · 새 그림 (겹 이름, 영웅에서 본 자리)

const LAYERS := ["_bolts", "_big", "_arcs", "_big_cracks", "_cracks", "_runs", "_live", "_live_top"]
const TAIL := 330  ## 마지막 넘기 뒤 틀

var main: Node
var zh: ZoneHop
var player: Player
var caster: SkillCaster
var sp: EnemySpawner
var out := ""
var f := 0
var seen := {}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := Array(OS.get_cmdline_user_args())
	out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/gw_wave_bolt_%d.cfg" % OS.get_process_id()
	GameTime.film_ms = 1000
	seed(4)
	main = await ShotStage.open(self, &"manchuria_395", &"gwanggaeto")
	zh = main.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is ZoneHop).front()
	player = main.get_node("Player")
	caster = player.get_node("SkillCaster")
	sp = main.get_node("EnemySpawner")
	player.grant_invulnerability(9999.0)
	(player.get_node("AutoAttack") as AutoAttack).set_physics_process(false)
	if a.has("grown"):
		_cards(main.get("build") as RunBuild)
	for i in 200:
		await _tick(false)
	sp.active = true
	var cast_wave := -1
	var kill_at := -1
	var open_for := 0
	var rec := 0
	var landed := -1
	while f < 7000:
		await _tick(rec > 0)
		rec -= 1
		var w := sp.waves
		var foes := get_nodes_in_group(Enemy.GROUP).filter(func(e: Enemy) -> bool: return e.health.is_alive())
		if w and w.phase == WaveRunner.Phase.RUN and cast_wave != w.index:
			if w._queue.is_empty() and sp._warnings == 0 and foes.size() <= 6 and not foes.is_empty():
				cast_wave = w.index
				kill_at = f + 24
				rec = 420
				for i in foes.size():
					(foes[i] as Enemy).global_position = player.global_position + Vector2.from_angle(TAU * i / foes.size() - 1.2) * 170.0
				print("[bolt] CAST f%d wave %d foes %d" % [f, w.index + 1, foes.size()])
				caster.reset_cooldown(SkillCaster.Slot.CHARGE)
				caster.cast(SkillCaster.Slot.CHARGE, 1.0)
			elif f % 30 == 0:
				for e: Enemy in foes.slice(0, maxi(foes.size() - (3 if w._queue.is_empty() else 0), 0)):
					e.health.kill()
		if kill_at > 0 and f >= kill_at:
			for e: Enemy in foes:
				e.health.kill()
			if foes.is_empty():
				kill_at = -1
		if main.seal_choice.is_open():
			open_for += 1
			if open_for == 45:
				open_for = 0
				main.seal_choice.pick(0)
		if zh.state == ZoneHop.State.AWAIT and not main.is_choosing() and not player.is_dashing() and not zh._wants_hop:
			var rail := zh.plan.nearest_exit(player.global_position)
			ShotStage.move_hero(main, rail - zh.plan.zone().exit_dir * 240.0)
			player.request_dash(zh.plan.zone().exit_dir)
			print("[bolt] DASH f%d" % f)
			rec = 420
			if a.has("press"):
				caster.input.press(0, _now(), SkillInput.Source.GESTURE, 0.01)
		if zh.plan.current >= 1 and landed < 0 and zh.state == ZoneHop.State.FIGHT:
			landed = f
			print("[bolt] LANDED f%d" % f)
		if landed > 0 and f > landed + TAIL:
			break
	quit()


func _tick(save: bool) -> void:
	await process_frame
	f += 1
	GameTime.film_ms += 17
	if not save:
		return
	_note()
	if f % 2 == 0:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		img.save_jpg("%s/f_%05d.jpg" % [out, f], 0.85)


## 이 틀에 새로 놓인 번개 그림.
func _note() -> void:
	var s := Feedback.instance.fx.get_node_or_null(NodePath(GwStorm.NAME)) as GwStorm if Feedback.instance and Feedback.instance.fx else null
	var line := ""
	for n: String in (LAYERS if s else []):
		var l := s.get(n) as GwStormLayer
		var from: int = seen.get(n, 0)
		while from != l._next:
			line += " %s%s" % [n, str((l.multimesh.get_instance_transform_2d(from).origin - player.global_position).round())]
			from = (from + 1) % l._end.size()
		seen[n] = l._next
	if line != "" or f % 30 == 0:
		print("[bolt] f%d w%d ph%d z%d hop%d paused %s ts %.2f live %s |%s" % [f, sp.waves.index + 1, sp.waves.phase, zh.plan.current, zh.state, paused, Engine.time_scale,
			(s._bolts._live + s._big._live + s._arcs._live) if s else 0, line])


func _cards(b: RunBuild) -> void:
	for u: UpgradeDef in b.hero.upgrade_pool.upgrades:
		if u and u.mods.any(func(m: Resource) -> bool: return m.target == &"charge" or m.target == &"dash"):
			for i in maxi(u.max_stacks, 1):
				b.apply(u)


func _now() -> float:
	return Time.get_ticks_usec() / 1_000_000.0
