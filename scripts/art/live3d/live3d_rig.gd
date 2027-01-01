extends Node
## 실시간 3D 영웅 한 명 (시험): 자기 SubViewport(투명 배경, 굽기와 같은 직교 카메라)에 모델을 그리고
## 그 화면 텍스처를 2D 스프라이트가 쓴다. 방향은 8칸 없이 바라보는 쪽으로 돌고, 동작은 AnimationTree로 섞는다.
## 3D를 끈 엔진에서는 불러오지 않는다 (PlayerView3D가 경로로만 불러온다).

const Library := preload("res://scripts/art/live3d/live3d_library.gd")
const BodyBend := preload("res://scripts/art/live3d/live3d_body_bend.gd")
const HeadSteady := preload("res://scripts/art/live3d/live3d_head_steady.gd")
const TreeBuilder := preload("res://scripts/art/live3d/live3d_tree.gd")

var data: Live3DHeroData
var _cam: Camera3D
var viewport: SubViewport
var pivot: Node3D
var tree: AnimationTree
var _yaw: float = 0.0
var _body: String = ""
var _upper: String = ""
var _body_in: String = ""  # 지금 나무 입력 (같은 동작이 이어지면 쌍둥이와 번갈아)
var _upper_in: String = ""
var _blends: Dictionary = {}  # 동작마다 섞어 드는 초 (clip "blend", 없으면 data.blend_time)
var _upper_w: float = 0.0
## 마지막 요청 (테스트·확인용): 몸 재생 속도, 마지막 seek 시각(-1 = 없음).
var _speed: float = 1.0
var _seek: float = -1.0
## 맞는 몸 (12-23): 온몸 기울기 (화면 쪽 × 라디안, 발 축), 뒤로 재주넘은 각·축 높이, 윗몸·무릎 굽히기 (처음 쓸 때 붙임).
var _tilt := Vector2.ZERO
var _flip := 0.0
var _waist := 0.9
## 뒤로 넘어진 정도 (set_fall): 각(라디안, 0 = 섬, PI/2 = 등이 땅에), 등 두께(m), 튄 높이(m), 옆으로 구른 각.
var _fall := Vector4.ZERO
var _slide := 0.0  # 보는 쪽 앞뒤로 밀린 거리(m), 넘어짐 자세일 때만
var _bend: Node
var _held := 0.0  # 지금 동작을 이어 온 초 (set_facing이 센다)
var _head: Node  # 머리 잡기 (data.head_keep < 1)
var _spine := -1  # 돌릴 척추가 있나 (-1 = 아직 안 봄)


## 모델 장면을 읽어 만든다. 못 읽거나(깨진 파일) 3D 노드가 아니면 null (부르는 쪽이 구운 그림으로 남는다, Codex fc6f2286).
static func load_model(path: String) -> Node3D:
	var ps := load(path) as PackedScene if ResourceLoader.exists(path) else null
	var n: Node = ps.instantiate() if ps and ps.can_instantiate() else null
	if n is Node3D:
		return n
	if n:
		n.free()
	return null


## durations: 동작 키 → 초 (구운 시트와 같은 길이). own_world = false면 부모 세계를 같이 쓴다 (성능 비교용).
## model: 미리 load_model로 만든 모델 (비면 여기서 읽는다).
func setup(d: Live3DHeroData, durations: Dictionary, model: Node3D = null) -> void:
	data = d
	viewport = SubViewport.new()
	viewport.size = Vector2i.ONE * roundi(d.frame * d.render_scale * d.room)
	viewport.transparent_bg = true
	viewport.own_world_3d = true  # 인스턴스마다 자기 세계 (다른 영웅·적 모델이 비치지 않게)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var world := Node3D.new()
	viewport.add_child(world)
	_add_camera(world, d)
	_add_lights(world, d.light)
	pivot = Node3D.new()
	world.add_child(pivot)
	if model == null:
		model = (load(d.model_path) as PackedScene).instantiate()
	pivot.add_child(model)
	Live3DAttach.apply(model, d)  # 뼈에 붙이는 그림 판 (소다 등 배 조각, 12-20)
	Live3DStateLook.apply(model, d)  # 상태별 몸 재질 (얼음 거인·불타는 배, 12-20)
	if not d.rigid.is_empty():  # 무기 손뼈 고정 (시험: 굽기 도구 것을 그대로, 실제 전환 땐 가져오기 단계로)
		load("res://tools/bake/rigid_weapon.gd").apply(model, d.rigid)
	var ap := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var lib := Library.get_or_build(d, model, durations)
	if ap:
		ap.active = false
	tree = TreeBuilder.build(model, d, lib)
	if d.head_keep < 1.0:
		_head = HeadSteady.attach(model.find_children("*", "Skeleton3D", true, false)[0], d)
	for c in d.clips:
		if c.has("blend"):
			_blends[String(c["key"])] = float(c["blend"])
	play_body("idle", true, 0.0, 1.0)


## 화면 칸과 카메라 폭을 같은 배율로 넓힌다: 그림 크기·가운데는 그대로, 칸 밖으로 나가던 몸(누운 몸)이 보인다.
## 늘 넓은 칸(data.room)보다 좁아지지 않는다.
func widen(k: float) -> void:
	k = maxf(k, data.room)
	var px := Vector2i.ONE * roundi(data.frame * data.render_scale * k)
	if viewport.size != px:
		viewport.size = px
		FrameLogTally.view()
	_cam.size = data.ortho_size * k


## 보는 자리를 위로 (원래 칸 높이의 절반 = 1). 칸 크기는 그대로 (FlyCell).
func raise(k: float) -> void:
	_cam.v_offset = k * data.ortho_size * 0.5


## 지금 동작으로 섞여 드는 데 걸리는 초 (0 = 바로 바뀜).
func blend_sec() -> float:
	return (tree.tree_root.get_node("body") as AnimationNodeTransition).xfade_time


func texture() -> Texture2D:
	return viewport.get_texture()


## 3D 세계 자리 → 이 화면(SubViewport) 픽셀 (BladeTrailFx).
func screen_px(p: Vector3) -> Vector2:
	return _cam.unproject_position(p)


func _add_camera(world: Node3D, d: Live3DHeroData) -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = d.ortho_size * d.room
	cam.transform = Transform3D(Basis.looking_at(d.cam_target - d.cam_pos, Vector3.UP), d.cam_pos)
	world.add_child(cam)
	cam.current = true
	_cam = cam


## 굽기(bake_sprites.gd _setup)와 같은 조명. 그림자는 끈다 (발밑 먹 그림자는 2D가 그린다).
func _add_lights(world: Node3D, light: Dictionary) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(float(light.get("key_pitch", -50.0)), float(light.get("key_yaw", -30.0)), 0)
	sun.light_energy = float(light.get("key", 1.2))
	sun.light_color = Color(light.get("key_color", "#ffffff"))
	world.add_child(sun)
	if float(light.get("rim", 0.0)) > 0.0:
		var rim := DirectionalLight3D.new()
		rim.rotation_degrees = Vector3(-25, 160, 0)
		rim.light_energy = float(light["rim"])
		rim.light_color = Color(light.get("rim_color", "#cfe0ff"))
		world.add_child(rim)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.88, 0.85)
	env.environment.ambient_light_energy = float(light.get("ambient", 0.6))
	world.add_child(env)


## 화면 방향(2D, y 아래) → 모델 회전. 굽기의 방향 d와 같은 식, 칸 없이 turn_speed로 따라간다.
func set_facing(v: Vector2, delta: float) -> void:
	_held += delta
	if v.length_squared() < 0.0001:
		return
	_yaw = rotate_toward(_yaw, target_yaw(v), data.turn_speed * delta)
	_place()


## 몸통 놓기: 기울기(발 축) × 보는 쪽 × 재주넘기(허리 축). 둘 다 0이면 보는 쪽만 (예전 그대로).
func _place() -> void:
	if _fall != Vector4.ZERO:
		pivot.transform = fall_pose(_yaw, _fall)
		pivot.position += Basis(Vector3.UP, _yaw) * Vector3(0.0, 0.0, _slide)
		return
	if _flip == 0.0 and _tilt == Vector2.ZERO:
		pivot.transform = Transform3D(Basis(Vector3.UP, _yaw), Vector3.ZERO)
		return
	var b := Basis(Vector3.UP, _yaw)
	var a := _tilt.length()
	if a > 0.0:
		b = Basis(Vector3.UP.cross(Vector3(_tilt.x, 0.0, _tilt.y) / a).normalized(), a) * b
	var f := Basis(Vector3.RIGHT, _flip)
	var w := Vector3.UP * _waist
	pivot.transform = Transform3D(b * f, b * (w - f * w))


## 뒤로 넘어짐: 발뒤꿈치를 축으로 등 쪽으로 눕고, 등이 땅에 닿게 등 두께만큼 띄운다. roll = 누운 채 옆으로 구름. 모두 0이면 끔.
func set_fall(angle: float, back: float, bounce: float = 0.0, roll: float = 0.0, slide: float = 0.0) -> void:
	_fall = Vector4(angle, back, bounce, roll)
	_slide = slide
	_place()


## 순수: 넘어진 몸의 자리. 모델은 +Z를 본다 → X축 둘레 음의 각이 뒤로 눕기 (머리는 -Z, 배는 위).
static func fall_pose(yaw: float, f: Vector4) -> Transform3D:
	var lie := Basis(Vector3.RIGHT, -f.x)
	var down := sin(clampf(f.x, 0.0, PI * 0.5))
	var roll := Basis(Vector3.BACK, f.w)  # 누운 몸의 긴 축은 땅의 Z
	return Transform3D(Basis(Vector3.UP, yaw) * roll * lie, Vector3.UP * (f.y * down + f.z))


## 뒤로 재주넘기 (라디안, 허리 높이 waist m를 축으로). 0 = 끔.
func set_flip(angle: float, waist: float) -> void:
	_flip = angle
	_waist = waist
	_place()


## 온몸을 화면의 tilt 쪽으로 기운다 (길이 = 라디안, 발은 제자리) + 윗몸 돌리기·허리 접기·무릎 꺾기 (라디안) + 팔다리 펴기 0~1.
func set_body(tilt: Vector2, twist: float, bend: float, knee: float, spread: float = 0.0) -> void:
	if tilt != _tilt:
		_tilt = tilt
		_place()
	if _bend == null and ((twist == 0.0 and bend == 0.0 and knee == 0.0 and spread == 0.0) or not _attach_bend()):
		return
	_bend.set_bend(twist, bend, knee, spread)


## 뼈 굽히기를 처음 쓸 때 붙인다. 뼈대가 없으면 false.
func _attach_bend() -> bool:
	var model := pivot.get_child(0) as Node3D
	for f in model.find_children("*", "Skeleton3D", true, false):
		_bend = BodyBend.attach(model, f)
		return true
	return false


## 척추 뼈로 윗몸을 기울일 수 있는 몸인가 (맞은 적장, EnemyHitLean).
func can_lean() -> bool:
	if _spine < 0:
		_spine = 0
		for f in pivot.find_children("*", "Skeleton3D", true, false):
			_spine = int(BodyBend.has_spine(f))
			break
	return _spine == 1


## 맞은 적장의 윗몸: 화면의 v 쪽(길이 = 라디안)으로 척추·머리가 넘어가고 어깨가 그쪽으로 돈다, dip = 앞으로 숙임. 0이면 끈다.
func set_lean(v: Vector2, dip: float, twist_share: float, head_share: float, body_share: float = 0.0) -> void:
	var t := v * body_share  # 온몸은 발을 축으로
	if t != _tilt:
		_tilt = t
		_place()
	var a := v.length()
	if _bend == null and ((a == 0.0 and dip == 0.0) or not _attach_bend()):
		return
	var to := Vector3.ZERO
	var twist := 0.0
	if a > 0.0:
		to = Basis(Vector3.UP, -_yaw) * (Vector3(v.x, 0.0, v.y) / a)
		twist = a * twist_share * sin(angle_difference(_yaw, target_yaw(v)))
	_bend.set_lean(Vector3.UP.cross(to) * a, twist, dip, head_share)


## 배를 부풀린다 (0 = 끔, BodyBend._swell).
func set_belly(k: float) -> void:
	if _bend == null and (k == 0.0 or not _attach_bend()):
		return
	_bend.set_belly(k)


## 지금 보는 쪽에서 화면의 v 쪽으로 도는 방향 (+1/-1, 같은 줄이면 0).
func turn_toward(v: Vector2) -> float:
	var a := angle_difference(_yaw, target_yaw(v))
	return signf(a) if absf(a) > 0.05 and absf(a) < PI - 0.05 else 0.0


## 숨김 (판 시작 예열 뒤 우두머리마다 하나 대기, Live3DWarmRig): 화면 그리기·동작 트리·처리를 모두 끈다 (평소 프레임 비용 0).
## 동작 트리는 active 그대로 둔다 (끄면 트랙 캐시를 비워 등장 프레임에 다시 만든다, 독립 검토) — 처리 끔으로 멈춘다.
func park() -> void:
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	process_mode = Node.PROCESS_MODE_DISABLED


## 숨김을 풀고 처음 자세로 (등장 때 그대로 쓴다: 만드는 일 0).
func unpark() -> void:
	process_mode = Node.PROCESS_MODE_INHERIT
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_yaw = 0.0
	pivot.rotation.y = 0.0
	play_body("idle", true, 0.0, 1.0)


## 쓰러진 적의 리그를 다시 쓰려고 숨긴다 (Live3DWarmRig.give_back, S20 12-15 같은 정예 거듭 등장 멈칫):
## 쓰러진 몸을 넓힌 화면·윗몸 겹치기를 처음대로 돌리고 park. 자세·방향은 꺼낼 때 unpark가 처음으로.
func reset_for_reuse() -> void:
	if not is_equal_approx(_cam.size, data.ortho_size * data.room):
		widen(1.0)
	raise(0.0)
	_upper = ""
	_upper_w = 0.0
	tree.set("parameters/layer/blend_amount", 0.0)
	set_lean(Vector2.ZERO, 0.0, 0.0, 0.0)
	set_fall(0.0, 0.0)
	set_belly(0.0)
	set_body(Vector2.ZERO, 0.0, 0.0, 0.0)
	park()


func parked() -> bool:
	return process_mode == Node.PROCESS_MODE_DISABLED and viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED


static func target_yaw(v: Vector2) -> float:
	return atan2(v.x, v.y)


func has_anim(anim: String) -> bool:
	return tree.tree_root.has_node("body_" + anim)


## 몸 동작: 바뀌거나 restart면 섞어서 seek초(없으면 처음)부터, 그대로면 seek >= 0일 때만 그 시각으로.
## speed 0 = 멈춤 (역경직·착지 멈칫·충전 자세).
## enter > 0이면 그 초에 걸쳐 앞 자세에서 섞는다 (부르는 쪽이 그동안 speed 1을 준다, LiveAttackMotion.enter). 앞 자세가 그만큼 이어진 때만:
## 이어 쏘기 사이에 한 틀 스친 서기에서는 섞지 않는다. 음수 = 바로.
func play_body(anim: String, restart: bool, seek: float, speed: float, enter: float = 0.0) -> void:
	if not has_anim(anim):
		anim = "idle"
	if anim != _body or restart:
		# 멈춘 채(speed 0) 바꾸면 섞기 시간도 멈춰 앞 동작에 갇힌다 → 그때는 바로 바꾼다
		(tree.tree_root.get_node("body") as AnimationNodeTransition).xfade_time = 0.0 if speed <= 0.0 or enter < 0.0 or _held < enter else enter if enter > 0.0 else float(_blends.get(anim, data.blend_time))
		_body_in = _next_in("body", anim, _body_in)
		tree.set("parameters/body/transition_request", _body_in)
		_body = anim
		_held = 0.0
		if _head:
			_head.follow(anim, speed <= 0.0)
		seek = maxf(seek, 0.0)  # 입력을 되돌리지 않으므로 시작 시각을 늘 준다
	if seek >= 0.0:
		tree.set(TreeBuilder.seek_param("body", _body_in), seek)
		_seek = seek
	_speed = speed
	tree.set("parameters/body_ts/scale", speed)


## 윗몸 겹치기: on이면 윗몸 뼈만 anim을 따른다 (달리며 공격). 무게는 upper_blend_time에 걸쳐 바뀐다.
func set_upper(anim: String, restart: bool, on: bool, speed: float, delta: float, from: float = 0.0) -> void:
	if on and has_anim(anim) and (anim != _upper or restart):
		_upper_in = _next_in("upper", anim, _upper_in)
		tree.set("parameters/upper/transition_request", _upper_in)
		tree.set(TreeBuilder.seek_param("upper", _upper_in), from)
		_upper = anim
	if _head:
		_head.follow(_upper if on else _body)
	var step := delta / maxf(data.upper_blend_time, 0.001)
	_upper_w = move_toward(_upper_w, 1.0 if on else 0.0, step)
	tree.set("parameters/layer/blend_amount", _upper_w)
	tree.set("parameters/upper_ts/scale", speed)


## 틀 입력: 같은 동작이 또 오면 쌍둥이(clip "again")로 번갈아 가서 앞 자세에서 섞인다.
func _next_in(branch: String, anim: String, now: String) -> String:
	return anim + TreeBuilder.AGAIN if now == anim and tree.tree_root.has_node("%s_%s%s" % [branch, anim, TreeBuilder.AGAIN]) else anim


## 섞여 나가는 동작을 한 자리에 붙든다 (놔두면 섞이는 동안 앞으로 돌아간다: 내려앉는 몸이 다시 솟음).
func pin_body(anim: String, at: float) -> void:
	if anim != _body and has_anim(anim):
		tree.set(TreeBuilder.seek_param("body", anim), at)


func body_anim() -> String:
	return _body


func body_speed() -> float:
	return _speed


func last_seek() -> float:
	return _seek


func upper_weight() -> float:
	return _upper_w
