extends SceneTree
## 조사용: 경복궁 우두머리 장면에서 HUD _draw의 부분별 시간. hud.draw 신호 안에서 각 부분을 한 번 더 그려 잰다.

const PARTS := ["badge", "pips", "skill_btn", "status", "boss_bar", "wave_track"]
var _hud: Node
var _sum := {}
var _n := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	for i in 10:
		await process_frame
	GameSettings.settings_path = "user://bench_scene_settings.cfg"
	var main: Node = await ShotStage.open(self, &"gyeongbokgung_1433", &"sejong")
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for i in 60:
		await process_frame
	sp.active = true
	sp.waves.phase = WaveRunner.Phase.BOSS
	var boss := sp.spawn_boss()
	boss.global_position = player.global_position + Vector2(0, -260)
	_hud = _find_hud(root)
	_hud.draw.connect(_parts)
	for f in 600:
		await process_frame
		if f % 3 == 0:
			boss.health.fill()
			boss.health.damage(1 + f % 50)
	for k in PARTS:
		print("[hud] %-10s %6.0f us/draw" % [k, _sum.get(k, 0) / float(maxi(_n, 1))])
	print("[hud] draws=%d frames=600" % _n)
	quit()


func _find_hud(n: Node) -> Node:
	if n.get_script() and String(n.get_script().resource_path).ends_with("ui/hud.gd"):
		return n
	for c in n.get_children():
		var h := _find_hud(c)
		if h:
			return h
	return null


func _parts() -> void:
	var h: Variant = _hud
	_n += 1
	var t := Time.get_ticks_usec()
	h.badge.draw(h, h.state.kills)
	t = _lap("badge", t)
	h._draw_dash_pips()
	t = _lap("pips", t)
	SkillButtonDrawer.draw(h, h.controller, h.get_theme_default_font())
	t = _lap("skill_btn", t)
	h._draw_status()
	t = _lap("status", t)
	h._draw_boss_bar()
	t = _lap("boss_bar", t)
	h._draw_wave_track()
	_lap("wave_track", t)


func _lap(k: String, t: int) -> int:
	var now := Time.get_ticks_usec()
	_sum[k] = _sum.get(k, 0) + now - t
	return now
