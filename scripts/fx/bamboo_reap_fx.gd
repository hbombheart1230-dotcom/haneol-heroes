class_name BambooReapFx
extends Node2D
## 잘리는 대숲 (30, BambooReapData): 대 전부가 그물 하나, 그리기 한 번. 솟고 베이고 넘어가는 셈은 shaders/bamboo_reap (나이만 넘긴다).
## 거는 곳 = BladeCutData.grove (대를 베는 그 벤 자국). 예고 시작에 서고(stand), 치는 순간 낫날이 도는 차례대로 베인다(cut).
## 적과 영웅의 몸보다 아래. 판정·예고는 읽기만, 난수는 VfxRng.

const SHADER := preload("res://shaders/bamboo_reap.gdshader")
const META := &"bamboo_reap"
const PARTS := 4  # 윗동 한 줄기의 토막 (넘어가며 휜다)
const HUNG := 11  # 우듬지에 달린 잎
const LOOSE := 4  # 뒤늦게 흩날리는 잎 (반은 닿을 때 튀어 오른다)
const PUFFS := 2  # 닿는 자리의 먼지
const FLAT := 0.62  # 바닥으로 누운 길이의 세로 눌림 (PilsalBambooFall과 같다)
const WITHER := 0.15
enum Part { SHADOW, STUMP, TOP, HUNG_LEAF, LOOSE_LEAF, DUST }

var data: BambooReapData
var side := -1.0
var _t := 0.0
var _hit := -1.0
var _gone := -1.0
var _draw_t := 0.2
var _who: WeakRef
var outer: BambooReapFx  # 어려움의 바깥 대숲
var _serial := 0
var feet := PackedVector2Array()
var talls := PackedFloat32Array()
var halves := PackedFloat32Array()
var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


## 예고 시작 (BossElementFx.windup): 이 기술의 벤 자국에 대숲이 걸려 있으면 둘레에 세운다.
static func stand(e: Enemy) -> BambooReapFx:
	var d := e.attack.data if e.attack else null
	var s := e.data.attack_fx.element_set() if e.data and e.data.attack_fx else null
	if d == null or s == null or d.kind != EnemyAttackData.Kind.CONE or e.get_parent() == null:
		return null
	var c := s.cut_for(BossElementFx.move_id(d), d)
	if c == null or c.grove == null:
		return null
	var sweep := float(d.sweep_side) if d.sweep_side != 0 else -1.0
	var h := HardFxData.data()
	var n := _raise(e, make(c.grove, d.radius * (h.grove_inner if HardFx.on() else 1.0), sweep))
	if HardFx.on():  # 어려움: 안에서 솟고, 바깥 대숲이 한 박자 뒤에
		var out := make(c.grove, d.radius, sweep)
		out._t = -h.grove_late
		out.visible = false
		n.outer = _raise(e, out)
	e.set_meta(META, n)
	return n


static func _raise(e: Enemy, n: BambooReapFx) -> BambooReapFx:
	n._who = weakref(e)
	n._serial = e.attack.windup_serial
	e.get_parent().add_child(n)
	n.global_position = e.global_position
	BossHitFx.below_bodies(e.get_parent(), n)
	return n


## 이 예고에 대가 서 있나 (BossElementFx.gather): 그러면 몸 둘레를 도는 장식은 안 그린다 — 대숲이 예고의 꾸밈이고, 둘이 겹치면 붉은 원이 묻힌다.
static func standing(e: Enemy) -> bool:
	var n := MetaRef.live(e, META) as BambooReapFx
	return n != null and n._hit < 0.0 and n._gone < 0.0 and n._held()


## 치는 순간 (BladeCutFx.strike): 서 있는 대를 낫날이 지나는 차례대로 벤다.
static func cut(e: Enemy, c: BladeCutData, at: Vector2, aim: Vector2) -> void:
	var n := MetaRef.live(e, META) as BambooReapFx if c.grove else null
	if n == null or n._hit >= 0.0 or n._gone >= 0.0:
		return
	n.reap(c, at - n.global_position, aim.angle())
	if is_instance_valid(n.outer):
		n.outer.reap(c, at - n.outer.global_position, aim.angle())


static func make(d: BambooReapData, radius: float, sweep: float) -> BambooReapFx:
	var n := BambooReapFx.new()
	n.data = d
	n.side = sweep
	n._plant(radius)
	var m := d.palette.material(SHADER)
	for k: String in ["stem_tex", "tint", "taper", "dull", "dust", "rest", "cut_px", "slope", "leaf_px", "rise", "beat", "slide", "fall", "fade", "stump", "leaves_time", "slide_px"]:
		m.set_shader_parameter(k, d.get(k))
	m.set_shader_parameter("side", sweep)
	m.set_shader_parameter("flatten", FLAT)
	m.set_shader_parameter("stem_rect", Vector4(d.stem_rect.position.x, d.stem_rect.position.y, d.stem_rect.size.x, d.stem_rect.size.y))
	n.material = m
	n._step()
	return n


func reap(c: BladeCutData, origin: Vector2, aim: float) -> void:
	_hit = 0.0
	_draw_t = c.draw
	var m := material as ShaderMaterial
	m.set_shader_parameter("origin", origin)
	m.set_shader_parameter("aim", aim)
	m.set_shader_parameter("start_k", c.start_k)
	m.set_shader_parameter("draw_t", c.draw)
	_step()


## 낫날이 이 대를 지나는 때 (순수, 시험용. 셰이더와 같은 식): BladeCutFx.at_time의 끝이 그 각에 닿는 초.
static func cut_time(foot: Vector2, aim: float, sweep: float, start_k: float, draw: float) -> float:
	var s := wrapf(sweep * (foot.angle() - aim), -PI, PI) / TAU + 0.5
	return draw * (1.0 - sqrt(clampf(1.0 - (s - start_k) / (1.0 - start_k), 0.0, 1.0)))


## 윗동이 넘어가는 쪽 (순수, 셰이더와 같은 식): 낫이 가는 쪽 + 바깥쪽. 곧은 위아래로는 안 넘어간다 (넘어가는 것이 안 보인다).
static func fall_dir(foot: Vector2, sweep: float) -> Vector2:
	var out := foot.normalized()
	var v := (Vector2(-out.y, out.x) * sweep * 0.8 + out * 0.55).normalized()
	v.y = minf(v.y, 0.4)  # 화면 아래쪽(보는 이 쪽)으로 넘어지면 눈앞에서 짧아져 구부러진 토막으로 보인다
	return Vector2(0.5 * (1.0 if v.x >= 0.0 else -1.0), v.y).normalized() if absf(v.x) < 0.5 else v.normalized()


func _plant(radius: float) -> void:
	var spots: Array[Vector3] = []
	for i in data.count:
		var a := TAU * (i + VfxRng.range_f(-0.15, 0.15)) / data.count
		var p := Vector2.from_angle(a) * radius * ((data.ring.x if i % 2 == 0 else data.ring.y) + VfxRng.range_f(-0.04, 0.04))
		var h := lerpf(data.tall.x, data.tall.y, VfxRng.f())
		if p.y > 0.0 and absf(p.x) < 90.0:  # 앞쪽에 선 대는 짧게: 몸 뒤로 비쳐 앞뒤가 뒤집혀 보이지 않게
			h = minf(h, maxf(p.y * 0.8, data.cut_px * 1.9))
		spots.append(Vector3(p.x, p.y, h))
	spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)  # 뒤에 선 대부터
	for s in spots:
		feet.append(Vector2(s.x, s.y))
		talls.append(s.z)
		halves.append(lerpf(data.half_px.x, data.half_px.y, VfxRng.f()))


func _process(delta: float) -> void:
	_t += delta
	visible = _t >= 0.0
	if _hit >= 0.0:
		_hit += delta
	elif _gone >= 0.0:
		_gone += delta
	elif not _held():
		_gone = 0.0
	if _hit > data.life(_draw_t) or _gone > WITHER:
		queue_free()
		return
	_step()


## 아직 이 예고 중인가 (끊기거나, 새 예고거나, 이 낫 말고 다른 그림이 대신 쳤으면 베이지 않고 도로 들어간다. 치는 순간은 cut이 먼저 온다).
func _held() -> bool:
	var e := _who.get_ref() as Enemy if _who else null
	return e != null and e.attack != null and e.attack.windup_serial == _serial and e.attack.state == EnemyAttack.State.WINDUP


func _step() -> void:
	var m := material as ShaderMaterial
	m.set_shader_parameter("age", _t)
	m.set_shader_parameter("hit", _hit)
	m.set_shader_parameter("gone", clampf(_gone / WITHER, 0.0, 1.0))


## 꼭짓점 = 밑동 자리 (한 줄기의 모든 점이 같다), UV = 줄기 안의 자리 (옆, 높이 px. 잎은 길이·폭의 몫), COLOR = (키 ÷ 256, 줄기 씨앗, 잎 씨앗 또는 굵기의 반 ÷ 32, 무엇 ÷ 8).
func _draw() -> void:
	_pts.clear()
	_uvs.clear()
	_cols.clear()
	_idx.clear()
	var leaf := PackedVector2Array([Vector2(0, -1), Vector2(1, -1), Vector2(0, 1), Vector2(1, 1)])
	var box4 := PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)])
	for i in feet.size():
		_quad(feet[i], Color(talls[i] / 256.0, 0.0, halves[i] / 32.0, Part.SHADOW / 8.0), box4)
	for i in feet.size():
		var stem := VfxRng.f()
		var h := talls[i] / 256.0
		var w := halves[i] + 1.5
		var thick := halves[i] / 32.0
		var lean := -signf(fall_dir(feet[i], side).x) * data.slope * w  # 벤 빗금: 넘어가는 쪽이 낮다
		_quad(feet[i], Color(h, stem, thick, Part.STUMP / 8.0), _slab(w, 0.0, data.cut_px, 0.0, lean))
		for k in PARTS:
			_quad(feet[i], Color(h, stem, thick, Part.TOP / 8.0), _slab(w, lerpf(data.cut_px, talls[i], float(k) / PARTS),
				lerpf(data.cut_px, talls[i], float(k + 1) / PARTS), lean if k == 0 else 0.0, 0.0))
		for k in HUNG:
			_quad(feet[i], Color(h, stem, (k + VfxRng.f()) / HUNG, Part.HUNG_LEAF / 8.0), leaf)
	for i in feet.size():
		for k in LOOSE:
			_quad(feet[i], Color(talls[i] / 256.0, VfxRng.f(), (k + VfxRng.f()) / LOOSE, Part.LOOSE_LEAF / 8.0), leaf)
		for k in PUFFS:
			_quad(feet[i], Color(talls[i] / 256.0, VfxRng.f(), (k + VfxRng.f()) / PUFFS, Part.DUST / 8.0), box4)
	var box := Rect2(Vector2.ZERO, Vector2.ZERO)  # 꼭짓점은 모두 밑동이라, 키와 넘어가는 길이만큼 넓혀 둔다 (밑동이 화면 밖이어도 윗동은 보이게)
	for f in feet:
		box = box.expand(f)
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, box.grow(data.tall.y + 80.0))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, _cols, _uvs)


static func _slab(w: float, y0: float, y1: float, lean0: float, lean1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-w, y0 - lean0), Vector2(w, y0 + lean0), Vector2(-w, y1 - lean1), Vector2(w, y1 + lean1)])


func _quad(foot: Vector2, c: Color, corners: PackedVector2Array) -> void:
	var n := _pts.size()
	for q in corners:
		_pts.append(foot)
		_uvs.append(q)
		_cols.append(c)
	_idx.append_array([n, n + 1, n + 2, n + 1, n + 3, n + 2])
