class_name RainCurtain
extends Node2D
## 먹비 장막 (묵포도도 비 개구리, EnemyAttackData.curtain_px): 반경 안에 들어온 영웅 투사체(Projectile — 문자탄·물결·글자)를
## 지운다. 적 탄·영웅 몸·근접은 지나간다. life초 뒤 걷힘. 원 안에만 먹비가 쏟아지고 바닥이 젖어 또렷이 (빨강 아님) — '영웅 막기'가 아니라
## 보이는 벽이다 (sejong_saimdang_2_3_mid_moves.md §5).

const RAIN := preload("res://shaders/ink_rain.gdshader")
const SPLASH := preload("res://data/vfx/hit/ink_splash.tres")
const SPREAD := 0.28  ## 젖은 바닥이 가운데에서 끝까지 번지는 초 (그림만, 탄은 처음부터 지운다)

var radius: float = 140.0
var life: float = 4.0
var erased: int = 0
var _age: float = 0.0
var _shots: Array = []
var _look: Polygon2D
## 처음 본 순간 장막 안이던 탄 (안에서 쏜 것은 지우지 않는다: 장막 곁 원거리 영웅이 아무것도 못 맞히던 것 — 독립 검토).
var _born_inside := {}


## 이 적이 지금 치면 장막이 설 자리.
static func spot_of(e: Enemy) -> Vector2:
	return e.global_position + e.attack.aim_dir * e.attack.data.curtain_px


static func spawn(parent: Node, at: Vector2, p_radius: float, p_life: float) -> RainCurtain:
	if parent == null:
		return null
	var c := RainCurtain.new()
	c.radius = p_radius
	c.life = p_life
	parent.add_child(c)
	c.global_position = at
	c._dress()
	return c


func _ready() -> void:
	get_tree().node_added.connect(_on_added)
	for n in get_parent().get_children():  # 이미 날고 있는 것 (탄은 적·장막과 같은 판 노드 아래)
		_on_added(n)


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_on_added):
		get_tree().node_added.disconnect(_on_added)


func _on_added(n: Node) -> void:
	if n is Projectile:
		_shots.append(n)


func _physics_process(delta: float) -> void:
	_age += delta
	if not (get_parent().get_child(0) is RainCurtain):  # 바닥 위, 예고와 적들 아래 (z -1이면 바닥 밑이라 안 보였다). 예고도 나올 때 맨 앞으로 오니 그 아래로 다시
		get_parent().move_child(self, 0)
	for i in range(_shots.size() - 1, -1, -1):
		if not is_instance_valid(_shots[i]) or (MetaRef.valid(_shots[i]) as Node).is_queued_for_deletion():
			_shots.remove_at(i)
			continue
		var s := MetaRef.valid(_shots[i]) as Node2D
		if not _born_inside.has(s):
			_born_inside[s] = s.global_position.distance_to(global_position) <= radius
		elif not bool(_born_inside[s]) and s.global_position.distance_to(global_position) <= radius:
			_born_inside.erase(s)
			s.queue_free()
			erased += 1
			_shots.remove_at(i)
	_show()
	if _age >= life:
		queue_free()


## 겉모습: 네모 하나에 셰이더 (장막 원 안에만 쏟아지는 먹 빗줄기 + 젖은 바닥), 내려앉을 때 먹물이 낮게 튄다.
func _dress() -> void:
	_look = Polygon2D.new()
	_look.polygon = PackedVector2Array([Vector2(-1, -1.7), Vector2(1, -1.7), Vector2(1, 1), Vector2(-1, 1)])
	_look.uv = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	_look.texture = InkNoise.texture()  # uv를 그림 크기 몫이 아니라 0~1로 쓰려고 아래에서 다시 맞춘다
	var px := _look.texture.get_size()
	_look.uv = PackedVector2Array(Array(_look.uv).map(func(u: Vector2) -> Vector2: return u * px))
	_look.scale = Vector2(radius, radius)
	var mat := ShaderMaterial.new()
	mat.shader = RAIN
	mat.set_shader_parameter("noise_tex", InkNoise.texture())
	_look.material = mat
	add_child(_look)
	_show()
	BossHitFx.play(SPLASH, global_position, radius)


func _show() -> void:
	var mat := _look.material as ShaderMaterial
	var seen := _age + BossHitExtra.LEAD  # 첫 빗줄기는 치기 전부터 떨어졌다: 치는 틀에 이미 젖어 있게
	mat.set_shader_parameter("age", seen)
	mat.set_shader_parameter("spread", ease(clampf(seen / SPREAD, 0.0, 1.0), 0.4))
	mat.set_shader_parameter("fade", clampf(minf(seen / 0.15, (life - _age) / 0.4), 0.0, 1.0))
