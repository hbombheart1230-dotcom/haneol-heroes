class_name BossHitFx
extends Node2D
## 대장 기술이 맞는 순간 (30, BossHitData): 같은 그림을 둥글게 찍던 덩어리 대신 그물 + 셰이더 + 던진 물체 셈.
## 겹마다 그리기 한 번 (GwStormLayer를 그대로 씀) — 표시 여덟이 한꺼번에 터져도 수는 같다. 자료 하나에 노드 하나, 적들과 같은 층의 맨 아래. 모두 몸 아래 (영웅과 적을 덮지 않게). 난수는 VfxRng, 판정은 읽기만.

const JET := preload("res://shaders/boss_hit_jet.gdshader")
const PEAK := preload("res://shaders/boss_hit_peak.gdshader")
const CROWN := preload("res://shaders/boss_hit_crown.gdshader")
const CHIP := preload("res://shaders/boss_hit_chip.gdshader")
const WAVE := preload("res://shaders/boss_hit_wave.gdshader")
const DUST := preload("res://shaders/boss_hit_dust.gdshader")
const PRESS := preload("res://shaders/boss_hit_press.gdshader")
const SHOT := preload("res://shaders/boss_hit_shot.gdshader")
const CAP := 16
const BAND_R := 0.62  ## 띠에서 하나의 반지름 ÷ 띠 폭
const BAND_ROLL := 0.14  ## 띠의 처음에서 끝까지 솟는 틈 (초)
const WALL := 0.85  ## 둘러 솟는 막만 조금 누른다: 온전한 원이면 바닥이 아니라 벽처럼 서 보인다 (떨어지는 자리는 온전한 원, 막 끝은 1.1배라 판정의 9할 넘게 닿음)
const DARK := 0.05  ## 맞기 이만큼(초) 앞서 바닥이 어두워진다 (셰이더의 그늘이 다 드는 시간)
const EARLY := 0.045  ## 맞는 순간 이미 솟아 있게 (초)

var d: BossHitData
var bursts := 0  # 지금까지 터진 수 (StrikeLift: 이번에 터진 것인가)
var _now := 0.0
var _jets: GwStormLayer
var _crown: GwStormLayer
var _shade: GwStormLayer
var _cracks: GwStormLayer
var _chips: GwStormLayer
var _waves: GwStormLayer
var _dust: Node2D
var _strand := RopeStrand.new()
var _puffs: Array[Vector4] = []  # 먼지: 자리, 반지름, 시작 때
var _shots: GwStormLayer
var _peak: GwStormLayer
var _light: GwStormLayer
var _braces: Dictionary = {}  # 예고 중인 적마다 (중장은 노드를 함께 쓴다): id → {who 약한 참조, serial, r, dark = 이미 어둡게 했나}
var _press: GwStormLayer
var _fallen: Array = []  # 맞기 전에 떨어뜨려 둔 것 (drop_early)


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
	return fx.hits[v] == null or play(fx.hits[v] as BossHitData, at, radius, 0.0, body) != null


## 표시(BossMark)가 터질 때 표시에 걸린 맞는 순간 (BossMarkData.hit)을 그리고 true. 띠는 띠를 따라 차례로 솟는다.
static func marked(m: BossMarkData, at: Vector2, dir: Vector2, band_len: float, source: Enemy = null) -> bool:
	if m == null or m.hit == null:
		return false
	if m.shape != BossMarkData.Shape.BAND:
		BossHitExtra.mark(m.hit, at, m.radius, source)
		return true
	if band_len <= 1.0:  # 가려진 띠 (필살): 그리지 않는다
		return true
	if m.hit.surge:
		TideBandFx.play(m.hit, at, dir, band_len, m.band_width, source.global_position if is_instance_valid(source) else at + Vector2.UP)
		return true
	var spots := BossHitExtra.lane(m, at, dir, band_len, source, along(at, dir, band_len, m.band_width))
	var late := BossHitExtra.waits(spots, BossHitExtra.near(source, at)) if m.hit.shot_lead > 0.0 else PackedFloat32Array()
	for i in spots.size():
		play(m.hit, spots[i], m.band_width * (BAND_R if late.is_empty() else BossHitExtra.LEAD_R), 0.0, null, BAND_ROLL * i / spots.size() if late.is_empty() else late[i])
	return true


## 이 기술의 맞는 순간이 떨어지는 추의 바닥 자국까지 대신하나 (SlamWeight.land).
static func owns_floor(e: Enemy, a: EnemyAttackData) -> bool:
	var fx: EnemyFxSet = e.data.attack_fx if e.data else null
	var h := found(fx, "%s@%s" % [BossElementFx.move_id(a), e.data.id]) as BossHitData if e.data else null
	if h == null:
		h = found(fx, BossElementFx.move_id(a)) as BossHitData
	return h != null and h.own_floor


## 띠를 채우는 자리들 (순수, 시험용): 띠 밖으로 나가지 않고 CAP보다 하나 적게까지.
static func along(at: Vector2, dir: Vector2, length: float, width: float) -> PackedVector2Array:
	var r := width * BAND_R
	var n := clampi(ceili((length - 2.0 * r) / (r * 0.95)) + 1, 1, CAP - 1)
	var half := maxf(length * 0.5 - r, 0.0)
	var out := PackedVector2Array()
	for i in n:
		out.append(at + dir.normalized() * lerpf(-half, half, float(i) / maxi(n - 1, 1) if n > 1 else 0.5))
	return out


## 이 기술에 걸린 것 (예고의 어두워짐과 치는 순간이 같은 길로 찾는다).
static func pick(e: Enemy, a: EnemyAttackData, fx: EnemyFxSet) -> Resource:
	var h := found(fx, "%s@%s" % [BossElementFx.move_id(a), e.data.id])  # 군대 한 벌을 나눠 쓰는 중장: 같은 이름의 기술을 적마다 따로
	if h == null:
		h = found(fx, BossElementFx.move_id(a))
	if h == null:  # 이름 없는 이어치기는 제 맞닿음 그림으로 찾는다
		h = found(fx, a.impact_vfx)
	if h == null and a.kind == EnemyAttackData.Kind.SLAM and a.marks and a.marks.hit and not a.marks.hit.surge:  # 한가운데도 양옆 표시와 같은 것으로 (뽑기로 나오는 비)
		h = a.marks.hit
	return h


## 치는 순간 (BossElementFx.burst): 기술 이름에 걸린 것이 붓 획이면 그 획, 아니면 맞는 순간.
static func strike(e: Enemy, a: EnemyAttackData, fx: EnemyFxSet) -> bool:
	if fx == null:
		return false
	if a.leap and a.leap_land_vfx and fx.hits.has(a.leap_land_vfx):  # 착지(EnemyLeap.land)가 이미 그렸다
		return true
	var h := pick(e, a, fx)
	var f := Feedback.instance
	var tier := FxWeightData.tier_of(e, a)
	if a.kind == EnemyAttackData.Kind.CONE:  # 중장의 베기: 무기마다 다른 벤 자국 (이름 없는 부채꼴도), 휘두를 때마다 반대쪽으로
		var cut := blade(fx, e.data.id, a.angle_degrees)
		if cut and f and f.fx and not (fx.element_set() and fx.element_set().own_cone):
			return BladeCutFx.cone(f.fx, cut, e.global_position, -e.attack.aim_dir if a.angle_degrees >= 360.0 else e.attack.aim_dir, a.radius,
				a.angle_degrees, 1.0 if e.attack.windup_serial % 2 == 0 else -1.0, tier) != null
	if h == null or f == null or f.fx == null:
		return false
	if h is BossHitData:
		h = FxWeightData.data().hit(h as BossHitData, tier)
	if h is ElementStrokeData and a.kind == EnemyAttackData.Kind.SLAM:  # 손바닥이 둥근 자리를 쓸고 간 세 줄 (오이당 앞발). "기술 이름+"에 걸린 것은 손 앞머리에서 튀어 오른다
		return PawSwipeFx.strike(e, a, h, found(fx, BossElementFx.move_id(a) + "+") as BossHitData, tier)
	if h is BladeCutData:  # 무기가 지나간 길. 한 바퀴(꼬리 휘두르기)도 겨눈 쪽 그대로: 길의 처음은 겨눈 쪽의 반대 = 등 뒤, 영웅은 길의 한가운데 (39: 뒤집으면 영웅 앞에서 시작해 절반이 몸 뒤에 숨었다)
		return BladeCutFx.cone(f.fx, h, e.global_position, e.attack.aim_dir, a.radius, a.angle_degrees,
			float(a.sweep_side) if a.sweep_side != 0 else 1.0, tier) != null
	if h is ElementStrokeData:
		var side := float(a.sweep_side) if a.sweep_side != 0 else 1.0
		return not ElementStrokeFx.cone(f.fx, h, e.global_position, -e.attack.aim_dir if a.angle_degrees >= 360.0 else e.attack.aim_dir,
			a.radius, a.angle_degrees, side, tier if e.data.is_boss else 0).is_empty()
	if a.length > 1.0 and (a.kind == EnemyAttackData.Kind.CHARGE or a.kind == EnemyAttackData.Kind.THRUST):  # 길을 따라 잇달아
		var ax := a.long_axis(e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position, e.attack.aim_dir)
		return BossHitExtra.road(h, ax, tier, run(h, ax[0], ax[1], float(ax[2]), FxWeightData.data().again(tier) > 0)) != null
	var at := spot(e, a, h as BossHitData)
	var n := play(h, at, a.radius, a.ring_inner, e)
	BossHitExtra.after(n, h as BossHitData, e, at, a.radius, a.ring_inner, tier)
	return n != null


## 중장 무기의 벤 자국 (순수, 시험용): 한 바퀴 도는 베기는 도는 획으로.
static func blade(fx: EnemyFxSet, id: StringName, deg: float) -> BladeCutData:
	var cut := found(fx, "cone@%s" % id) as BladeCutData
	return cut.spin if cut and cut.spin and deg >= 360.0 else cut


## 이 공격의 그림이 터지는 자리: 맞는 자리, 또는 자료가 고르면 (BossHitData.at) 세운 것이 꽂힌 점.
static func spot(e: Enemy, a: EnemyAttackData, h: BossHitData) -> Vector2:
	var at := e.attack.target_point if a.kind == EnemyAttackData.Kind.SLAM and not a.leap else e.global_position
	if h != null and h.at == 0 and a.spawn_on_strike and a.spawn_toward_px > 0.0:
		at = EnemyActions.plant_base(e, a)
	return at


## 예고 시작 (BossElementFx.windup): 봉우리가 있는 기술이면 맞기 직전에 바닥을 어둡게 할 준비.
static func brace(e: Enemy) -> void:
	var a := e.attack.data if e.attack else null
	var fx := e.data.attack_fx if e.data else null
	if a and fx:
		BossHitExtra.arm(e)
	if a == null or fx == null or a.leap or a.radius <= 1.0 or EliteBrush.brush(e, a) != null:  # 제 붓 획을 긋는 정예·중장: 옛 그늘(누런 널 색)도 없음
		return
	var h := pick(e, a, fx) as BossHitData
	h = FxWeightData.data().hit(h, FxWeightData.tier_of(e, a)) if h else null
	var n := seat(h, e) if h and h.peak > 0.0 and h.shade else null
	if n:
		n.expect(e, a.radius)


## body = 친 대장: 큰 발밑 그늘·늪 위, 몸 그림 아래에 (거인의 그늘이 넓어 바닥 층에 두면 다 묻혔다). 없으면 적들과 같은 층의 맨 아래.
static func play(data: BossHitData, at: Vector2, radius: float, inner: float = 0.0, body: Enemy = null, wait: float = 0.0) -> BossHitFx:
	var n := seat(data, body) if radius > 1.0 else null
	if n:
		n.hit(at, radius, inner, wait, body)
	return n


## 이 적의 예고가 끝나면 radius 자리가 맞는다.
func expect(e: Enemy, radius: float) -> void:
	_braces[e.get_instance_id()] = {"who": weakref(e), "serial": e.attack.windup_serial, "r": radius, "dark": false}
	set_process(true)


## 길 a → b를 폭 wide로 달림: 발굽이 잇달아 디디며 튄다 (BossHitData.step_px). 달리는 몸에 붙이지 않는다 — 붙이면 디딘 자리가 몸을 따라 미끄러진다.
static func run(data: BossHitData, a: Vector2, b: Vector2, wide: float, more: bool = false) -> BossHitFx:
	var n := seat(data) if wide > 1.0 else null
	if n:
		for s in BossHitSteps.steps(data, a, b, wide):
			n.hit(Vector2(s.x, s.y), BossHitSteps.step_radius(data, wide), 0.0, s.z)
			if more:  # 4단계: 디딘 자리마다 한 겹 더
				n.hit(Vector2(s.x, s.y), BossHitSteps.step_radius(data, wide) * FxWeightData.data().again_radius, 0.0, s.z)
	return n


## 이 자료의 노드를 제 층에 (없으면 만든다).
static func seat(data: BossHitData, body: Enemy = null) -> BossHitFx:
	var f := Feedback.instance
	if data == null or data.palette == null or f == null or f.fx == null or not f.fx.is_inside_tree():
		return null
	var on_boss := body != null and body.is_inside_tree() and body.data != null and body.data.is_boss
	var host: Node = body if on_boss else (f.fx.get_parent().get_node_or_null(^"EnemySpawner") if f.fx.get_parent() else null)
	if host == null:
		host = f.fx
	var n := host.get_node_or_null(NodePath(_name_of(data))) as BossHitFx
	if n == null:
		n = make(data)
		n.z_index = data.z
		host.add_child(n)
	if on_boss:
		host.move_child(n, 0)
	else:
		below_bodies(host, n)
	return n


## 장판·예고 위, 첫 적 아래로 (장판은 늘 맨 앞에 끼어들어 FxLayer에 두면 늪과 침 웅덩이가 덮었다).
static func below_bodies(host: Node, n: Node) -> void:
	for c in host.get_children():
		if c is Enemy:
			if n.get_index() > c.get_index():
				host.move_child(n, c.get_index())
			return


## 판 시작 예열 (FxWarmupLayer): 모든 겹을 켠 자료 하나로 아주 작게 한 번 — 셰이더와 그물은 자료가 달라도 같다.
static func warm(parent: Node) -> void:
	var all := BossHitData.new()
	all.palette = FlowPaletteData.new()
	all.crown = true
	all.chips = true
	all.crack = 1.0
	all.waves = 1
	all.dust = 1
	all.shots = 1
	all.peak = 1.0
	all.press = true
	BossHitMesh.shards(); var n := make(all)
	parent.add_child(n)
	var wet := BossHitData.new()  # 다른 그물을 쓰는 것: 젖은 진흙, 뜨거운 금
	wet.palette = all.palette
	wet.jets = false
	wet.chips = true
	wet.chip_soft = 1.0
	wet.crack = 1.0
	wet.crack_hot = true
	var w := make(wet)
	n.add_child(w)  # 예열 층에서는 셰이더 하나에 노드 하나로 센다
	w.hit(Vector2.ZERO, 1.5)
	n.hit(Vector2.ZERO, 1.5)  # 부모(예열 층)의 옅음만 — 더 옅게 하면 엔진이 아예 안 그린다 (0.007 아래). 대신 아주 작게


func _ready() -> void:
	var p := d.palette
	var cols := {"hot": p.hot, "core": p.core, "body": p.body, "deep": p.deep, "ink": p.ink}
	if d.press:
		_press = GwStormLayer.make(self, BossHitMesh.disc(), PRESS, d.slots, cols.merged({"run": d.press_run, "wide": d.press_wide, "cracks": d.press_cracks,
			"soft": d.press_soft, "fleck": d.press_fleck}))
	if d.shade:
		_shade = GwStormLayer.make(self, GwStormMesh.of(&"glow"), GwStorm.CRACK, d.slots, {"ink": p.core if d.shade_lit else p.deep.lerp(p.ink, 0.3)})
	if d.crack > 0.0:
		var own := d.crack_color.a > 0.0
		_cracks = GwStormLayer.make(self, GwStormMesh.of(&"big_crack" if d.crack_hot else &"crack"), GwStorm.CRACK, d.slots,
			{"gold": p.core, "deep": p.body, "hot": p.hot, "ink": p.ink, "core": 1.0} if d.crack_hot else {"gold": d.crack_color if own else p.deep, "deep": d.crack_color if own else p.deep,
				"hot": d.crack_color if own else p.body, "ink": d.crack_color.darkened(0.45) if own else p.ink})
	if d.waves > 0:
		_waves = GwStormLayer.make(self, BossHitMesh.wave(), WAVE, d.slots, cols.merged({"thick": d.wave_thick, "run": d.wave_time}))
	if d.dust > 0:
		_dust = Node2D.new()
		var m := ShaderMaterial.new()
		m.shader = DUST
		m.set_shader_parameter("noise_tex", InkNoise.texture())
		_dust.material = m
		_dust.draw.connect(BossHitExtra.draw_dust.bind(self))
		add_child(_dust)
	if d.crown:
		_crown = GwStormLayer.make(self, BossHitMesh.crown(), CROWN, d.slots, cols.merged({"rise": d.rise, "fly": d.fly, "from": d.from,
			"squash": d.squash * WALL, "reach": d.reach, "fingers": d.fingers, "crown_to": d.crown_to, "crumble": d.crumble, "sticky": d.sticky, "cool": d.cool}))
	if d.jets:
		_jets = GwStormLayer.make(self, BossHitMesh.jets(), JET, d.slots, cols.merged({"rise": d.rise, "fly": d.fly, "trail": d.trail,
			"thick": d.thick, "from": d.from, "squash": d.squash, "reach": d.reach, "sticky": d.sticky, "cool": d.cool}))
	if d.chips:
		_chips = GwStormLayer.make(self, BossHitMesh.shards() if d.chip_shard else BossHitMesh.chips(d.chip_soft > 0.0), CHIP, d.slots, {"dark": d.chip_dark, "light": d.chip_light, "shard": float(d.chip_shard), "ink": d.chip_edge if d.chip_edge.a > 0.0 else p.ink, "size": d.chip_size,
			"longer": d.chip_long, "rise": d.chip_rise, "fly": d.chip_fly, "from": d.chip_from, "reach": d.chip_reach, "squash": d.squash, "cool": d.cool, "soft": d.chip_soft})
	if d.peak > 0.0:
		_light = GwStormLayer.make(self, GwStormMesh.of(&"glow"), GwStorm.CRACK, d.slots, {"gold": p.core, "deep": p.body})
		_peak = GwStormLayer.make(self, GwStormMesh.of(&"glow"), PEAK, d.slots, cols.merged({"fill": d.fill, "span": d.peak_time}))
		move_child(_light, _shade.get_index() + 1 if _shade else (_press.get_index() + 1 if _press else 0))  # 그늘 → 빛 → 봉우리 → 막·줄기·조각
		move_child(_peak, _light.get_index() + 1)
	if d.shots > 0:
		_shots = GwStormLayer.make(self, BossHitMesh.shots(), SHOT, d.slots, {"kind": d.shots, "dark": d.shot_dark, "light": d.shot_light, "feather": p.core,
			"ink": p.ink, "tall": d.shot_tall, "wide": d.shot_wide, "lean": d.shot_lean, "order": float(d.shot_lead > 0.0), "scatter": d.shot_scatter, "squash": d.squash})


## wait = 이만큼(초) 뒤에 솟는다 (띠를 따라 차례로). by = 친 적: 그 적이 미리 어둡게 해 두었으면 그늘을 또 깔지 않는다.
func hit(at: Vector2, radius: float, inner: float = 0.0, wait: float = 0.0, by: Enemy = null) -> void:
	_steady()
	bursts += 1
	set_process(true)
	var xf := Transform2D(0.0, Vector2(radius, radius), 0.0, at)
	var was: Dictionary = _braces.get(by.get_instance_id(), {}) if by else {}
	if by:
		_braces.erase(by.get_instance_id())
	if _press:
		_press.put(Transform2D(0.0, Vector2(radius, radius) * d.press_reach, 0.0, at), _now, EARLY - wait, 0, VfxRng.f(), d.life, d.life)
	if _shade and not (was.get("dark", false) and int(was["serial"]) == by.attack.windup_serial):
		_shade.put(Transform2D(0.0, Vector2(radius, radius * d.squash), 0.0, at), _now, DARK - wait if d.peak > 0.0 else -wait, 0, 3.0, d.shade_life, d.shade_life)
	if _peak:
		var r := radius * d.peak
		_light.put(Transform2D(0.0, Vector2(r, r * d.squash) * 1.9, 0.0, at), _now, -wait, 0, 2.0, d.peak_time + 0.08, d.peak_time + 0.08)
		_peak.put(Transform2D(0.0, Vector2(r, r * d.squash), 0.0, at), _now, -wait, 0, VfxRng.f(), d.peak_time + 0.01, d.peak_time + 0.01)
	if _cracks:
		_cracks.put(Transform2D(0.0, Vector2(radius, radius * d.squash) * d.crack, 0.0, at), _now, d.crack_early - wait,
			VfxRng.range_i(0, int(GwStormMesh.SETS[&"big_crack" if d.crack_hot else &"crack"]) - 1), 1.0 if d.crack_hot else 0.0, d.crack_life, d.crack_life)
	if _dust:
		_puffs.append(Vector4(at.x, at.y, radius, _now + wait - EARLY))
		_dust.visible = true
	if _crown:  # z = 씨앗: 자리마다 손가락이 다르다
		_crown.put(xf, _now, EARLY - wait, 0, VfxRng.f(), d.life, d.life)
	if _jets:
		_jets.put(xf, _now, EARLY - wait, VfxRng.range_i(0, BossHitMesh.SETS - 1), 0.0, d.life, d.life)
	if _chips:
		_chips.put(xf, _now, EARLY - wait, VfxRng.range_i(0, BossHitMesh.SETS - 1), 0.0, d.chip_life, d.chip_life)
	for i in (d.waves if _waves else 0):
		_waves.put(xf, _now, -wait - d.wave_gap * i, (VfxRng.range_i(0, 3) + i) % BossHitMesh.SETS, clampf(inner / radius, 0.02, 0.9) if d.wave_from_inner else 0.02,
			d.life, d.life)
	if _shots and not _took(at):
		_shots.put(xf, _now, EARLY - wait, VfxRng.range_i(0, BossHitMesh.SETS - 1), 0.0, d.shot_life, d.shot_life)


## 맞기 전에 떨어뜨린다 (BossHitExtra.Lead). age = 벌써 지난 초, 음수면 그만큼 뒤에. 돌려주는 것 = 거둘 때 쓸 표.
func drop_early(at: Vector2, radius: float, age: float) -> Array:
	_steady()
	set_process(true)
	var i := _shots._next
	_shots.put(Transform2D(0.0, Vector2(radius, radius), 0.0, at), _now, age, VfxRng.range_i(0, BossHitMesh.SETS - 1), 0.0, d.shot_life, d.shot_life)
	_fallen.append([at, i, false, _shots.data[i]])  # 자리, 칸, 맞았나, 칸의 표시
	return _fallen[-1]


## 여기 이미 떨어져 있나 (맞는 순간 또 떨어뜨리지 않게).
func _took(at: Vector2) -> bool:
	var got := false
	for f: Array in _fallen.filter(func(a: Array) -> bool: return (a[0] as Vector2).distance_to(at) <= BossHitExtra.SLIP and _shots.holds(a[1], a[3])):
		f[2] = true
		got = true
	return got


func layers() -> Array[GwStormLayer]:
	var out: Array[GwStormLayer] = []
	for l: GwStormLayer in [_press, _shade, _light, _peak, _cracks, _waves, _crown, _jets, _chips, _shots]:
		if l:
			out.append(l)
	return out


func _process(delta: float) -> void:
	_now += delta
	_steady()
	var live := 0
	for l in layers():
		l.tick(_now)
		live += l.live()
	if _dust:
		_puffs = _puffs.filter(func(h: Vector4) -> bool: return _now - h.w < d.dust_time)
		_dust.visible = not _puffs.is_empty()
		_dust.queue_redraw()
		live += _puffs.size()
	_darken()
	set_process(live > 0 or not _braces.is_empty())


## 예고 끝 DARK초 (늦게 치기의 한 박자까지 센 뒤): 맞을 자리가 먼저 어두워진다. 예고가 끊기거나 새 예고로 바뀌면 놓아 준다.
func _darken() -> void:
	for id: int in _braces.keys():
		var b: Dictionary = _braces[id]
		var e := (b["who"] as WeakRef).get_ref() as Enemy
		if e == null or e.attack == null or e.attack.windup_serial != int(b["serial"]) or e.attack.state == EnemyAttack.State.READY:
			_braces.erase(id)
		elif not b["dark"] and EnemyAttackPhase.strike_left(e.attack) <= DARK:
			var r := float(b["r"])
			_shade.put(Transform2D(0.0, Vector2(r, r * d.squash), 0.0, spot(e, e.attack.data, d)), _now, 0.0, 0, 3.0, d.shade_life + DARK, d.shade_life + DARK)
			b["dark"] = true


## 움직이고 어두워지는 몸의 자식이어도 자리는 전장 좌표, 색은 제대로: 그물의 COLOR가 방향·높이라 몸의 modulate가 곱해지면 조각이 엉뚱한 데로 간다.
func _steady() -> void:
	global_transform = Transform2D.IDENTITY
	var m := (get_parent() as CanvasItem).modulate if get_parent() is Enemy else Color.WHITE
	modulate = Color(1.0 / maxf(m.r, 0.01), 1.0 / maxf(m.g, 0.01), 1.0 / maxf(m.b, 0.01), 1.0 / maxf(m.a, 0.01))
