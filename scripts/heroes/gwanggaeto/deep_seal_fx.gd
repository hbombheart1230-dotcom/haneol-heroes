class_name DeepSealFx
extends Node2D
## 정복자 몰아치기 '깊은 옥새'의 그림 (32): 옥새 하나가 가장 센 적의 발 앞에 좁게 찍히고(land), 그 네모 땅이 그대로 꺼지며(sink) 적이 무릎까지 박힌다.
## 그리기 둘: 꺼진 네모(옥새 바닥 + 흙벽, 몸 아래 층) · 앞 가장자리의 바위 조각 셋 (같은 층). 몸은 아무것도 안 덮는다.
## 박힘 = 몸 그림을 내리고(depth, EnemySprite) 땅 아래를 안 그린다 (water_uv, 모용희 얼음과 같은 길). 그림뿐, 판정·피해는 DeepSealRun.

const SHADER := preload("res://shaders/gw_deep_seal.gdshader")
const SEAL := preload("res://assets/vfx/gw_seal.png")
const META := &"deep_seal"
const FLAT := 0.86    ## 땅에 누운 옥새: 세로를 이만큼
const PRESS := 0.05   ## 찍히는 시간 (초)
const DENT := 9.0     ## 찍힌 순간의 깊이 (px)
const PIT := 36.0     ## 다 꺼진 깊이
const STAND := 0.6    ## 꺼진 채 버티는 시간
const FADE := 0.35
const KNEE := 0.09    ## 몸이 박히는 몫 (키의): 무릎쯤
const KNELT := 0.35   ## 무력화로 이미 무릎 꿇은 대장은 이만큼만 (가슴까지 묻히던 것)
const EDGE := 30.0    ## 턱이 네모 밖으로 나가는 px
const AHEAD := 0.32   ## 옥새 가운데가 적의 발보다 앞(화면 아래)으로 나온 몫 (세로 크기의): 글자가 몸에 안 가린다
const BRIGHT := 0.18  ## 찍힌 뒤 금빛으로 밝은 시간. 그 뒤 DIM초에 걸쳐 어두워진다
const DIM := 0.22
## 구덩이 앞 가장자리에 솟은 바위 조각 [옆 자리 (반 너비의 몫), 높이 px, 기울기].
const ROCKS := [[-0.74, 40.0, -0.3], [0.86, 50.0, 0.24], [0.5, 27.0, -0.12]]
const ROCK_INK := [Color(0.12, 0.08, 0.05), Color(0.62, 0.48, 0.35), Color(1.5, 1.16, 0.8)]  ## 바위 그림의 결에 곱하는 색: 먹 테 · 그늘진 면 · 밝은 면
const GRAIN := Vector2(108, 70)  ## 바위 그림(RisingRockFx.ROCK)에서 결을 떠 오는 자리 (그림 px, 속이 꽉 찬 데)

var foe: Enemy
var size := 200.0
var landed := false
var _t := 0.0       # 찍힌 뒤
var _sink_at := -1.0
var _sink_time := 0.2
var _mat: ShaderMaterial
var _rocks: Node2D
var _feet := Vector2.ZERO  # 적의 발 (옥새 가운데에서)
var _given := 0.0


static func spawn(ctx: SkillContext, p_foe: Enemy, at: Vector2, p_size: float) -> DeepSealFx:
	if ctx.player == null or not ctx.player.is_inside_tree() or ctx.fx == null:
		return null
	var fx := DeepSealFx.new()
	fx.foe = p_foe
	fx.size = p_size
	ctx.add_to_world(fx, p_foe.global_position if is_instance_valid(p_foe) else at)
	return fx


static func warm(parent: Node) -> void:
	var fx := DeepSealFx.new()
	fx.size = 40.0
	parent.add_child(fx)
	fx.land()


## 지금 몸 그림을 내릴 px (EnemySprite). 땅 아래를 가릴 수 있는 3D 그림만.
static func depth(e: Enemy) -> float:
	if not e.has_meta(META):
		return 0.0
	var n := MetaRef.live(e, META) as DeepSealFx
	if n == null or EnemySprite3D.rig_of(e) == null:
		return 0.0
	n._given = PilsalIceSink._tall(e) * KNEE * (KNELT if BossBreak.broken(e) else 1.0) * n.held()
	return n._given


## 순수: 꺼진 깊이 (px). 찍히며 조금, 꺼지며 확 (조금 넘쳤다 앉는다).
static func pit(since_land: float, since_sink: float, time: float) -> float:
	var k := clampf(since_land / PRESS, 0.0, 1.0)
	if since_sink < 0.0:
		return DENT * k
	var s := clampf(since_sink / time, 0.0, 1.0)
	return lerpf(DENT, PIT, s * s) + 3.0 * sin(PI * clampf((since_sink - time) / 0.12, 0.0, 1.0))


## 몸이 박힌 몫: 꺼진 만큼, 걷히거나 자리를 벗어나면 (대장은 안 묶인다) 도로 올라선다.
func held() -> float:
	if _sink_at < 0.0 or not is_instance_valid(foe):
		return 0.0
	var k := clampf((_t - _sink_at) / _sink_time, 0.0, 1.0)
	var off := foe.global_position.distance_to(global_position + _feet)
	return k * k * (1.0 - _gone()) * (1.0 - clampf((off - 16.0) / 30.0, 0.0, 1.0))


func _gone() -> float:
	if _sink_at < 0.0:
		return clampf((_t - 0.9) / FADE, 0.0, 1.0)  # 꺼지기 전에 그만뒀다
	return clampf((_t - _sink_at - _sink_time - STAND) / FADE, 0.0, 1.0)


## 마지막 쾅: 옥새가 한 번 찍힌다. 이 뒤로는 자리가 안 움직인다.
func land() -> void:
	if landed:
		return
	landed = true
	if is_instance_valid(foe) and is_inside_tree():
		_feet = Vector2(0.0, -size * FLAT * AHEAD)
		global_position = foe.global_position - _feet
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("noise_tex", InkNoise.texture())
	_mat.set_shader_parameter("half_px", Vector2(size, size * FLAT) * 0.5)
	_mat.set_shader_parameter("seed", VfxRng.f())
	material = _mat
	_show()
	queue_redraw()


## 찍힌 자리가 time초에 걸쳐 꺼진다.
func sink(time: float) -> void:
	land()
	_sink_at = _t
	_sink_time = maxf(time, 0.01)
	_rocks = Node2D.new()  # 옥새와 같은 층 (몸 아래)
	_rocks.draw.connect(_draw_rocks)
	add_child(_rocks)
	if not is_instance_valid(foe) or foe.health.is_dead():
		return
	foe.set_meta(META, self)


func _process(delta: float) -> void:
	if not landed:
		if is_instance_valid(foe):
			global_position = foe.global_position
		return
	_t += delta
	if is_instance_valid(foe) and foe.has_meta(META):
		if foe.health.is_dead():
			_free_body()
		else:
			_line(_uv() if held() > 0.01 else 2.0)
	if _gone() >= 1.0:
		queue_free()
		return
	_show()


func _show() -> void:
	_mat.set_shader_parameter("press", clampf(_t / PRESS, 0.0, 1.0))
	_mat.set_shader_parameter("depth", pit(_t, _t - _sink_at if _sink_at >= 0.0 else -1.0, _sink_time))
	_mat.set_shader_parameter("fade", _gone())
	_mat.set_shader_parameter("glow", 1.0 - clampf((_t - BRIGHT) / DIM, 0.0, 1.0))
	if is_instance_valid(foe) and EnemySprite3D.rig_of(foe) != null:  # 그림이 내려가는 몸만 구멍에 박힌다
		_mat.set_shader_parameter("socket", Vector4(_feet.x, _feet.y + 4.0, clampf(foe.body_radius * EnemySprite.look(foe), 24.0, 70.0) * 1.15, held()))
	if _rocks:
		_rocks.queue_redraw()
		_rocks.modulate.a = 1.0 - _gone()


## 박힌 채 쓰러지거나 그림이 먼저 사라지면 몸을 땅 위로 되돌린다.
func _free_body() -> void:
	if not is_instance_valid(foe) or not foe.has_meta(META) or MetaRef.live(foe, META) != self:
		return
	if foe.health.is_dead() and is_instance_valid(foe.sprite):  # 쓰러진 몸은 자세를 더 안 고친다
		foe.sprite.position.y -= _given
	_given = 0.0
	_line(2.0)
	foe.remove_meta(META)


func _exit_tree() -> void:
	_free_body()


func _uv() -> float:
	return PilsalIceSink.line_uv(foe)


func _line(uv: float) -> void:
	if not foe.has_meta(PilsalIceSink.META):  # 얼음에 빠진 모용희는 그쪽이 가린다
		PilsalIceSink._water_line(foe, uv)


func _draw() -> void:
	if not landed:
		return
	var half := (Vector2(size, size * FLAT) * 0.5 + Vector2.ONE * EDGE) * 1.35
	draw_texture_rect(SEAL, Rect2(-half, half * 2.0), false)


## 앞 가장자리의 바위 조각 (그리기 하나): 꺼지는 땅에 밀려 솟는다.
func _draw_rocks() -> void:
	if _sink_at < 0.0:
		return
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for r: Array in ROCKS:
		var h: float = float(r[1]) * RisingRockFx.risen(_t - _sink_at - _sink_time * 0.5) * (1.0 - 0.6 * _gone())
		if h <= 1.0:
			continue
		var foot := Vector2(size * 0.5 * float(r[0]), size * FLAT * 0.5 + 9.0)
		var w := float(r[1]) * 0.42
		var tip := foot + Vector2(h * float(r[2]), -h)
		var ridge := foot + Vector2(w * 0.12, 4.0)
		var left := PackedVector2Array([tip, foot + Vector2(-w * 0.62 + h * float(r[2]) * 0.5, -h * 0.56), foot + Vector2(-w, -h * 0.1), foot + Vector2(-w * 0.7, 3.0), ridge])
		var right := PackedVector2Array([tip, ridge, foot + Vector2(w * 0.8, 2.0), foot + Vector2(w, -h * 0.2), foot + Vector2(w * 0.5 + h * float(r[2]) * 0.6, -h * 0.66)])
		var mid := foot + Vector2(0.0, -h * 0.4)
		var rim := PackedVector2Array([left[0], left[1], left[2], left[3], ridge, right[2], right[3], right[4]])
		for i in rim.size():
			rim[i] += (rim[i] - mid).normalized() * 3.0
		for part: Array in [[rim, 0], [right, 1], [left, 2]]:
			var from := pts.size()
			for p: Vector2 in part[0]:
				pts.append(p)
				uvs.append((GRAIN + (p - mid) * 0.8) / RisingRockFx.ROCK.get_size())
				cols.append(ROCK_INK[part[1]])
			for j in range(1, part[0].size() - 1):
				idx.append_array([from, from + j, from + j + 1])
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(_rocks.get_canvas_item(), idx, pts, cols, uvs,
			PackedInt32Array(), PackedFloat32Array(), RisingRockFx.ROCK.get_rid())
