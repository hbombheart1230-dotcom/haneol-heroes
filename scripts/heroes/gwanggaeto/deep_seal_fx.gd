class_name DeepSealFx
extends Node2D
## 정복자 몰아치기 '깊은 옥새'에서 가장 센 적에게 가는 그림 (32 → 35, 사용자 12-28 "옥쇄가 막 여기저기 구석에 찍히는데 뭐야"): 王은 여기 없다 — 늘 갈라짐의 가운데 하나 (ConquerorSealFx.deepen).
## 쾅 바로 뒤 그 옥새의 모서리에서 금빛 금 하나가 적의 발밑까지 달려가고(land), 그 자리 땅이 꺼지며(sink) 적이 무릎까지 박힌다.
## 그리기 하나 (금과 꺼진 땅, 몸 아래 층)와 꺼지는 순간의 흙·가는 금 (SealSlamFx). 몸은 아무것도 안 덮는다.
## 박힘 = 몸 그림을 내리고(depth, EnemySprite) 땅 아래를 안 그린다 (water_uv, 모용희 얼음과 같은 길). 그림뿐, 판정·피해는 DeepSealRun.

const VEIN := preload("res://shaders/gw_seal_vein.gdshader")
const EARTH: EarthCrackData = preload("res://data/vfx/skill/gw_earth/quake_earth.tres")
## 땅에 박힘 갈래(soil_cut)는 따로 둔 셰이더에만 있다: enemy_live에 같이 두면 S20에서 큰 3D 적이 +10ms (shaders/enemy_live_body.gdshaderinc 머리 주석).
const LIVE := preload("res://shaders/enemy_live.gdshader")
const LIVE_SOIL := preload("res://shaders/enemy_live_soil.gdshader")
const META := &"deep_seal"
const WIDE := 46.0    ## 달려가는 금의 굵기 (px): 옥새 쪽이 굵고 적 쪽으로 가늘다
const JOINT := 34.0   ## 금이 꺾이는 간격 (px)
const JAG := 13.0     ## 꺾이는 폭
const TIP := 0.62     ## 금 그림을 여기까지만 쓴다: 끝이 실금이면 적에게 닿은 것이 안 보인다
const PIT := Vector2(2.3, 1.2)  ## 꺼진 비탈의 끝까지 (박히는 구멍 반 너비의 몫)
const SCAR := 0.45    ## 몸이 도로 올라선 뒤 남는 구멍의 몫
const COOL_AT := 0.24  ## 꺼지기 시작한 뒤 금빛이 식기 시작하는 때, 식는 시간
const COOL := 0.5
const STAND := 0.6    ## 꺼진 채 버티는 시간
const FADE := 0.35
const KNEE := 0.09    ## 몸이 박히는 몫 (키의): 무릎쯤
const KNELT := 0.35   ## 무력화로 이미 무릎 꿇은 대장은 이만큼만 (가슴까지 묻히던 것)
const UP := 0.14      ## 풀려나 도로 올라서는 시간

var foe: Enemy
var landed := false
var path := PackedVector2Array()  # 옥새 모서리 → 적의 발 (내 자리에서의 px). 적이 없으면 빈다
var _t := 0.0       # 금이 떠난 뒤
var _run := 0.16    # 금이 닿기까지
var _wide := 40.0   # 박히는 구멍의 반 너비
var _slam: SealSlamFx
var _sink_at := -1.0
var _sink_time := 0.2
var _mat: ShaderMaterial
var _given := 0.0
var _hold := 0.0      # 묶인 시간 (0 = 안 묶임)
var _mine := false    # 옥새가 건 묶임 (남이 건 더 긴 기절이면 거짓)
var _up_at := INF     # 도로 올라서기 시작한 때
var _cut: ShaderMaterial  # 마지막으로 가린 재질


static func spawn(ctx: SkillContext, p_foe: Enemy, at: Vector2) -> DeepSealFx:
	if ctx.player == null or not ctx.player.is_inside_tree() or ctx.fx == null:
		return null
	var fx := DeepSealFx.new()
	fx.foe = p_foe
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
	parent.add_child(fx)
	fx._go(Vector2(-40, 0), 0.0)
	fx.sink(0.01)


## 지금 몸 그림을 내릴 px (EnemySprite). 땅 아래를 가릴 수 있는 3D 그림만.
static func depth(e: Enemy) -> float:
	if not e.has_meta(META):
		return 0.0
	var n := MetaRef.live(e, META) as DeepSealFx
	if n and e.has_meta(PilsalIceSink.META):  # 얼음에 빠진 모용희는 그쪽이 내린다
		n._given = 0.0
		return 0.0
	if n == null or EnemySprite3D.rig_of(e) == null:
		return 0.0
	n._given = PilsalIceSink._tall(e) * KNEE * (KNELT if BossBreak.broken(e) else 1.0) * n.held()
	return n._given


## 몸이 박힌 몫: 꺼진 만큼, 걷히거나 자리를 벗어나면 (대장은 안 묶인다) 도로 올라선다.
func held() -> float:
	if _sink_at < 0.0 or not is_instance_valid(foe):
		return 0.0
	var k := clampf((_t - _sink_at) / _sink_time, 0.0, 1.0)
	var off := foe.global_position.distance_to(global_position)
	return k * k * (1.0 - _gone()) * (1.0 - clampf((_t - _up_at) / UP, 0.0, 1.0)) * (1.0 - clampf((off - 16.0) / 30.0, 0.0, 1.0))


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


## 마지막 쾅 바로 뒤: 가운데 옥새(seal)의 모서리에서 적의 발밑으로 금이 떠나 run초에 닿는다. 이 뒤로는 자리가 안 움직인다. 적이 없으면 아무것도 안 그린다.
func land(seal: ConquerorSealFx = null, run: float = 0.16) -> void:
	if landed:
		return
	landed = true
	if not is_instance_valid(foe) or not is_inside_tree():
		return
	global_position = foe.global_position
	if seal == null or not seal.is_inside_tree():
		return
	if seal.get_parent() == get_parent():  # 옥새 바로 위 층에
		get_parent().move_child(self, seal.get_index() + (1 if get_index() > seal.get_index() else 0))
	_go(edge(seal.global_position - global_position, seal.size * 0.5), run)


## 금이 떠나는 데 (순수): 적(0, 0) 쪽 옥새 테두리. 적이 옥새 위나 바로 곁에 서 있으면 가장 가까운 모서리.
static func edge(middle: Vector2, half: float) -> Vector2:
	var to := -middle
	var far := maxf(absf(to.x), absf(to.y))
	if far > half + 40.0:
		return middle + to * (half * 0.95 / far)
	return middle + Vector2(-1.0 if to.x < 0.0 else 1.0, -1.0 if to.y < 0.0 else 1.0) * half * 0.95


func _go(from: Vector2, run: float) -> void:
	_run = maxf(run, 0.01)
	var n := maxi(roundi(from.length() / JOINT), 2)
	var side := from.normalized().orthogonal()
	var turn := 1.0 if VfxRng.f() < 0.5 else -1.0
	for i in n + 1:
		var off := 0.0 if i == 0 or i == n else turn * JAG * VfxRng.range_f(0.35, 1.0)
		turn = -turn
		path.append(from * (1.0 - float(i) / n) + side * off)
	if is_instance_valid(foe):
		_wide = clampf(foe.body_radius * EnemySprite.look(foe), 24.0, 70.0) * 1.15
	_mat = ShaderMaterial.new()
	_mat.shader = VEIN
	_mat.set_shader_parameter("noise_tex", InkNoise.texture())
	_mat.set_shader_parameter("seed", VfxRng.f())
	_mat.set_shader_parameter("grow", TIP)
	_mat.set_shader_parameter("pit_px", PIT * _wide)
	_mat.set_shader_parameter("from_way", from.normalized())
	material = _mat
	queue_redraw()
	_show()


## 구역 넘기: 금이 떠나기 전이면 아무것도 안 남긴다.
func quit() -> void:
	queue_free()


## 금이 닿은 자리가 time초에 걸쳐 꺼진다. 몸은 hold초(묶인 동안)만 박혀 있고, 안 묶이면 다 꺼지자마자 올라선다.
func sink(time: float, hold: float = 0.0, mine: bool = true) -> void:
	land()
	_sink_at = _t
	_sink_time = maxf(time, 0.01)
	_hold = hold
	_mine = mine
	if _mat:
		_slam = SealSlamFx.spawn(self, _wide * 2.4)
	if not is_instance_valid(foe) or foe.health.is_dead():
		return
	foe.set_meta(META, self)


func _process(delta: float) -> void:
	if not landed:
		return
	_t += delta
	if (_up_at == INF and _sink_at >= 0.0 and _t >= _sink_at + maxf(_sink_time, _hold)) \
			or (bound() > _sink_time and is_instance_valid(foe) and not foe.is_stunned()):
		release()
	if is_instance_valid(foe) and MetaRef.live(foe, META) == self:  # 새 옥새가 찍히면 그쪽이 맡는다
		if foe.health.is_dead():
			_free_body()
		else:
			_line(_uv() if held() > 0.01 else 2.0)
	if _gone() >= 1.0:
		queue_free()
		return
	_show()


func _show() -> void:
	if _mat == null:
		return
	var since := _t - _sink_at if _sink_at >= 0.0 else -1.0
	var k := clampf(since / _sink_time, 0.0, 1.0)
	_mat.set_shader_parameter("run", pow(clampf(_t / _run, 0.0, 1.0), 1.4) * 1.05)  # 갈수록 빨리 달려가 닿는다
	_mat.set_shader_parameter("sunk", k)
	_mat.set_shader_parameter("hole", maxf(held(), SCAR * k * k))
	_mat.set_shader_parameter("cool", clampf((since - COOL_AT) / COOL, 0.0, 1.0))
	_mat.set_shader_parameter("fade", _gone())


## 박힌 채 쓰러지거나 그림이 먼저 사라지면 몸을 땅 위로 되돌린다.
func _free_body() -> void:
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
	if path.is_empty():
		return
	var s := BrushStrip.new()
	var n := path.size() - 1
	for i in n + 1:
		var f := float(i) / n
		var way := (path[mini(i + 1, n)] - path[maxi(i - 1, 0)]).normalized().orthogonal() * WIDE * 0.5
		s.pair(path[i] - way, path[i] + way, f * TIP, Color.WHITE, Color.WHITE)
	s.cut()
	var pit := PIT * _wide
	s.pair(Vector2(-pit.x, -pit.y), Vector2(-pit.x, pit.y), 2.0, Color.WHITE, Color.WHITE)
	s.pair(Vector2(pit.x, -pit.y), Vector2(pit.x, pit.y), 4.0, Color.WHITE, Color.WHITE)
	s.flush(self, EARTH.crack_tex)


## 박힌 만큼(0이면 평소 셰이더로 되돌린다). 3D 적(enemy_live) 재질만 바꾼다: 값은 이름으로 이어져 그대로 남는다.
static func _soil(m: ShaderMaterial, amount: float) -> void:
	if m == null:
		return
	if m.shader == LIVE or m.shader == LIVE_SOIL:
		var want: Shader = LIVE_SOIL if amount > 0.0 else LIVE
		if m.shader != want:
			m.shader = want
	m.set_shader_parameter(&"soil_cut", amount)
