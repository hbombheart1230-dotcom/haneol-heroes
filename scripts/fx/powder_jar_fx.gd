class_name PowderJarFx
extends Node2D
## 화약 항아리 (30 소다 간판, PowderJarData): 손에서 심지가 타다가 던져져 돌며 날아오고, 치는 순간 땅에 닿아 옹기가 조각으로 깨지며 그 틈에서 불이 터지고,
## 짙은 연기가 낮게 깔렸다 옅어진다. 남은 심지 = 남은 때 (늦게 치기까지 센 진짜 남은 때, EnemyAttack.strike_progress).
## 판정·예고·때는 읽기만. 그림 한 장도 안 쓴다: 옹기와 조각은 그물 하나, 불과 연기는 셰이더. 예고가 끊기면 떨어져 불 없이 깨진다.

const JAR := preload("res://shaders/powder_jar.gdshader")
const FIRE := preload("res://shaders/jar_fire.gdshader")
const SMOKE := preload("res://shaders/jar_smoke.gdshader")
const SPARK := preload("res://shaders/jar_spark.gdshader")
const META := &"powder_jar"
const OVER := 7  ## 몸 위 (심지와 같은 층)
const LAID := 0.42  ## 조각이 눕고 나면 몸 아래로
const POP := 0.025  ## 맞는 틀에 조각이 이미 벌어져 있게 (초)
const MOUTH := Vector3(0, 0, 1.24)
const JOINTS := 9
const STEP := 1.0 / 60.0
const WIDE := 11.0
const CORD := Color(0.93, 0.80, 0.66)
const FALL := 2400.0
const LEAN := 0.5  ## 돌 때 입이 휘도는 각 (곤두박질치면 밑동만 보이고, 입이 이쪽을 곧장 보면 공으로 읽힌다: 목과 입술이 옆으로 보이게)
const GLOW := 46.0  ## 심지 불의 반 크기

var d: PowderJarData
var boss: WeakRef
var broke := -1.0
var dud := false  ## 불 없이 깨짐
var _serial := 0
var _legs: LassoLegs
var _r := 0.0  # 치기까지 온 몫
var _clock := 0.0
var _debt := 0.0
var _at := Vector2.ZERO  # 옹기 가운데 (세계)
var _up := 0.0  # 땅에서 뜬 높이
var _v := 0.0
var _thrown := false
var _rot := Basis.IDENTITY
var _hand := Vector2.ZERO  # 손을 떠난 자리와 그때의 발밑 (떠난 뒤에는 손을 따라가지 않는다)
var _foot := Vector2.ZERO
var _jar: MeshInstance2D
var _shade: MeshInstance2D  # 땅 그늘 (몸 아래)
var _cord: Node2D
var _spark: MeshInstance2D
var _strand := RopeStrand.new()
var _rope: VerletRope
var _fire: MeshInstance2D
var _smoke: MeshInstance2D


## 예고 시작 (BossElementFx.windup). 이 기술에 항아리가 걸려 있지 않으면 null.
static func start(e: Enemy) -> PowderJarFx:
	var a := e.attack.data if e.attack else null
	var fx := e.data.attack_fx if e.data else null
	if a == null or fx == null or fx.element_set() == null or GameTime.clock.is_valid() or e.get_parent() == null:
		return null
	var look := fx.element_set().jars.get(BossElementFx.move_id(a)) as PowderJarData
	if look == null:
		return null
	var n := make(look)
	n.boss = weakref(e)
	n._serial = e.attack.windup_serial
	n._legs = LassoLegs.new(e)
	e.get_parent().add_child(n)
	n.global_position = Vector2.ZERO
	e.set_meta(META, n)
	e.get_parent().add_child(n._shade)
	BossHitFx.below_bodies(e.get_parent(), n._shade)
	n._fly()
	n._show()
	return n


static func make(look: PowderJarData) -> PowderJarFx:
	var n := PowderJarFx.new()
	n.d = look
	n.z_index = OVER
	n._cord = Node2D.new()
	n._cord.material = RopeStrand.material()
	n._cord.draw.connect(n._draw_cord)
	n._jar = _piece(PowderJarMesh.jar(), JAR, {"noise_tex": InkNoise.texture(), "part": PowderJarMesh.parts(), "px": look.px, "life": look.shard_life})
	n._shade = MeshInstance2D.new()
	n._shade.mesh = PowderJarMesh.shade()
	n._shade.material = n._jar.material
	n._spark = _piece(PowderJarMesh.quad(), SPARK, {"hot": look.palette.hot, "core": look.palette.core, "body": look.palette.body})
	n._spark.visible = false
	for c: Node in [n._jar, n._cord, n._spark]:
		n.add_child(c)
	return n


static func _piece(mesh: ArrayMesh, shader: Shader, with: Dictionary) -> MeshInstance2D:
	var m := MeshInstance2D.new()
	m.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for k: String in with:
		mat.set_shader_parameter(k, with[k])
	m.material = mat
	return m


## 치는 순간 (BossElementFx.burst). 던진 항아리가 있으면 true.
static func hit(e: Enemy, at: Vector2, radius: float) -> bool:
	var n := MetaRef.live(e, META) as PowderJarFx
	if n == null or n.broke >= 0.0:
		return false
	n.crack(at, radius)
	return true


## 옹기가 깨진다. lit = 불도 터진다.
func crack(at: Vector2, radius: float, lit: bool = true) -> void:
	var from := _legs.boss.global_position if _legs and is_instance_valid(_legs.boss) else at
	broke = 0.0
	dud = not lit
	_at = at
	_up = 0.0
	_cord.visible = false
	_spark.visible = false
	var m := _jar.material as ShaderMaterial
	m.set_shader_parameter("reach", radius * d.shard_reach * (1.0 if lit else 0.45))
	m.set_shader_parameter("push", (at - from).limit_length(1.0) * radius * 0.16)
	_play(&"mat_blunt", 1.7)
	if lit:
		_play(&"mat_fire", 0.8)
		BossHitFx.play(d.hit, at, radius)
		var pal := d.palette
		var salt := VfxRng.f()
		_smoke = _on_floor(PowderJarMesh.smoke(), SMOKE, {"puff_tex": PowderSmoke.pattern(), "life": d.smoke_life, "thick": d.smoke_thick, "seed": salt,
			"dark": d.smoke_dark, "light": d.smoke_light, "fire": pal.body}, at, radius)
		_fire = _on_floor(PowderJarMesh.fire(), FIRE, {"noise_tex": InkNoise.texture(), "life": d.fire_life, "reach": d.fire_reach, "seed": salt,
			"hot_col": pal.hot, "core_col": pal.core, "body_col": pal.body, "deep_col": pal.deep}, at, radius)
	_show()


## 불과 연기: 몸 아래 (영웅을 덮지 않게), 판정 반지름만큼.
func _on_floor(mesh: ArrayMesh, shader: Shader, with: Dictionary, at: Vector2, radius: float) -> MeshInstance2D:
	var n := _piece(mesh, shader, with)
	get_parent().add_child(n)
	n.global_transform = Transform2D(0.0, Vector2(radius, radius), 0.0, at)
	BossHitFx.below_bodies(get_parent(), n)
	return n


static func _play(sound: StringName, pitch: float) -> void:
	if Feedback.instance:
		Feedback.instance.play(sound, 0.0, pitch)


func _exit_tree() -> void:
	for n in [_fire, _smoke, _shade]:
		if is_instance_valid(n):
			n.queue_free()


func _process(delta: float) -> void:
	_clock += delta
	if broke >= 0.0:
		broke += delta
		if broke >= d.life():
			queue_free()
			return
		if broke >= LAID and z_index != 0:
			z_index = 0
			BossHitFx.below_bodies(get_parent(), self)
	else:
		_fly(delta)
	_debt = minf(_debt + delta, 0.1)
	while _debt >= STEP and broke < 0.0:
		_debt -= STEP
		_swing()
	_show()


## 손 → 포물선 → 과녁. 예고가 끊기면 그 자리에서 떨어진다.
func _fly(delta: float = 0.0) -> void:
	var e := boss.get_ref() as Enemy if boss else null
	var a := e.attack if e else null
	if dud or a == null or a.state != EnemyAttack.State.WINDUP or a.windup_serial != _serial:
		dud = true
		_v += FALL * delta
		var down := minf(_v * delta, _up)
		_at.y += down
		_up -= down
		if _up <= 0.5:
			crack(_at, d.px * 4.0, false)
		return
	_r = a.strike_progress()
	var k := flown(_r, d.throw_at)
	if not _thrown:
		_hand = _legs.hand()
		_foot = e.global_position
	var spot := path(_hand, a.target_point + Vector2(0, -d.px * 0.5), k, d.lift)
	if k > 0.0 and not _thrown:
		_thrown = true
		_play(&"e_swing", 0.8)
	_at = spot
	_up = maxf(_foot.lerp(a.target_point, k).y - spot.y - d.px * 0.5, 0.0)
	_rot = tumble(k, d.turns)


## 순수: 날아가는 옹기의 몸놀림 — 제 몸도 돌고 (물결무늬가 지나감), 기운 입이 한 바퀴 넘게 휘돈다 (심지가 채찍처럼).
static func tumble(k: float, turns: float) -> Basis:
	var up := Vector3(0, 0, 1)
	var round := TAU * turns * k
	var on := smoothstep(0.0, 0.2, k)
	return Basis(up, round) * Basis(Vector3(1, 0, 0), -LEAN * on) * Basis(up, round * 0.7)


## 순수: 손을 떠난 뒤의 몫 (0 = 아직 손, 1 = 땅).
static func flown(r: float, throw_at: float) -> float:
	return clampf((r - throw_at) / maxf(1.0 - throw_at, 0.01), 0.0, 1.0)


## 순수: 포물선 위의 자리.
static func path(from: Vector2, to: Vector2, k: float, lift: float) -> Vector2:
	return from.lerp(to, k) - Vector2(0.0, 4.0 * lift * k * (1.0 - k))


## 순수: 남은 심지 (px).
static func fuse_left(r: float, full: float) -> float:
	return full * clampf(1.0 - r, 0.0, 1.0)


## 옹기 자리의 점 → 세계.
func _point(p: Vector3) -> Vector2:
	return _at + SteelTrapMesh.flat(_rot * p) * d.px


func _swing() -> void:
	var mouth := _point(MOUTH)
	var out := _point(MOUTH * 1.6) - mouth
	if _rope == null:
		_rope = VerletRope.new()
		_rope.reset(mouth, mouth + Vector2(4, d.fuse), JOINTS)
		_rope.damping = 0.94
	_rope.set_length(maxf(fuse_left(_r, d.fuse), 3.0))
	_rope.step(STEP, mouth, mouth)
	_rope.points[1] = _rope.points[1].lerp(mouth + out.normalized() * _rope.seg, 0.7)  # 마개에서 곧게 나온다
	_rope.points = taut(_rope.points, _rope.seg)


## 순수: 손 쪽부터 마디를 seg까지로 — 빨리 나는 옹기에 끌려 늘어나면 남은 심지가 남은 때보다 길어 보인다.
static func taut(pts: PackedVector2Array, seg: float) -> PackedVector2Array:
	var out := pts.duplicate()
	for i in range(1, out.size()):
		out[i] = out[i - 1] + (out[i] - out[i - 1]).limit_length(seg)
	return out


func _show() -> void:
	_jar.position = _at
	if _shade.is_inside_tree():
		_shade.global_position = _at
	var m := _jar.material as ShaderMaterial
	m.set_shader_parameter("rot", _rot)
	m.set_shader_parameter("up", _up)
	m.set_shader_parameter("broke", broke + POP if broke >= 0.0 else broke)
	if broke < 0.0:
		m.set_shader_parameter("glow", smoothstep(0.55, 1.0, _r) * (0.8 + 0.2 * sin(_clock * 43.0)))
		_cord.queue_redraw()
		_spark.visible = _rope != null and not dud
		if _rope:
			var grow := lerpf(1.0, 1.6, _r * _r)
			_spark.transform = Transform2D(0.0, Vector2.ONE * GLOW * grow, 0.0, _rope.points[-1])
			var s := _spark.material as ShaderMaterial
			s.set_shader_parameter("t", floorf(fposmod(_clock * lerpf(20.0, 40.0, _r), 900.0)))
			s.set_shader_parameter("beat", 0.85 + 0.15 * sin(_clock * 41.0))
		return
	m.set_shader_parameter("hot", 0.0 if dud else 1.0 - smoothstep(0.03, 0.34, broke))
	for n: MeshInstance2D in [_fire, _smoke]:
		if is_instance_valid(n):
			var age := broke + 0.02  # 맞는 틀에 이미 벌어져 있게
			(n.material as ShaderMaterial).set_shader_parameter("age", age)
			n.visible = age < float((n.material as ShaderMaterial).get_shader_parameter("life"))


func _draw_cord() -> void:
	if _rope == null or dud:
		return
	_strand.clear()
	_strand.line(_rope.points, WIDE, CORD)
	_strand.flush(_cord)


## 판 시작 예열 (FxWarmupLayer): 네 셰이더와 그물을 아주 작게 한 번.
static func warm(parent: Node) -> void:
	var first: MeshInstance2D = null  # 예열 층에서는 셰이더 하나에 노드 하나로 센다: 나머지는 첫 옹기의 아이로
	for x: Array in [[PowderJarMesh.jar(), JAR, {"part": PowderJarMesh.parts(), "px": 1.0}],
			[PowderJarMesh.fire(), FIRE, {"age": 0.1}], [PowderJarMesh.smoke(), SMOKE, {"age": 0.3}], [PowderJarMesh.quad(), SPARK, {}]]:
		var n := _piece(x[0], x[1], x[2])
		(n.material as ShaderMaterial).set_shader_parameter("noise_tex", InkNoise.texture())
		if first:
			first.add_child(n)
		else:
			first = n
			parent.add_child(n)
