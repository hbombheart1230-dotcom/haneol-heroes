class_name DeepSealFx
extends Node2D
## 정복자 몰아치기 '깊은 옥새'의 그림 (32): 내려침이 가장 센 적의 발 앞에 王을 얕게 새기고(touch), 쾅에 깊이 파며 금빛이 다 차고(land), 더 꺼지며(sink) 적이 무릎까지 박힌다. 여느 옥새(ConquerorSealFx)와 같은 새김에 더 깊다.
## 그리기 하나 (몸 아래 층)와 닿는 순간의 먼지·금 (SealSlamFx). 몸은 아무것도 안 덮는다.
## 박힘 = 몸 그림을 내리고(depth, EnemySprite) 땅 아래를 안 그린다 (water_uv, 모용희 얼음과 같은 길). 그림뿐, 판정·피해는 DeepSealRun.

const SEAL := preload("res://assets/vfx/gw_seal.png")
## 땅에 박힘 갈래(soil_cut)는 따로 둔 셰이더에만 있다: enemy_live에 같이 두면 S20에서 큰 3D 적이 +10ms (shaders/enemy_live_body.gdshaderinc 머리 주석).
const LIVE := preload("res://shaders/enemy_live.gdshader")
const LIVE_SOIL := preload("res://shaders/enemy_live_soil.gdshader")
const META := &"deep_seal"
const FLAT := 0.86    ## 땅에 누운 옥새: 세로를 이만큼
const PRESS := 0.05   ## 찍히는 시간 (초)
const DENT := 22.0     ## 찍힌 순간의 깊이 (px)
const SHALLOW := Vector2(6.0, 16.0)  ## 첫 쿵의 깊이 → 쿵마다 고르게 깊어지는 끝 (사용자 12-27 "너무 늦게 나오고": 쾅에야 처음 보였다)
const SAME := 45.0    ## 쾅까지 적이 이만큼(px) 안에서만 움직였으면 닿은 자리 그대로 찍힌다. 더 멀리 갔으면 그 발밑에 새로
const COOL_AT := 0.14  ## 찍힌 뒤 식기 시작하는 때, 식는 시간
const COOL := 0.5
const PIT := 40.0     ## 다 꺼진 깊이
const STAND := 0.9    ## 꺼진 채 버티는 시간: 금빛이 식은 뒤 어두운 깊은 자국이 기본 옥새보다 오래 남는다 (35)
const GORGE := 0.35   ## 쾅에 찍힌 순간 벌써 꺼진 몫. 나머지는 마지막에 네모째 쿵 (35, 사용자 "깊은거 표만 좀 더 나게")
const LEAN := 1.7     ## 둘레의 판이 이쪽으로 기우는 세기
const FADE := 0.35
const KNEE := 0.17    ## 몸이 박히는 몫 (키의): 무릎과 허리 사이 (35, 전에는 무릎 0.09). 대장은 안 내린다
const SHIN := 15.0    ## 땅 밑을 못 가리는 2D 몸 (졸병): 이만큼(px) 내리고 앞에 흙 턱을 세워 발을 가린다
const AHEAD := 0.52   ## 옥새 가운데가 적의 발보다 앞(화면 아래)으로 나온 몫 (세로 크기의): 글자가 몸에 안 가린다
const UP := 0.14      ## 풀려나 도로 올라서는 시간

var foe: Enemy
var size := 200.0
var landed := false
var _t := 0.0       # 찍힌 뒤
var _born := 0.0    # 쓴 뒤
var _quits := false
var _waits := false  # 창이 땅에 닿기 전
var _slam: SealSlamFx
var _gold := Vector2.ZERO  # 금빛이 찬 몫 (앞의 것, 지금 것)
var _touched := false
var _shallow := Vector2.ZERO  # 얕은 깊이 (앞의 것, 지금 것)
var _tap := 0.0     # 마지막으로 얕게 눌린 뒤
var _sink_at := -1.0
var _sink_time := 0.2
var _mat: ShaderMaterial
var _feet := Vector2.ZERO  # 적의 발 (옥새 가운데에서)
var _given := 0.0
var _hold := 0.0      # 묶인 시간 (0 = 안 묶임)
var _mine := false    # 옥새가 건 묶임 (남이 건 더 긴 기절이면 거짓)
var _up_at := INF     # 도로 올라서기 시작한 때
var _cut: ShaderMaterial  # 마지막으로 가린 재질
var _lip: DeepSealLip  # 2D 몸의 발 앞 흙 턱 (몸의 자식)


static func spawn(ctx: SkillContext, p_foe: Enemy, at: Vector2, p_size: float) -> DeepSealFx:
	if ctx.player == null or not ctx.player.is_inside_tree() or ctx.fx == null:
		return null
	var fx := DeepSealFx.new()
	fx.foe = p_foe
	fx.size = p_size
	ctx.add_to_world(fx, p_foe.global_position if is_instance_valid(p_foe) else at)
	return fx


## 박힐 적을 바꾼다 (먼저 쓰러졌다): 앞의 몸은 땅 위로 되돌린다.
func aim(p_foe: Enemy) -> void:
	if is_same(foe, p_foe):
		return
	_free_body()
	foe = p_foe
	if _sink_at >= 0.0 and foe:
		foe.set_meta(META, self)


static func warm(parent: Node) -> void:
	var fx := DeepSealFx.new()
	fx.size = 40.0
	parent.add_child(fx)
	fx.land()


## 지금 몸 그림을 내릴 px (EnemySprite). 3D 그림은 땅 아래를 가리고, 2D 그림은 조금만 내려 흙 턱으로 가린다. 대장은 묶이지 않으니 발밑 땅만 꺼진다.
static func depth(e: Enemy) -> float:
	if not e.has_meta(META):
		return 0.0
	var n := MetaRef.live(e, META) as DeepSealFx
	if n and e.has_meta(PilsalIceSink.META):  # 얼음에 빠진 모용희는 그쪽이 내린다
		n._given = 0.0
		return 0.0
	if n == null or n._chief():
		return 0.0
	n._given = (PilsalIceSink._tall(e) * KNEE if EnemySprite3D.rig_of(e) != null else SHIN) * n.held()
	return n._given


## 묶이지 않는 대장인가: 몸은 그대로 서 있다.
func _chief() -> bool:
	return is_instance_valid(foe) and StrongestFoe.rank(foe) == 3


## 순수: 네모째 꺼진 몫. 찍히며 조금, 마지막에 버티다 확.
static func gorge(since_land: float, since_sink: float, time: float) -> float:
	var k := GORGE * clampf(since_land / PRESS, 0.0, 1.0)
	if since_sink < 0.0:
		return k
	var s := clampf(since_sink / time, 0.0, 1.0)
	return lerpf(GORGE, 1.0, s * s * s) + 0.12 * sin(PI * clampf((since_sink - time) / 0.12, 0.0, 1.0))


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
	return k * k * (1.0 - _gone()) * (1.0 - clampf((_t - _up_at) / UP, 0.0, 1.0)) * (1.0 - clampf((off - 16.0) / 30.0, 0.0, 1.0))


## 다 꺼졌고 몸도 도로 올라섰다 (꺼지기 시작할 때도 held는 0이라 따로 본다: 그때 걷으면 옥새 없이 몸만 잘린다, 검토 12-27).
func spent() -> bool:
	return _sink_at >= 0.0 and _t - _sink_at > _sink_time and held() < 0.01


## 지금 몇 초째 묶여 있나 (안 묶였으면 음수). BossShake가 본다.
func bound() -> float:
	return _t - _sink_at if _hold > 0.0 and _sink_at >= 0.0 and _up_at == INF else -1.0


## 떨쳐내기: 곧장 올라선다.
func release() -> void:
	_up_at = minf(_up_at, _t)


## 떨치고 나온다: 옥새가 건 묶임만 푼다 (갑옷 깨짐처럼 남이 건 더 긴 기절은 그대로).
func shake_off() -> void:
	if _mine and foe._stun_left <= _hold - bound() + 0.05:
		foe._stun_left = 0.0
		foe.queue_redraw()  # 노란 기절 고리를 지운다 (쉬던 적은 다음에 맞을 때까지 남았다, 12-29)
	release()


## 꺼지는 사이 적이 바뀌었다: 지금부터 hold초.
func hold_for(hold: float, mine: bool) -> void:
	_hold = _t - _sink_at + hold if hold > 0.0 else 0.0
	_mine = mine
	_up_at = INF


func _gone() -> float:
	if _sink_at < 0.0:
		return clampf((_t - 0.9) / FADE, 0.0, 1.0)  # 꺼지기 전에 그만뒀다
	return clampf((_t - _sink_at - _sink_time - STAND) / FADE, 0.0, 1.0)


## 마지막 쾅: 옥새가 한 번 찍힌다. 이 뒤로는 자리가 안 움직인다.
func land() -> void:
	if landed:
		return
	_gold = Vector2(_filled(), 1.0)
	landed = true
	var moved := false
	if is_instance_valid(foe) and is_inside_tree():
		var off := foe.global_position - global_position
		if _touched and off.distance_to(_feet) <= SAME:
			_feet = off
		else:
			_place()
			moved = true
	if _touched and not _waits:  # 쾅에 흙이 다시 튀고 금이 벌컥 벌어진다: 첫 쿵에만 나서 정작 찍히는 순간이 잠잠했다 (33). 쾅 전에 적이 다 죽었어도
		if is_instance_valid(_slam) and not moved:
			_slam.again()
		else:
			if is_instance_valid(_slam):
				_slam.queue_free()
			_slam = SealSlamFx.spawn(self, size)
	_dress()
	_show()


## 앞의 쿵 (k 0 = 첫 쿵 → 1 = 쾅): 같은 옥새가 얕게 닿아 있고, 쾅에 그 자리에서 깊이 박힌다. 그림뿐: 누가 맞고 묶이는지는 여전히 쾅에 정한다.
func touch(k: float) -> void:
	if landed:
		return
	if not _touched:
		_touched = true
		_waits = true
		visible = false
		_shallow = Vector2.ONE * SHALLOW.x  # 닿는 칸에 벌써 패어 있다
		_place()
		for old in get_parent().get_children() if is_inside_tree() else []:  # 앞 옥새는 걷는다 (몸이 아직 박혀 있으면 그대로)
			if old is DeepSealFx and old != self and old.spent():
				old.visible = false
	_shallow = Vector2(_early(), lerpf(SHALLOW.x, SHALLOW.y, clampf(k, 0.0, 1.0)))
	_gold = Vector2(_filled(), clampf(k, 0.0, 1.0))
	_tap = 0.0
	_dress()
	_show()


## 구역 넘기: 닿아만 있던 옥새는 그대로 옅어진다.
func quit() -> void:
	if not _touched or _waits:
		queue_free()
		return
	_gold = Vector2.ONE * _filled()  # 차오르던 데서 멈춘다
	landed = true
	_quits = true
	_t = 0.9


func _place() -> void:
	if is_instance_valid(foe) and is_inside_tree():
		_feet = Vector2(0.0, -size * FLAT * AHEAD)
		global_position = foe.global_position - _feet


func _early() -> float:
	return lerpf(_shallow.x, _shallow.y, clampf(_tap / PRESS, 0.0, 1.0))


## 지금 금빛이 찬 몫: 쿵마다 고르게, 쾅에 다.
func _filled() -> float:
	var k := _t / ConquerorSealFx.PRESS if landed else _tap / ConquerorSealFx.RUN
	return lerpf(_gold.x, _gold.y, 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 2.0))


func _dress() -> void:
	if _mat:
		return
	_mat = ShaderMaterial.new()
	_mat.shader = ConquerorSealFx.SHADER
	_mat.set_shader_parameter("noise_tex", InkNoise.texture())
	_mat.set_shader_parameter("seal_tex", SEAL)
	_mat.set_shader_parameter("half_px", size * 0.5)
	_mat.set_shader_parameter("flat_y", FLAT)
	_mat.set_shader_parameter("seed", VfxRng.f())
	material = _mat
	queue_redraw()


## 찍힌 자리가 time초에 걸쳐 꺼진다. 몸은 hold초(묶인 동안)만 박혀 있고, 안 묶이면 다 꺼지자마자 올라선다.
func sink(time: float, hold: float = 0.0, mine: bool = true) -> void:
	land()
	_sink_at = _t
	_sink_time = maxf(time, 0.01)
	_hold = hold
	_mine = mine
	if not is_instance_valid(foe) or foe.health.is_dead():
		return
	foe.set_meta(META, self)
	if _slam and is_instance_valid(_slam):
		_slam.again()  # 네모째 꺼지며 흙이 다시 튄다
	if EnemySprite3D.rig_of(foe) == null and not _chief():
		_lip = DeepSealLip.new()
		_lip.wide = _wide() * 1.25
		foe.add_child(_lip)


## 박히는 구멍의 반 너비.
func _wide() -> float:
	return clampf(foe.body_radius * EnemySprite.look(foe), 24.0, 70.0) * 1.15


func _process(delta: float) -> void:
	_born += delta
	if _waits and not landed and _born < ConquerorSealFx.CONTACT:
		return  # 창이 아직 땅에 안 닿았다
	if _waits:
		_waits = false
		visible = true
		_slam = SealSlamFx.spawn(self, size)
	if not _quits:
		_tap += delta
	if not landed:
		if _touched:
			_show()
		elif is_instance_valid(foe):
			global_position = foe.global_position
		return
	_t += delta
	if (_up_at == INF and _sink_at >= 0.0 and _t >= _sink_at + maxf(_sink_time, _hold)) \
			or (bound() > _sink_time and is_instance_valid(foe) and not foe.is_stunned()):
		release()
	if is_instance_valid(foe) and MetaRef.live(foe, META) == self:  # 새 옥새가 찍히면 그쪽이 맡는다
		if foe.health.is_dead():
			_free_body()
		else:
			_line(_uv() if held() > 0.01 and not _chief() else 2.0)
			if is_instance_valid(_lip):
				_lip.rise(held())
	if _gone() >= 1.0:
		queue_free()
		return
	_show()


func _show() -> void:
	_mat.set_shader_parameter("depth", maxf(pit(_t, _t - _sink_at if _sink_at >= 0.0 else -1.0, _sink_time) if landed and not _quits else 0.0, _early()))
	_mat.set_shader_parameter("gorge", gorge(_t, _t - _sink_at if _sink_at >= 0.0 else -1.0, _sink_time) if landed and not _quits else 0.0)
	_mat.set_shader_parameter("fade", _gone())
	_mat.set_shader_parameter("fill", _filled())
	var lit := _t - _sink_at - _sink_time * 0.7 if _sink_at >= 0.0 and _t > _sink_at + _sink_time * 0.7 else _t  # 찍힐 때와 네모째 꺼질 때
	_mat.set_shader_parameter("flash", 1.0 - clampf(lit / ConquerorSealFx.FLASH, 0.0, 1.0) if landed else 0.0)
	_mat.set_shader_parameter("cool", clampf((_t - (_sink_at + _sink_time if _sink_at >= 0.0 else 0.2) - COOL_AT) / COOL, 0.0, 1.0) if landed and not _quits else 0.0)  # 그만두면 금빛째로 옅어진다
	if is_instance_valid(foe):
		_mat.set_shader_parameter("socket", Vector4(_feet.x, _feet.y + 4.0, _wide(), held()))


## 박힌 채 쓰러지거나 그림이 먼저 사라지면 몸을 땅 위로 되돌린다.
func _free_body() -> void:
	if is_instance_valid(_lip):
		_lip.queue_free()
	if _cut and not (is_instance_valid(foe) and is_instance_valid(foe.sprite) and foe.sprite.material == _cut):  # 갈아 끼워진 사이 새 옥새가 맡았어도 제가 가린 재질은 제가 되돌린다
		_cut.set_shader_parameter(&"water_uv", 2.0)
		_soil(_cut, 0.0)
		_cut = null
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
	var m := foe.sprite.material as ShaderMaterial if is_instance_valid(foe.sprite) else null
	if _cut and _cut != m:  # 표시(AnswerMark)가 재질을 갈아 끼웠다: 되돌아올 재질에 가린 자리가 남지 않게
		_cut.set_shader_parameter(&"water_uv", 2.0)
		_soil(_cut, 0.0)
	_cut = m
	if m:
		_soil(m, held() if uv < 1.5 and not foe.has_meta(PilsalIceSink.META) else 0.0)


func _draw() -> void:
	if _mat == null:
		return
	var half := Vector2(size, size * FLAT) * 0.5 * 1.45
	draw_texture_rect(SEAL, Rect2(-half, half * 2.0), false)


## 박힌 만큼(0이면 평소 셰이더로 되돌린다). 3D 적(enemy_live) 재질만 바꾼다: 값은 이름으로 이어져 그대로 남는다.
static func _soil(m: ShaderMaterial, amount: float) -> void:
	if m == null:
		return
	if m.shader == LIVE or m.shader == LIVE_SOIL:
		var want: Shader = LIVE_SOIL if amount > 0.0 else LIVE
		if m.shader != want:
			m.shader = want
	m.set_shader_parameter(&"soil_cut", amount)
