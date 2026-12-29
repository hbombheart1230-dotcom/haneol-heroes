class_name GroundHitFx
extends Node2D
## 바닥이 맞은 순간 (12-24 troops-29, 메인: "그 바닥이 정말 맞은 것으로"): 전장 바닥 종류 (StageTheme.floor_kind) 에 따라
## 나무 조각·흙 알갱이·얼음 조각·물방울·먹 방울이 튀어 올라 중력으로 떨어지며 두 번 튄다. 낮은 먼지, 한 번 번쩍하는 금·널 들썩·물기둥.
## 모두 GroundHitData.life 안에 사라지고 바닥에 남는 것은 없다. 색은 전장 물들임 (StageLook.object_light·object_shade) 을 곱한다.
## 그림은 붓 그림 몇 장을 InkBatch로 (그림 한 장 = 그리기 호출 하나). 난수는 VfxRng. 판정과는 무관.

const META := &"ground_hit_fx"
const SHADE := Color(0.07, 0.045, 0.035)

## 지금 전장 (Arena.apply_theme가 둔다).
static var stage: StageTheme
## 지금 구역의 바닥 종류 (ZoneLook.apply, 비면 무대 것)
static var zone_kind: StringName = &""

var _d: GroundHitData
var _n := 0
var _next := 0
var _live := 0
var _texs: Array[Texture2D] = []
var _batches: Array[InkBatch] = []
var _tex := PackedInt32Array()
var _mode := PackedInt32Array()  # 0 조각, 1 먼지, 2 한 번
var _pos := PackedVector2Array()
var _vel := PackedVector2Array()
var _h := PackedFloat32Array()
var _vh := PackedFloat32Array()
var _hits := PackedInt32Array()
var _size := PackedVector2Array()
var _rot := PackedFloat32Array()
var _spin := PackedFloat32Array()
var _t := PackedFloat32Array()
var _life := PackedFloat32Array()
var _color := PackedColorArray()
var _g := PackedFloat32Array()
var _bounce := PackedFloat32Array()
var _under := PackedColorArray()  # 조각 아랫면 색 (알파 0 = 없음)
var _aux := PackedFloat32Array()  # 한 번: 들썩 px (눕힘) 또는 -1 (세움)


func _init(data: GroundHitData = null) -> void:
	_d = data if data else GroundHitData.get_default()
	_n = maxi(_d.cap, 1)
	_tex.resize(_n)
	_mode.resize(_n)
	_pos.resize(_n)
	_vel.resize(_n)
	_h.resize(_n)
	_vh.resize(_n)
	_hits.resize(_n)
	_size.resize(_n)
	_rot.resize(_n)
	_spin.resize(_n)
	_t.resize(_n)
	_life.resize(_n)
	_color.resize(_n)
	_g.resize(_n)
	_bounce.resize(_n)
	_aux.resize(_n)
	_under.resize(_n)
	_t.fill(-1.0)


static func shared() -> GroundHitFx:
	var f := Feedback.instance
	if f == null or f.fx == null or not f.fx.is_inside_tree():
		return null
	var kept := MetaRef.live(f, META)
	if kept:
		return kept as GroundHitFx
	var l := GroundHitFx.new()
	l.name = "GroundHitFx"
	f.fx.add_child(l)
	f.set_meta(META, l)
	return l


## 전투 화면에서 한 번: at = 맞은 자리, reach = 맞은 넓이 반지름(px), big = 포격·낙석, heavy = 중갑 졸병의 무기 (바닥이 눌리는 무게, 30).
static func burst(at: Vector2, reach: float, big: bool = false, heavy: bool = false, own: GroundHitKind = null, plain: bool = false) -> void:
	var k := own if own else GroundHitData.get_default().kind(floor_kind())
	var more := not big and not plain and SkillGrowthData.mode > 0  # 적장의 땅의 답(SlamBeat)은 어려움·지옥에서 한 단계 크게 (33 등급 규칙)
	if k and k.heavy and (heavy or (big and k.heavy_only)):
		var n := BossHitFx.play(k.heavy, at, reach)
		if n and more:
			n.hit(at, reach * FxWeightData.data().again_radius)  # 대장 4단계와 같게 한 겹 더
		if k.heavy_only:
			return
	var l := shared()
	if l:
		l.hit(floor_kind(), at, reach, big, own, FxWeightData.data().width(2) if more else 1.0)


## 졸병의 내려찍기 (34): 전장 원소에 졸병 것(BossElementSet.troop_floor)이 있으면 바닥 종류 대신 그것. 포격·낙석은 burst 그대로.
static func troop(at: Vector2, reach: float, heavy: bool = false) -> void:
	burst(at, reach, false, heavy, troop_kind(), true)


static func troop_kind() -> GroundHitKind:
	return stage.element.troop_floor if stage and stage.element else null


static func floor_kind() -> StringName:
	return zone_kind if zone_kind != &"" else (stage.floor_kind if stage else &"")


func live_count() -> int:
	return _live


func hit(kind_id: StringName, at: Vector2, reach: float, big: bool = false, own: GroundHitKind = null, grow: float = 1.0) -> void:
	var k := own if own else _d.kind(kind_id)
	if k == null:
		return
	var look: Resource = stage.look if stage else null
	var lit: Variant = look.get(&"object_light") if look else null  # 물들임 값 (물건 틀): 없으면 흰 빛·먹빛 갈색 그늘
	var shd: Variant = look.get(&"object_shade") if look else null
	var light: Color = lit if lit is Color else Color.WHITE
	var shade: Color = shd if shd is Color else SHADE
	var sz := (_d.big_size if big else 1.0) * grow
	var sp := _d.big_speed if big else 1.0
	var sq := TelegraphStyleData.default().circle_squash
	if k.piece_art:
		for i in (k.pieces.y if big else k.pieces.x):
			var ang := VfxRng.f() * (PI if k.down_only else TAU)  # 0~PI = 화면 아래쪽
			var dir := Vector2(cos(ang), sin(ang) * sq)
			var s := VfxRng.range_f(k.piece_size.x, k.piece_size.y) * sz
			var c := k.piece_light.lerp(k.piece_shade, VfxRng.f()) * light
			var j := _put(k.piece_art, 0, at + dir * reach * VfxRng.range_f(0.1, 0.45), Vector2(s, s * k.piece_ratio),
				Color(c.lerp(shade, 0.25), 1.0), _d.life * VfxRng.range_f(0.75, 1.0))
			_vel[j] = dir * VfxRng.range_f(k.out_speed.x, k.out_speed.y) * sp
			_vh[j] = VfxRng.range_f(k.up_speed.x, k.up_speed.y) * sp
			_rot[j] = ang
			_spin[j] = VfxRng.range_f(-1.0, 1.0) * k.spin
			_g[j] = k.gravity
			_bounce[j] = k.bounce
			_under[j] = k.piece_under * Color(light, 1.0)
	if k.dust_art:
		for i in (k.dust.y if big else k.dust.x):
			var ang := VfxRng.f() * TAU
			var dir := Vector2(cos(ang), sin(ang) * sq)
			var s := VfxRng.range_f(k.dust_size.x, k.dust_size.y) * sz
			var j := _put(k.dust_art, 1, at + dir * reach * 0.3, Vector2(s, s * 0.5), k.dust_color * Color(light, 1.0),
				_d.life * VfxRng.range_f(0.7, 1.0))
			_vel[j] = dir * k.dust_speed * sp * VfxRng.range_f(0.6, 1.0)
			_rot[j] = VfxRng.range_f(-0.3, 0.3)
	if k.once_art:
		var j := _put(k.once_art, 2, at, Vector2(k.once_size.x, k.once_size.y) * reach * sz, k.once_color * Color(light, 1.0), k.once_time)
		_rot[j] = -PI * 0.5 if k.once_upright else VfxRng.range_f(-0.5, 0.5)
		_aux[j] = -1.0 if k.once_upright else k.once_lift


func _put(tex: Texture2D, mode: int, pos: Vector2, size: Vector2, c: Color, life: float) -> int:
	var ti := _texs.find(tex)
	if ti < 0:
		ti = _texs.size()
		_texs.append(tex)
		_batches.append(InkBatch.new())
	var i := _next
	_next = (_next + 1) % _n
	if _t[i] < 0.0:
		_live += 1
	_tex[i] = ti
	_mode[i] = mode
	_pos[i] = pos
	_vel[i] = Vector2.ZERO
	_h[i] = 0.0
	_vh[i] = 0.0
	_hits[i] = 0
	_size[i] = size
	_rot[i] = 0.0
	_spin[i] = 0.0
	_t[i] = 0.0
	_life[i] = maxf(life, 0.01)
	_color[i] = c
	_g[i] = 0.0
	_bounce[i] = 0.0
	_aux[i] = 0.0
	_under[i] = Color(0, 0, 0, 0)
	return i


func _process(delta: float) -> void:
	if _live == 0:
		return
	step(delta)
	queue_redraw()


func step(delta: float) -> void:
	for i in _n:
		if _t[i] < 0.0:
			continue
		_t[i] += delta
		if _t[i] >= _life[i]:
			_t[i] = -1.0
			_live -= 1
			continue
		_pos[i] += _vel[i] * delta
		if _mode[i] == 1:
			_vel[i] *= maxf(1.0 - 5.0 * delta, 0.0)  # 먼지: 퍼지다 멎는다
		elif _mode[i] == 0:
			_rot[i] += _spin[i] * delta
			_vh[i] -= _g[i] * delta
			_h[i] += _vh[i] * delta
			if _h[i] <= 0.0 and _vh[i] < 0.0:
				_h[i] = 0.0
				_hits[i] += 1
				if _hits[i] > 2:  # 두 번 튀고 눕는다
					_vh[i] = 0.0
					_vel[i] = Vector2.ZERO
					_spin[i] = 0.0
					_g[i] = 0.0
				else:
					_vh[i] = -_vh[i] * _bounce[i]
					_vel[i] *= 0.55
					_spin[i] *= 0.6


## 조각의 땅 위 높이 (시험용).
func height_of(i: int) -> float:
	return _h[i]


func _draw() -> void:
	if _live == 0:
		return
	var inv := get_global_transform().affine_inverse()
	for i in _n:
		if _t[i] < 0.0:
			continue
		var k := _t[i] / _life[i]
		var c := _color[i]
		c.a *= clampf((1.0 - k) / maxf(_d.fade, 0.01), 0.0, 1.0)
		var s := _size[i]
		var p := _pos[i] + Vector2(0.0, -_h[i])
		if _mode[i] == 1:
			s *= 1.0 + 0.8 * k
		elif _mode[i] == 2:
			var arc := sin(k * PI)
			if _aux[i] < 0.0:  # 물기둥: 솟았다 꺼진다 (밑동은 제자리)
				s.x *= 0.35 + 0.65 * arc
				p.y -= s.x * 0.5
			else:
				p.y -= _aux[i] * arc
		if _under[i].a > 0.0:  # 아랫면: 같은 조각을 조금 아래에 짙게
			_batches[_tex[i]].stamp(inv * Transform2D(_rot[i], p + Vector2(0.0, s.y * 0.22)), Rect2(-s * 0.5, s), Color(_under[i], _under[i].a * c.a))
		_batches[_tex[i]].stamp(inv * Transform2D(_rot[i], p), Rect2(-s * 0.5, s), c)
	for j in _batches.size():
		_batches[j].flush(self, _texs[j])
