extends SceneTree
## 시안 (게임 코드 안 바꿈): 물결 적이 나타나는 모습 네 가지를 같은 자리에서 찍는다.
##   now: 지금 (영웅에게서 260~420 거리 화면 안에 0.6초 뒤 그냥 생김, 바닥 예고 끔)
##   ga:  화면 밖 가장자리에서 생겨 걸어 들어옴 (표시 없음, 다가오는 게 보임)
##   na:  화면 안, 먹이 번진 자리에서 원혼이 솟아오름 (0.45초 동안 맞지도 치지도 않음, 몸에 붙은 먹 번짐 = 자리 표시)
##   da:  섞기 — 첫 무리(3)는 솟아오름, 이어지는 잡몹(5)은 화면 밖에서 걸어 들어옴
## godot --path <wt> --resolution 720x1280 --fixed-fps 15 -s <이 파일> -- <출력 폴더> <안>

const STEP := 1.0 / 15.0
const RISE := 0.45
const BLOOM := preload("res://assets/vfx/spawn_ink_bloom.png")


class Bloom extends Node2D:  # 솟는 자리 먹 번짐 (몸 밑, 솟는 동안 퍼졌다가 옅어짐)
	var t := 0.0
	var life := RISE + 0.5

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
		if t > life:
			queue_free()

	func _draw() -> void:
		var k := clampf(t / RISE, 0.0, 1.0)
		var a := 0.8 * (1.0 - clampf((t - RISE) / 0.5, 0.0, 1.0))
		var s := 150.0 * (0.4 + 0.6 * k)
		draw_set_transform(Vector2.ZERO, t * 0.5, Vector2(1.0, 0.5))
		draw_texture_rect(BLOOM, Rect2(-s * 0.5, -s * 0.5, s, s), false, Color(0.06, 0.05, 0.07, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


var _n := 0
var _out := ""


func _initialize() -> void:
	_run()


func _snap() -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out + "/f_%03d.png" % _n)
	_n += 1


func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await _snap()
		t += STEP


func _spawn(sp: EnemySpawner, d: EnemyData, at: Vector2) -> Enemy:
	var e := sp.spawn_at(d, at)
	if e:
		e.health.max = 99999
		e.health.current = 99999
	return e


## 솟아오름: 몸을 눌렀다가 펴며 아래에서 올라오고, 그동안 멈춤·맞지 않음.
func _rise(sp: EnemySpawner, d: EnemyData, at: Vector2) -> void:
	var b := Bloom.new()
	b.position = at - sp.global_position
	sp.add_child(b)
	sp.move_child(b, 0)
	var e := _spawn(sp, d, at)
	if e == null:
		return
	e.set_physics_process(false)
	e.modulate = Color(0.2, 0.2, 0.25, 0.0)
	e.scale = Vector2(1.0, 0.3)
	var tw := e.create_tween().set_parallel(true)
	tw.tween_property(e, "modulate", Color.WHITE, RISE).set_ease(Tween.EASE_OUT)
	tw.tween_property(e, "scale", Vector2.ONE, RISE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void: e.set_physics_process(true))


func _edge(center: Vector2, ang: float) -> Vector2:  # 화면(720×1280, 카메라 확대 고려 대략) 바로 밖
	var half := Vector2(420, 700)
	var v := Vector2.from_angle(ang)
	var k := minf(half.x / maxf(absf(v.x), 0.001), half.y / maxf(absf(v.y), 0.001))
	return center + v * k


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	var opt: String = args[1]
	DirAccess.make_dir_recursive_absolute(_out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	player.set_physics_process(false)  # 영웅은 가만히 (나타나는 모습만 본다)
	for n in player.find_children("*", "", true, false):  # 치지도 않음 (싸움에 가려 안 보이지 않게)
		if n is SkillCaster or n is AutoAttack:
			n.set_physics_process(false)
			n.set_process(false)
	for e in root.get_tree().get_nodes_in_group(Enemy.GROUP):
		(e as Node).queue_free()
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var d := load("res://data/enemies/waegun_soldier.tres") as EnemyData
	var c := player.global_position
	await _wait(0.4)
	var near := [Vector2(300, -120), Vector2(-280, -200), Vector2(60, 330), Vector2(-320, 150), Vector2(340, 220), Vector2(-60, -380), Vector2(250, -330), Vector2(-200, 340)]
	match opt:
		"now":
			for i in 8:
				_spawn(sp, d, c + near[i])
				await _wait(0.25)
		"ga":
			for i in 8:
				_spawn(sp, d, _edge(c, near[i].angle()))
				await _wait(0.25)
		"na":
			for i in 8:
				_rise(sp, d, c + near[i])
				await _wait(0.25)
		"da":
			for i in 3:
				_rise(sp, d, c + near[i])
			await _wait(0.6)
			for i in range(3, 8):
				_spawn(sp, d, _edge(c, near[i].angle()))
				await _wait(0.25)
	await _wait(2.0)
	print("[spawn-mock] %s frames %d" % [opt, _n])
	quit()
