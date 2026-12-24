class_name BossHitFx
extends Node2D
## 대장 기술이 맞는 순간 (30, BossHitData): 같은 그림을 둥글게 찍던 덩어리 대신 그물 + 셰이더 + 던진 물체 셈.
## 겹마다 그리기 한 번 (GwStormLayer를 그대로 씀) — 표시 여덟이 한꺼번에 터져도 수는 같다. 자료 하나에 노드 하나, 적들과 같은 층의 맨 아래.
## 모두 몸 아래 (영웅과 적을 덮지 않게). 난수는 VfxRng, 판정은 읽기만.

const JET := preload("res://shaders/boss_hit_jet.gdshader")
const CROWN := preload("res://shaders/boss_hit_crown.gdshader")
const CHIP := preload("res://shaders/boss_hit_chip.gdshader")
const WAVE := preload("res://shaders/boss_hit_wave.gdshader")
const DUST := preload("res://shaders/boss_hit_dust.gdshader")
const CAP := 40  ## 돌진 길 하나(8) + 양옆 띠 둘(12씩)의 발굽이 함께 살 만큼
const EARLY := 0.045  ## 맞는 순간 이미 솟아 있게 (초)

var d: BossHitData
var _now := 0.0
var _jets: GwStormLayer
var _crown: GwStormLayer
var _shade: GwStormLayer
var _cracks: GwStormLayer
var _chips: GwStormLayer
var _waves: GwStormLayer
var _dust: Node2D
var _strand: RopeStrand
var _puffs: Array[Vector4] = []  # 자리, 반지름, 시작 때


static func make(data: BossHitData) -> BossHitFx:
	var n := BossHitFx.new()
	n.d = data
	n.name = _name_of(data)
	return n


static func _name_of(data: BossHitData) -> String:
	return "BossHit%d" % data.get_instance_id()


## 이 벌에서 이 열쇠(기술 이름·원래 그림)에 걸린 맞는 순간 (없으면 null).
static func found(fx: EnemyFxSet, key: Variant) -> Resource:
	return fx.hits.get(key) as Resource if fx and key != null else null


## 원래 그림 v 대신 그리고 true (표시 터짐·착지).
static func instead(fx: EnemyFxSet, v: SkillVfxData, at: Vector2, radius: float, body: Enemy = null) -> bool:
	if fx == null or v == null or not fx.hits.has(v):
		return false
	play(fx.hits[v] as BossHitData, at, radius, 0.0, body)
	return true


## 이 기술의 맞는 순간이 떨어지는 추의 바닥 자국까지 대신하나 (SlamWeight.land).
static func owns_floor(e: Enemy, a: EnemyAttackData) -> bool:
	var h := found(e.data.attack_fx if e.data else null, BossElementFx.move_id(a)) as BossHitData
	return h != null and h.own_floor


## 치는 순간 (BossElementFx.burst): 기술 이름에 걸린 것이 붓 획이면 그 획, 아니면 맞는 순간.
static func strike(e: Enemy, a: EnemyAttackData, fx: EnemyFxSet) -> bool:
	if fx == null:
		return false
	if a.leap and a.leap_land_vfx and fx.hits.has(a.leap_land_vfx):  # 착지(EnemyLeap.land)가 이미 그렸다
		return true
	var h := found(fx, BossElementFx.move_id(a))
	if h == null:  # 이름 없는 이어치기는 제 맞닿음 그림으로 찾는다
		h = found(fx, a.impact_vfx)
	var f := Feedback.instance
	if h == null or f == null or f.fx == null:
		return false
	if h is ElementStrokeData:  # 무기가 지나간 길 한 획 (꼬리 휘두르기: 등 뒤에서 한 바퀴)
		var side := float(a.sweep_side) if a.sweep_side != 0 else 1.0
		return not ElementStrokeFx.cone(f.fx, h, e.global_position, -e.attack.aim_dir if a.angle_degrees >= 360.0 else e.attack.aim_dir,
			a.radius, a.angle_degrees, side, 0).is_empty()
	if a.length > 1.0 and (a.kind == EnemyAttackData.Kind.CHARGE or a.kind == EnemyAttackData.Kind.THRUST):  # 길을 따라 잇달아
		var ax := a.long_axis(e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position, e.attack.aim_dir)
		return run(h, ax[0], ax[1], float(ax[2])) != null
	var on_target := a.kind == EnemyAttackData.Kind.SLAM and not a.leap
	return play(h, e.attack.target_point if on_target else e.global_position, a.radius, a.ring_inner, e) != null


## body = 친 대장: 큰 발밑 그늘·늪 위, 몸 그림 아래에 (거인의 그늘이 넓어 바닥 층에 두면 다 묻혔다). 없으면 적들과 같은 층의 맨 아래.
static func play(data: BossHitData, at: Vector2, radius: float, inner: float = 0.0, body: Enemy = null) -> BossHitFx:
	var n := _place(data, radius, body)
	if n:
		n.hit(at, maxf(radius, data.min_r), inner)
	return n


## 길 a → b를 폭 wide로 달림: 발굽이 잇달아 디디며 튄다 (BossHitData.step_px). 달리는 몸에 붙이지 않는다 — 붙이면 디딘 자리가 몸을 따라 미끄러진다.
static func run(data: BossHitData, a: Vector2, b: Vector2, wide: float) -> BossHitFx:
	var n := _place(data, wide, null)
	if n:
		var r := step_radius(data, wide)
		for s in steps(data, a, b, wide):
			n.hit(Vector2(s.x, s.y), r, 0.0, s.z)
	return n


static func rows(wide: float) -> int:
	return clampi(roundi(wide / 110.0), 1, 3)


static func step_radius(data: BossHitData, wide: float) -> float:
	return minf(data.step_r, wide / rows(wide) * 0.55)


## 순수: 디디는 자리와 늦음 [x, y, 초]. 한 번의 튐까지 길고 짧은 두 쪽 모두 띠 안에 든다 (반지름만큼 안으로).
static func steps(data: BossHitData, a: Vector2, b: Vector2, wide: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var long := a.distance_to(b)
	var lanes := rows(wide)
	var r := step_radius(data, wide)
	var n := clampi(roundi(long / maxf(data.step_px, 1.0)), 2, 8 if lanes == 1 else 4)
	var side := (b - a).normalized().orthogonal()
	var inset := minf(r / maxf(long, 1.0), 0.4)
	for l in lanes:
		for i in n:
			var u := lerpf(inset, 1.0 - inset, (i + (0.5 if l % 2 == 1 else 0.0)) / (n - 0.5))
			var off := (wide / lanes) * (l - (lanes - 1) * 0.5) + (maxf(wide * 0.5 - r, 0.0) * 0.5 * (1.0 if i % 2 == 0 else -1.0) if lanes == 1 else 0.0)
			var p := a.lerp(b, u) + side * off
			out.append(Vector3(p.x, p.y, data.run_time * u))
	return out


static func _place(data: BossHitData, radius: float, body: Enemy) -> BossHitFx:
	var f := Feedback.instance
	if data == null or data.palette == null or f == null or f.fx == null or not f.fx.is_inside_tree() or radius <= 1.0:
		return null
	var on_boss := body != null and body.is_inside_tree() and body.data != null and body.data.is_boss
	var host: Node = body if on_boss else (f.fx.get_parent().get_node_or_null(^"EnemySpawner") if f.fx.get_parent() else null)
	if host == null:
		host = f.fx
	var n := host.get_node_or_null(NodePath(_name_of(data))) as BossHitFx
	if n == null:
		n = make(data)
		host.add_child(n)
	if on_boss:
		host.move_child(n, 0)
	else:
		_below_bodies(host, n)
	return n


## 장판·예고 위, 첫 적 아래로 (장판은 늘 맨 앞에 끼어들어 FxLayer에 두면 늪과 침 웅덩이가 덮었다).
static func _below_bodies(host: Node, n: BossHitFx) -> void:
	for c in host.get_children():
		if c is Enemy:
			if n.get_index() > c.get_index():
				host.move_child(n, c.get_index())
			return


## 판 시작 예열 (FxWarmupLayer): 모든 겹을 켠 자료 하나로 거의 안 보이게 한 번 — 셰이더와 그물은 자료가 달라도 같다.
static func warm(parent: Node) -> void:
	var all := BossHitData.new()
	all.palette = FlowPaletteData.new()
	all.crown = true
	all.chips = true
	all.crack = 1.0
	all.waves = 1
	all.dust = 1
	var n := make(all)
	n.modulate = Color(0.01, 0.01, 0.01, 0.01)
	parent.add_child(n)
	n.hit(Vector2.ZERO, 40.0, 0.0)


func _ready() -> void:
	var p := d.palette
	var cols := {"hot": p.hot, "core": p.core, "body": p.body, "deep": p.deep, "ink": p.ink}
	if d.shade:
		_shade = GwStormLayer.make(self, GwStormMesh.of(&"glow"), GwStorm.CRACK, CAP, {"ink": p.deep.lerp(p.ink, 0.3)})
	if d.crack > 0.0:
		_cracks = GwStormLayer.make(self, GwStormMesh.of(&"crack"), GwStorm.CRACK, CAP, {"gold": p.deep, "deep": p.deep, "hot": p.body, "ink": p.ink})
	if d.waves > 0:
		_waves = GwStormLayer.make(self, BossHitMesh.wave(), WAVE, CAP, cols.merged({"thick": d.wave_thick, "run": d.wave_time}))
	if d.dust > 0:
		_strand = RopeStrand.new()
		_dust = Node2D.new()
		var m := ShaderMaterial.new()
		m.shader = DUST
		m.set_shader_parameter("noise_tex", InkNoise.texture())
		_dust.material = m
		_dust.draw.connect(_draw_dust)
		_dust.visible = false
		add_child(_dust)
	if d.crown:
		_crown = GwStormLayer.make(self, BossHitMesh.crown(), CROWN, CAP, cols.merged({"rise": d.rise, "fly": d.fly, "from": d.from,
			"squash": d.squash, "reach": d.reach, "fingers": d.fingers, "crumble": d.crumble, "sticky": d.sticky}))
	if d.jets:
		_jets = GwStormLayer.make(self, BossHitMesh.jets(), JET, CAP, cols.merged({"rise": d.rise, "fly": d.fly, "trail": d.trail,
			"thick": d.thick, "from": d.from, "squash": d.squash, "reach": d.reach, "sticky": d.sticky}))
	if d.chips:
		_chips = GwStormLayer.make(self, BossHitMesh.chips(), CHIP, CAP, {"dark": d.chip_dark, "light": d.chip_light, "ink": p.ink, "size": d.chip_size,
			"longer": d.chip_long, "rise": d.chip_rise, "fly": d.chip_fly, "from": d.chip_from, "squash": d.squash})


## late = 이만큼 뒤에 시작 (초).
func hit(at: Vector2, radius: float, inner: float = 0.0, late: float = 0.0) -> void:
	global_transform = Transform2D.IDENTITY  # 자리는 전장 좌표 (움직이는 몸의 자식이어도)
	var xf := Transform2D(0.0, Vector2(radius, radius), 0.0, at)
	if _shade:
		_shade.put(Transform2D(0.0, Vector2(radius, radius * d.squash) * d.shade_k, 0.0, at), _now, -late, 0, 3.0, d.shade_life, d.shade_life)
	if _cracks:
		_cracks.put(Transform2D(0.0, Vector2(radius, radius * GwStorm.SQUASH) * d.crack, 0.0, at), _now, -late,
			VfxRng.range_i(0, int(GwStormMesh.SETS[&"crack"]) - 1), 0.0, d.crack_life, d.crack_life)
	if _dust:
		_puffs.append(Vector4(at.x, at.y, radius, _now + late - EARLY))
		_dust.visible = true
	if _crown:  # z = 씨앗: 자리마다 손가락이 다르다
		_crown.put(xf, _now, EARLY - late, 0, VfxRng.f(), d.life, d.life)
	if _jets:
		_jets.put(xf, _now, EARLY - late, VfxRng.range_i(0, BossHitMesh.SETS - 1), 0.0, d.life, d.life)
	if _chips:
		_chips.put(xf, _now, EARLY - late, VfxRng.range_i(0, BossHitMesh.SETS - 1), 0.0, 1.0, 1.0)
	for i in (d.waves if _waves else 0):
		_waves.put(xf, _now, -d.wave_gap * i - late, (VfxRng.range_i(0, 3) + i) % BossHitMesh.SETS, clampf(inner / radius, 0.02, 0.9) if d.wave_from_inner else 0.02,
			d.life, d.life)


## 먼지: 맞는 순간 가장 밝고 빽빽하게 확 밀려나고, 식으며 넓게 옅어진다. 뭉치마다 밑에 짙은 그늘을 먼저 깔아 밝은 바닥에서도 덩이로 읽힌다
## (밝은 먼지만 두면 모래 바닥에 묻히고 센 순간이 없었다, 이름 모르는 눈 12-25). 몇 자리가 함께 터져도 그리기 하나 (네모는 RopeStrand.puff, 칠은 boss_hit_dust).
func _draw_dust() -> void:
	_strand.clear()
	var p := d.palette
	for low: bool in [true, false]:  # 그늘을 다 깐 뒤 밝은 것
		for h in _puffs:
			var k := (_now - h.w) / d.dust_time
			if k <= 0.0 or k >= 1.0:
				continue
			var out := ease(k, 0.22)
			var fade := d.dust_alpha * (1.0 - smoothstep(0.25, 1.0, k))
			for i in d.dust:
				var a := TAU * i / d.dust + fposmod(h.x * 0.37 + h.y * 0.21, TAU)
				var far := lerpf(d.from, d.reach, out) * (0.86 + 0.14 * sin(i * 2.4))
				var up := d.dust_rise * out * (0.7 + 0.3 * cos(i * 1.7))
				var at := Vector2(h.x, h.y) + Vector2(cos(a), sin(a) * d.squash) * far * h.z
				var px := h.z * d.dust_size * lerpf(0.75, 1.15, out) * (0.8 + 0.2 * sin(i * 3.7))
				if low:
					_strand.puff(at + Vector2(0, px * 0.16), px * 1.18, Color(p.deep.lerp(p.ink, 0.35), fade * 0.5))
				else:
					var warm := p.core.lerp(p.hot, 0.45 * (1.0 - smoothstep(0.0, 0.2, k))).lerp(p.body, smoothstep(0.2, 0.8, k))
					_strand.puff(at - Vector2(0, h.z * up + px * 0.1), px, Color(warm, fade * 0.62))  # 겹쳐서 한 구름으로 (진하면 낱낱의 솜뭉치로 보였다)
	_strand.flush(_dust)


func layers() -> Array[GwStormLayer]:
	var out: Array[GwStormLayer] = []
	for l: GwStormLayer in [_shade, _cracks, _waves, _crown, _jets, _chips]:
		if l:
			out.append(l)
	return out


func _process(delta: float) -> void:
	_now += delta
	global_transform = Transform2D.IDENTITY
	for l in layers():
		l.tick(_now)
	if _dust and _dust.visible:
		_puffs = _puffs.filter(func(h: Vector4) -> bool: return _now - h.w < d.dust_time)
		_dust.visible = not _puffs.is_empty()
		_dust.queue_redraw()
