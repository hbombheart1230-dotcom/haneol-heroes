class_name Whiteout
extends SlipField
## 디버프 BLIND 앞이 좁아지는 눈보라 (모용희 광폭 "눈보라 장막" 27): 화면 가장자리부터 하얘지고 영웅 둘레만 또렷하다.
## 바람은 대장 쪽에서 영웅 쪽으로 분다. 바람을 등지면(대장에게 등을 보이고 바람 가는 쪽을 보면) 또렷한 자리가 넓어진다.
## 대장·지금 떠 있는 예고 자리는 늘 뚫려 있고, 예고의 테·채움은 이 그림보다 위 층이다 (TelegraphRim 21·22). 걷기·내닫기는 그대로.
## 사는 동안·필살이 시작되면 걷힘은 SlipField와 같은 길. 그림: 셰이더 하나, 꼭짓점 한 번 (틀마다 값만).

const SHADER := preload("res://shaders/whiteout.gdshader")
const SAY_AT := 0.12  ## 글은 화살촉과 함께: 다 차오른 뒤(0.5초)에 뜨면 늦었다 (12-28 처음 보는 눈)
const BOSS_CLEAR := 1.9  ## 대장 둘레: 몸 반지름의 배
const TELL_PAD := 30.0

## 눈보라 속에서 뜬 예고: 끝까지 보인다 (공격 meta, 그 예고의 차례).
const TOLD := &"whiteout_tell"

## 지금 화면에 있는 눈보라 수. 들고 날 때 세므로 걷히거나 장면이 바뀌면 저절로 0, 둘이 겹쳐도 하나가 걷혔다고 꺼지지 않는다.
static var _up := 0

const GROUP := &"screen_veil"  ## 광폭 멈춤이 부른다 (FrenzyFreeze._zoom → draw_ahead)
const CUE_AT := 0.4  ## 화살촉이 뜨는 때 (rise_time의 몫)

var clear := 230.0
var _cued := false
var lane := 0.0  # 지금 걷힌 길의 길이 (px)
var _drawn := Vector2.ZERO  # 지금 그린 반 크기
var _ahead := Vector2.ZERO  # 광폭 멈춤 동안 카메라가 갈 데까지의 반 크기 (평소 0)


## 어려움·지옥은 바닥 예고를 늦게만 보이거나 숨긴다 (TellShowData). 앞이 좁은 동안에는 그 규칙을 풀어 모든 예고를 처음부터 다 보인다
## (메인 12-24 "예고가 안 보이면 디버프가 아니라 억울함"). 한 번 보인 예고는 눈보라가 걷혀도 끝까지.
static func keeps_tell(a: EnemyAttack) -> bool:
	if _up > 0:
		a.set_meta(TOLD, a.windup_serial)
		return true
	return int(a.get_meta(TOLD, -1)) == a.windup_serial


func _enter_tree() -> void:
	_up += 1
	add_to_group(GROUP)


func _exit_tree() -> void:
	_up -= 1


func settle(_area: PackedVector2Array) -> void:
	clear = 700.0  # 넓은 데서 좁아진다
	if GameTime.clock.is_valid() or data.palette == null:  # 시뮬: 그림 없음
		return
	z_as_relative = false
	z_index = ShotTrailData.default().shot_z - 3  # 몸·기술 그림 위, 날아오는 탄·예고 아래
	var m := data.palette.material(SHADER)
	m.set_shader_parameter("wind", dir)
	material = m
	if data.lane_px.y > 0.0 and is_instance_valid(player) and is_instance_valid(boss):
		SnowCling.attach(self)
	_look()


## 미끄러운 바닥이 아니다.
func covers(_at: Vector2) -> bool:
	return false


## 바람을 등졌나 (순수에 가까움: 바라보는 쪽만 본다).
func backed() -> bool:
	return is_instance_valid(player) and player.facing.dot(dir) >= data.back_dot


## 나갈 쪽을 보여 주는 것(걷힌 길·연기 틈)은 보통과 처음 만난 때에만 (HintRule): 앞이 보이는 만큼 쉬워지니 어려움·지옥은 예전 그대로.
func shows_way() -> bool:
	var rule := BossDebuff.hint(boss) if _told and is_instance_valid(boss) else null  # 글이 뜨기 전에는 지난 만남의 규칙이 남아 있다
	return rule != null and (rule.mode == 0 or rule.first)


func want_clear() -> float:
	var r := BossDebuffData.at(data.clear_px, boss.difficulty_mode if is_instance_valid(boss) else 0)
	if data.dash_clear_px > 0.0:  # 연기 (시마즈 29): 내달으면 헤쳐져 잠깐 넓어진다
		return r + data.dash_clear_px if is_instance_valid(player) and player.dashed_within(data.dash_clear_time) else r
	return r + data.back_px if backed() else r


func _physics_process(delta: float) -> void:
	_ahead = Vector2.ZERO
	super(delta)
	var want := want_clear()
	clear = lerpf(clear, want, 1.0 - exp(-(data.open_ease if data.open_ease > 0.0 and want > clear else data.clear_ease) * delta))
	lane = lerpf(lane, 0.0 if not shows_way() else data.lane_px.y if backed() else data.lane_px.x, 1.0 - exp(-data.clear_ease * delta))
	if not _cued and _t > data.rise_time * CUE_AT and is_instance_valid(boss) and is_instance_valid(player):  # 앞이 다 막히기 전에 (33: "화살촉이 늦게 나와 앞 절반은 할 일을 모르겠다")
		_cued = true
		if data.dash_clear_px > 0.0 or data.lane_px.y > 0.0:
			DashCue.attach(boss, player, self, data)
	if not _told and _t > minf(data.rise_time, SAY_AT) and is_instance_valid(boss):
		_told = true
		BossDebuff.say(boss, data, 1.2)


## 지금 떠 있는 예고 자리들 [자리.x, 자리.y, 반지름]: 영웅에게 가까운 것부터 셋.
func tells() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var host := get_parent()
	for c in host.get_children() if host else []:
		var e := c as Enemy
		if e and e.attack and e.attack.state == EnemyAttack.State.WINDUP and e.attack.data:
			out.append(area_of(e))
		elif c is BossMark and not (c as BossMark)._must_hidden:
			var b := c as BossMark
			out.append(Vector3(b.global_position.x, b.global_position.y, (b.data.radius if b.data.shape == 0 else b.band_len() * 0.35) + TELL_PAD))
	var at := player.global_position if is_instance_valid(player) else global_position
	out.sort_custom(func(a: Vector3, b: Vector3) -> bool: return Vector2(a.x, a.y).distance_squared_to(at) < Vector2(b.x, b.y).distance_squared_to(at))
	return out.slice(0, 3)


static func area_of(e: Enemy) -> Vector3:
	var a := e.attack
	var d := a.data
	var at := a.target_point
	var r := d.radius
	match int(d.kind):
		EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST, EnemyAttackData.Kind.PULL:
			at = a.aim_origin + a.aim_dir * d.length * 0.5
			r = d.length * 0.4
		EnemyAttackData.Kind.CONE, EnemyAttackData.Kind.SHOCKWAVE:
			at = a.aim_origin
	return Vector3(at.x, at.y, maxf(r, 60.0) + TELL_PAD)


## 값을 받는 재질 (연기는 반 해상도일 때 작은 화면 쪽 것 — PowderSmoke).
func _paint() -> ShaderMaterial:
	return material as ShaderMaterial


func _look() -> void:
	var m := _paint()
	if m == null or not is_inside_tree():
		return
	var cam := get_viewport().get_camera_2d()
	global_position = cam.get_screen_center_position() if cam else (player.global_position if is_instance_valid(player) else global_position)
	var h := player.global_position if is_instance_valid(player) else global_position
	m.set_shader_parameter("mid", global_position)
	m.set_shader_parameter("t", _t)
	m.set_shader_parameter("open_k", clampf(_t / data.rise_time, 0.0, 1.0) * clampf(left / DRY, 0.0, 1.0))
	m.set_shader_parameter("hero", Vector3(h.x, h.y, clear))
	if data.lane_px.y > 0.0:
		m.set_shader_parameter("lane", lane)
		if (_quad_half() - _drawn).abs().length() > 8.0:  # 화면 확대·접고 펴기로 화면이 네모보다 커지면 네모 가장자리가 드러난다: 다시 그린다
			queue_redraw()
	if is_instance_valid(boss):
		m.set_shader_parameter("boss", Vector3(boss.global_position.x, boss.global_position.y - boss.body_radius * 0.6, boss.body_radius * boss.size_mult * BOSS_CLEAR))
	var list := tells()
	for i in 3:
		m.set_shader_parameter(["tell_a", "tell_b", "tell_c"][i], list[i] if i < list.size() else Vector3.ZERO)


## 광폭 멈춤이 걸리는 순간: 멈춘 동안은 화면을 따라가지 못하니, 카메라가 갈 자리(월드)까지 네모를 넓혀 둔다. 풀리면 제 크기로 (_physics_process).
func draw_ahead(area: Rect2) -> void:
	_ahead = (area.position - global_position).abs().max((area.end - global_position).abs()) + Vector2(80, 80)
	queue_redraw()


func _draw() -> void:
	if material == null:
		return
	var s := _quad_half()
	_drawn = s
	var quad := PackedVector2Array([-s, Vector2(s.x, -s.y), s, Vector2(-s.x, s.y)])
	draw_polygon(quad, PackedColorArray([Color.WHITE]), quad)  # 셰이더가 읽는 잡음을 여기 걸면 읽기 설정이 바뀌어 네모 이음매가 난다 (PowderSmoke._draw, 12-24)


## 화면 반 크기 + 흔들림 여유.
func _quad_half() -> Vector2:
	var cam := get_viewport().get_camera_2d()
	var half := CameraView.half(get_viewport(), cam) + Vector2(80, 80) if cam else Vector2(500, 800)
	return half.max(_ahead)
