extends SceneTree
## 대장을 칠 때 단계 손맛 영상 (소리 포함, 12-23 사용자 "칼 안 박히는 느낌"): 실제 main, 같은 대장을 평소(갑옷) → 휘청 → 기꺾 이어서.
## 대장은 치지 않게 붙들고 (손맛만 보이게), 체력은 틱마다 채운다 (단계·광폭이 끼어들지 않게). 영웅은 곁에 서서 평타·4타.
## 인자: <무대> <영웅> [new|old] — old면 단계 값을 모두 예전(배율 1, 평소 소리)으로 되돌려 같은 장면 (그리기 호출 전/후).
## [tier-movie] 줄: 단계마다 그리기 호출 평균·최대, 맞은 수.
## godot --path . --resolution 405x720 --write-movie <out.avi> --fixed-fps 60 -s res://tools/shots/boss_hit_tier_movie.gd -- noryang_1598 yi_sun_sin new

const INTRO := 330  ## 우두머리 등장 글이 걷힐 때까지 (프레임)
const ARMOR_S := 3.0
const STAGGER_S := 2.0  ## 휘청 1초 × 2 (이어서 다시 엶)
const GROGGY_S := 3.0
const NAMES := ["평소 (갑옷)", "휘청", "기꺾"]

var main: Node
var _label: Label


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[0]) if a.size() > 0 else &"noryang_1598"
	var hero := StringName(a[1]) if a.size() > 1 else &"yi_sun_sin"
	var mode := a[2] if a.size() > 2 else "new"  # new | old | both (지금 → 새로 이어서, 한 영상)
	if mode == "old":
		_neutral()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	GroggyBurstData.get_default().attack = null  # 기꺾 끝 밀쳐내기(불바닥)는 두 칸 모두 뺀다 (같은 조건; 기꺾이 끝난 그 틱에 나가 버려 표시를 지우는 것으로는 못 막았음)
	main = await ShotStage.open(self, stage, hero)
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var empty: Array[StageHazardData] = []
	for h in get_nodes_in_group(StageHazards.GROUP):  # 무대 장치(노량 불바닥·불화살)는 뺀다: 두 칸이 같은 바닥에서
		(h as StageHazards).setup(empty)
	var player := main.get_node("Player") as Player
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	var e := sp.spawn_boss()
	player.health.max = 99999
	player.health.current = 99999
	var far := 150.0 if hero == &"sejong" else (140.0 if hero == &"shin_saimdang" else 30.0)  # 영웅 닿는 거리 안쪽
	var gap := e.body_radius * EnemySprite.look(e) + far
	var hold := func() -> void:
		e.global_position = Vector2(0, -60)
		e.velocity = Vector2.ZERO
		player.global_position = Vector2(0, -60 + gap)
		player.health.current = player.health.max
		e.health.current = int(e.health.max * 0.9)
		if e.attack:
			e.attack.hold(1.0)
		for o in get_nodes_in_group(Enemy.GROUP):  # 졸개는 영상에서 뺀다
			if o != e and o is Enemy and not (o as Enemy).health.is_dead():
				(o as Enemy).queue_free()
	for i in INTRO:
		await process_frame
		hold.call()
	print("[tier-movie] start_frame %d boss %s hero %s tier %d" % [INTRO + 120, e.data.id, hero, BossHitTier.of(e)])
	_caption()
	var plan := [[ARMOR_S, 0, ""], [STAGGER_S, 1, ""], [GROGGY_S, 2, ""]]
	if mode == "both":
		plan = [[2.5, 0, "지금"], [2.0, 1, "지금"], [2.5, 2, "지금"], [2.5, 0, "새로"], [2.0, 1, "새로"], [2.5, 2, "새로"]]
		_keep = _values()
		_neutral()
	for seg: Array in plan:
		var frames := int(float(seg[0]) * 60.0)
		var draws := 0
		var peak := 0
		var hits0 := Feedback.hit_serial
		if String(seg[2]) == "새로" and not _keep.is_empty():
			_restore()
			for i in 40:  # 기꺾이 풀리길 잠깐 기다림 (칸 사이)
				await process_frame
				hold.call()
		_label.text = NAMES[int(seg[1])] if String(seg[2]) == "" else "%s · %s" % [seg[2], NAMES[int(seg[1])]]
		for i in frames:
			if int(seg[1]) == 1 and i % 60 == 0:
				BossBreak.open(e)  # 휘청 (셈 밖)
			elif int(seg[1]) == 2 and i == 0:
				BossPilsalAnswer.break_now(e)  # 기꺾 (답을 풂)
			await process_frame
			hold.call()
			var d := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			draws += d
			peak = maxi(peak, d)
		print("[tier-movie] %s spots %d " % [seg[2], int(e.get_meta(&"boss_hit_spots", 0))])
		print("[tier-movie] %s tier %d draws_avg %.1f draws_max %d hits %d" % [NAMES[int(seg[1])], BossHitTier.of(e), float(draws) / frames, peak, Feedback.hit_serial - hits0])
	quit()


## 단계 이름 (화면 위, 한지빛 작은 글).
func _caption() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	_label = Label.new()
	_label.add_theme_font_override("font", UiStyle.TITLE_FONT)
	_label.add_theme_font_size_override("font_size", 44)
	_label.add_theme_color_override("font_color", Color(0.95, 0.91, 0.82))
	_label.add_theme_color_override("font_outline_color", Color(0.08, 0.07, 0.06))
	_label.add_theme_constant_override("outline_size", 8)
	_label.position = Vector2(24, root.get_visible_rect().size.y * 0.2)  # 초상·체력 줄 아래 (화면 크기 따라)
	layer.add_child(_label)
	root.add_child(layer)


const KEYS := ["body", "extra", "shake_mult", "flinch_mult", "drops_mult", "drops_glance_deg", "drops_size", "drops_speed", "drops_spread",
	"number_scale", "number_alpha", "heavy_trauma", "spot_glow", "drops_origin"]
var _keep := {}


## 지금 값 사본 (both: 예전으로 돌린 뒤 되살리려고).
func _values() -> Dictionary:
	var d := BossHitTier.DATA
	var out := {"big_only": d.body_flash_big_only}
	for r: BossHitTierRow in [d.bounce, d.armor, d.stagger, d.groggy]:
		var row := {}
		for k: String in KEYS:
			row[k] = r.get(k)
		out[r] = row
	return out


func _restore() -> void:
	var d := BossHitTier.DATA
	d.body_flash_big_only = _keep["big_only"]
	for r: BossHitTierRow in [d.bounce, d.armor, d.stagger, d.groggy]:
		for k: String in KEYS:
			r.set(k, _keep[r][k])
	_keep = {}


## old: 네 단계를 예전 손맛으로 (배율 1, 평소 소리, 덧소리 없음, 맞은 데 번쩍 없음, 몸 전체 번쩍은 매 타).
func _neutral() -> void:
	var d := BossHitTier.DATA
	d.body_flash_big_only = false
	for r: BossHitTierRow in [d.bounce, d.armor, d.stagger, d.groggy]:
		r.body = true
		r.extra = [] as Array[StringName]
		r.shake_mult = 1.0
		r.flinch_mult = 1.0
		r.drops_mult = 1.0
		r.drops_glance_deg = 0.0
		r.number_scale = 1.0
		r.number_alpha = 1.0
		r.heavy_trauma = 0.0
		r.drops_size = 1.0
		r.drops_speed = 1.0
		r.drops_spread = -1.0
		r.spot_glow = 0.0
		r.drops_origin = 0.0
