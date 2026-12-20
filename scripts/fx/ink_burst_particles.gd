class_name InkBurstParticles
extends GPUParticles2D
## 먹 부스러기·물보라 (12-16 사용자 고름 '라'): 한 번 터지고 사라지는 GPUParticles2D. 붓 튀김 그림, 순신 쪽빛 먹, 위에서 본 바닥이라 중력 없이 감속.
## 층은 ImpactExtras가 정한다 (적 아래). 공정 재질은 종류마다 하나만 만들어 나눠 쓴다 (셰이더 한 번만).

static var _mats := {}
## 다시 쓰기 풀 (FxPool): 다 터진 입자는 숨겨 두었다가 다음 맞음에 다시 튼다 (12-18 큰 타격 프레임 튐).
## 풀은 입자 수(amount)마다 따로: 수를 바꾸면 엔진이 입자 버퍼를 다시 만들어 다시 쓰는 뜻이 없다.
const POOL_CAP := 64
var _fired := false
var _backstop: Timer


## size_k: 크기 배율 (세종 작은 먹 방울), amount: 수 (−1이면 데이터), tex: 그림 (없으면 d.part_tex 먹 튀김;
## 세종 별 부스러기 d.fleck_tex는 fleck 크기, 사임당 꽃잎 d.petal_tex는 먹 튀김 크기). 같은 공정 재질을 나눠 쓴다.
static func make(d: ImpactExtrasData, swing: bool, dir: Vector2, color: Color, size_k: float = 1.0, amount: int = -1,
		tex: Texture2D = null) -> InkBurstParticles:
	var n := amount if amount > 0 else (d.swing_amount if swing else d.hit_amount)
	var p := FxPool.take(pool_key(n)) as InkBurstParticles
	if p == null:
		p = InkBurstParticles.new()
		p.finished.connect(p._done)
	p.one_shot = true
	p.explosiveness = 0.9 if not swing else 0.6
	p.amount = n
	p.lifetime = d.swing_life if swing else d.hit_life
	p.texture = tex if tex else d.part_tex
	p.process_material = _mat(d, swing, size_k, tex != null and tex == d.fleck_tex)
	p.rotation = dir.angle()
	p.modulate = color  # 영웅마다 먹 색 (재질은 흰색 그대로 나눠 쓴다)
	p.local_coords = false
	p.emitting = false  # 장면에 들어간 뒤 켠다 — 들어가기 전에 켜면 finished가 안 와서 안 지워진다 (12-18 누수)
	return p


## 새로 만든 것은 장면에 들어갈 때, 풀에서 꺼낸 것은 놓는 쪽(attach)이 튼다.
func _ready() -> void:
	if not _fired:
		fire()


## 처음부터 한 번 터뜨린다. 뒷받침: finished가 어떤 까닭으로 안 와도 수명이 지나면 풀로 (퍼짐 + 수명 = 넉넉히 두 배 + 0.5초).
func fire() -> void:
	_fired = true
	visible = true
	restart()
	if _backstop == null:
		_backstop = Timer.new()
		_backstop.one_shot = true
		_backstop.timeout.connect(_done)
		add_child(_backstop)
	_backstop.start(backstop_time(lifetime))


## 다 터짐 (또는 뒷받침): 숨기고 풀로 (가득 차면 지움).
func _done() -> void:
	if not _fired:
		return
	_fired = false
	emitting = false
	visible = false
	if _backstop:
		_backstop.stop()
	FxPool.give(pool_key(amount), self, POOL_CAP)


static func pool_key(n: int) -> StringName:
	return StringName("ink_burst_%d" % n)


## world 아래 pos에 놓고 튼다: 새것이면 넣고(_ready가 튼다), 풀에서 꺼낸 것이면 옮기고 다시 튼다.
static func attach(world: Node, p: InkBurstParticles, pos: Vector2) -> void:
	if p.get_parent() == null:
		world.add_child(p)
	elif p.get_parent() != world:
		p.reparent(world, false)
	p.global_position = pos
	if not p._fired:
		p.fire()


## 뒷받침 지움 시각 (초): 한 번 터짐은 늦어도 수명 × 2 안에 다 진다.
static func backstop_time(life: float) -> float:
	return life * 2.0 + 0.5


static func _mat(d: ImpactExtrasData, swing: bool, size_k: float = 1.0, fleck: bool = false) -> ParticleProcessMaterial:
	var key := ("swing" if swing else ("fleck" if fleck else "hit")) + ("" if is_equal_approx(size_k, 1.0) else "_%.2f" % size_k)
	if _mats.has(key):
		return _mats[key]
	var m := ParticleProcessMaterial.new()
	m.particle_flag_disable_z = true
	m.direction = Vector3(1, 0, 0)
	m.spread = d.swing_spread_deg if swing else d.hit_spread_deg
	var sp := d.swing_speed if swing else d.hit_speed
	m.initial_velocity_min = sp.x
	m.initial_velocity_max = sp.y
	m.gravity = Vector3.ZERO
	m.damping_min = d.part_damping
	m.damping_max = d.part_damping
	var sz := d.fleck_size if fleck else d.hit_size
	m.scale_min = sz.x * size_k
	m.scale_max = sz.y * size_k
	m.angle_min = -180.0
	m.angle_max = 180.0
	var fade := Gradient.new()  # 먹 방울이 마르며 옅어진다
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = fade
	m.color_ramp = gt
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0.35))
	var ct := CurveTexture.new()
	ct.curve = shrink
	m.scale_curve = ct
	if swing:
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = 30.0
	_mats[key] = m
	return m
