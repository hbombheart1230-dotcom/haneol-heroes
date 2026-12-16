class_name FxBalanceRig
extends RefCounted
## 효과 균형 판 촬영 틀 (메인 12-16, 도구만 — 게임은 안 바꿈): 고정 바닥·고정 적 여섯·폰 세로 카메라를 잠그고,
## 한 번의 '판'(pass)마다 게임 시계 SAMPLE초 간격으로 화면을 찍어 <폴더>/f_###.png + times.txt (ms 그리기호출 효과조각수) 를 남긴다.
## 같은 장면을 기술 없이 찍은 판(base)과 낸 판(cast)을 프레임마다 빼서 효과 픽셀을 가른다 (tools/shots/fx_balance_metrics.py).
## 카메라: 흔들림·확대가 화면 전체를 움직이면 빼기가 무너져서, 판 동안 Feedback 카메라 쓰기를 끊고 그리기 직전에 자리·확대를 되돌린다.
## --fixed-fps 60으로 돌린다 (느린 기계에서도 같은 게임 시각).

const SAMPLE := 0.05
## 적 여섯: 영웅 둘레 같은 거리 (판정 안에 들도록), 위(기술 겨눔 쪽)부터 고른 각.
const RING_PX := 160.0
const RING_N := 6
const SOLDIER := "res://data/enemies/waegun_soldier.tres"

var tree: SceneTree
var main: Node
var player: Player
var spawner: EnemySpawner
var cam: Camera2D
var home := Vector2.ZERO
var cam_at := Vector2.ZERO
var cam_zoom := Vector2.ONE
var enemies: Array[Enemy] = []
var _clock := 0.0


func _init(t: SceneTree) -> void:
	tree = t


## 장면 열기: 무대 하나 (모든 칸 같은 바닥), 영웅, HUD 숨김, 적 체력 막대 끔, 무적.
func open(stage: StringName, hero: StringName) -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/fx_balance_none_%d.cfg" % OS.get_process_id()  # 없는 파일: 내 저장이 영웅을 덮지 않게
	main = await ShotStage.open(tree, stage, hero)
	GameSettings.enemy_hp_bars = false
	await wait_frames(200)
	player = main.get_node("Player") as Player
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	for c in spawner.get_children():
		if c is Enemy:
			c.free()
	var hud := main.get_node_or_null("HUD")
	if hud:
		hud.set("visible", false)  # CanvasLayer (시계 글씨가 판마다 달라 빼기에 섞임)
	FxLayer.numbers_hidden = true  # 피해 숫자는 기술 효과가 아님
	player.grant_invulnerability(99999.0)
	home = player.global_position
	cam = player.get_node("Camera2D") as Camera2D
	await wait_frames(30)
	cam_at = cam.get_screen_center_position()
	cam_zoom = cam.zoom
	if Feedback.instance:
		Feedback.instance.camera = null  # 흔들림·튕김 쓰기 끊음
	cam.position_smoothing_enabled = false
	cam.top_level = true
	cam.global_position = cam_at
	RenderingServer.frame_pre_draw.connect(_lock_cam)
	tree.physics_frame.connect(func() -> void: _clock += 1.0 / Engine.physics_ticks_per_second * Engine.time_scale)


func _lock_cam() -> void:
	if cam and is_instance_valid(cam):
		cam.offset = Vector2.ZERO
		cam.zoom = cam_zoom
		cam.global_position = cam_at


## 고정 적 여섯 (없으면 새로, 있으면 제자리·체력·밀림 되돌림). 움직이지도 치지도 않는다. 밀림 0 (빼기에 몸 움직임이 덜 섞이게).
func ring(center: Vector2) -> void:
	enemies = enemies.filter(func(e: Enemy) -> bool: return is_instance_valid(e) and not e.health.is_dead())
	var d := (load(SOLDIER) as EnemyData).duplicate() as EnemyData
	d.knockback_scale = 0.0
	d.move_speed = 0.0
	while enemies.size() < RING_N:
		var e := spawner.spawn_at(d, center)
		if e == null:
			break
		enemies.append(e)
	for i in enemies.size():
		var e := enemies[i]
		e.global_position = center + Vector2.from_angle(-PI * 0.5 + TAU * i / RING_N) * RING_PX
		e.speed_mult = 0.0
		e.knockback = Vector2.ZERO
		e.health.max = 999999
		e.health.current = 999999
		if e.attack:
			e.attack.hold(99999.0)


## 몸 보이기 (영웅 3D 그림 + 모든 적 몸 그림) — 수치용 판은 숨기고(몸 움직임·대기 동작 박자가 효과로 세어지지 않게),
## 판 그림용은 보인다. 적 그림자·예고·효과는 적 노드가 그대로 그린다 (몸 스프라이트만 숨김).
func show_body(on: bool) -> void:
	var v := player.get_node_or_null("PlayerView") as CanvasItem
	if v:
		v.visible = on
	for c in spawner.get_children():
		if c is Enemy and (c as Enemy).sprite:
			(c as Enemy).sprite.visible = on


## 판 하나: start(Callable, 첫 프레임 전에 한 번 부름 — 기술 내기 또는 아무것도)를 부르고 seconds초 동안 찍는다.
## keep(Callable → bool, 매 프레임): 거짓이면 끝까지 기다리지 않고 멈춤 (선택). 반환 = 찍은 장 수.
func record(dir: String, seconds: float, start: Callable) -> int:
	DirAccess.make_dir_recursive_absolute(dir)
	Engine.time_scale = 1.0
	_clock = 0.0
	start.call()
	var shots: Array[Image] = []
	var lines: PackedStringArray = []
	var next := 0.0
	while _clock < seconds:
		await RenderingServer.frame_post_draw
		if _clock + 0.0001 < next:
			continue
		next += SAMPLE
		shots.append(tree.root.get_texture().get_image())
		lines.append("%d %d %d" % [int(round(_clock * 1000.0)),
			int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), particles()])
	for k in shots.size():
		shots[k].save_png("%s/f_%03d.png" % [dir, k])
	var f := FileAccess.open(dir.path_join("times.txt"), FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	Engine.time_scale = 1.0
	return shots.size()


## 지금 살아 있는 효과 조각 수: 이 게임 효과는 입자 노드가 아니라 _draw 조각이라, 효과 층마다 세는 함수를 더한다
## (FxLayer·SkillVfx·VfxDecals·VfxGround·HitImpactLayer·RangedFxLayer·BranchCutLayer) + GPU·CPU 입자 노드 amount.
const PIECE_CLASSES := {&"FxLayer": "count", &"SkillVfx": "count", &"VfxDecals": "count", &"VfxGround": "count",
	&"HitImpactLayer": "active_count", &"RangedFxLayer": "active_count", &"BranchCutLayer": "live_count"}


func particles() -> int:
	var n := 0
	for c in tree.root.find_children("*", "", true, false):
		var sc := c.get_script() as Script
		if sc and PIECE_CLASSES.has(sc.get_global_name()):
			n += int(c.call(PIECE_CLASSES[sc.get_global_name()]))
		elif c is GPUParticles2D and (c as GPUParticles2D).emitting:
			n += (c as GPUParticles2D).amount
		elif c is CPUParticles2D and (c as CPUParticles2D).emitting:
			n += (c as CPUParticles2D).amount
	return n


func wait_frames(n: int) -> void:
	for i in n:
		await tree.process_frame


## 게임 시각으로 기다림 (효과가 다 걷히게).
func settle(seconds: float) -> void:
	Engine.time_scale = 1.0
	var t := _clock
	var cap := int(seconds * 60.0 * 4.0)
	while _clock - t < seconds and cap > 0:
		cap -= 1
		await tree.physics_frame
