class_name RainCurtain
extends Node2D
## 먹비 장막 (묵포도도 비 개구리, EnemyAttackData.curtain_px): 반경 안에 들어온 영웅 투사체(Projectile — 문자탄·물결·글자)를
## 지운다. 적 탄·영웅 몸·근접은 지나간다. life초 뒤 걷힘. 둘레는 먹 빗줄기 + 붓 고리로 또렷이 (빨강 아님) — '영웅 막기'가 아니라
## 보이는 벽이다 (sejong_saimdang_2_3_mid_moves.md §5).

var radius: float = 140.0
var life: float = 4.0
var erased: int = 0
var _age: float = 0.0
var _shots: Array = []
## 처음 본 순간 장막 안이던 탄 (안에서 쏜 것은 지우지 않는다: 장막 곁 원거리 영웅이 아무것도 못 맞히던 것 — 독립 검토).
var _born_inside := {}


static func spawn(parent: Node, at: Vector2, p_radius: float, p_life: float) -> RainCurtain:
	if parent == null:
		return null
	var c := RainCurtain.new()
	c.radius = p_radius
	c.life = p_life
	c.z_index = -1
	parent.add_child(c)
	c.global_position = at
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
	queue_redraw()
	if _age >= life:
		queue_free()


func _draw() -> void:
	var fade := clampf(minf(_age / 0.3, (life - _age) / 0.4), 0.0, 1.0)
	InkPaint.wash(self, Vector2.ZERO, radius, Color(Ink.INK, 0.16 * fade))
	InkPaint.ring(self, Vector2.ZERO, radius, Color(Ink.INK, 0.6 * fade))
	for i in 7:  # 떨어지는 빗줄기 붓 획
		var x := (float(i) / 6.0 - 0.5) * radius * 1.4
		var y := fposmod(_age * 260.0 + i * 53.0, radius * 1.6) - radius * 0.8
		if Vector2(x, y).length() < radius * 0.95:
			InkPaint.tail(self, Vector2(x, y), Vector2(0.15, 1.0).normalized(), 34.0, 4.0, Color(Ink.INK, 0.45 * fade))
