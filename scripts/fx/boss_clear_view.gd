class_name BossClearView
extends RefCounted
## 우두머리 몸·발밑을 가리지 않게 (메인 12-10 승인, Codex "작은 몸이 효과·UI에 묻힘"):
##   가운데 안내 띠 (FirstTimeTip·WaveBanner): 우두머리가 살아 있으면 체력 막대 바로 아래로 올리고 옅게 (BossInkData.band_*).
##   큰 기술 그림 (VfxDecals): 우두머리 발밑 먹 고리를 덮은 그림은 foot_clear_time초 뒤 foot_clear_fade초에 걸쳐 foot_clear_alpha로.
## 시뮬(GameTime.clock)에선 아무것도 안 함. 우두머리 자리는 한 프레임에 한 번만 모은다.

static var _frame := -1
static var _feet := PackedVector3Array()  # (발 x, 발 y, 고리 반지름)
static var _tree: SceneTree


## 살아 있는 우두머리(is_boss)의 발 자리·고리 반지름 (이번 프레임).
static func feet(n: Node) -> PackedVector3Array:
	var tree := n.get_tree() if n and n.is_inside_tree() else null
	var f := Engine.get_process_frames()
	if tree == null or GameTime.clock.is_valid():
		return PackedVector3Array()
	if f == _frame and tree == _tree:
		return _feet
	_frame = f
	_tree = tree
	_feet = PackedVector3Array()
	for node in tree.get_nodes_in_group(Enemy.BOSS_GROUP):
		var e := node as Enemy
		if e and e.data and e.data.is_boss and e.health and not e.health.is_dead():
			var r := e.body_radius * e.size_mult * Feedback.feel_data().enemy_shadow_scale * BossInk.data().ring(2).x
			_feet.append(Vector3(e.global_position.x, e.global_position.y + e.body_radius * 0.7, r))
	return _feet


## 우두머리 싸움 중인가 (살아 있는 우두머리가 있음).
static func boss_fight(n: Node) -> bool:
	return not feet(n).is_empty()


## 안내 띠 자리 (화면 높이 비율)와 진하기 배율: 우두머리 싸움이면 막대 아래·옅게, 아니면 그대로.
static func band(n: Node, y_ratio: float) -> Vector2:
	if not boss_fight(n):
		return Vector2(y_ratio, 1.0)
	var d := BossInk.data()
	return Vector2(d.band_boss_y_ratio, d.band_boss_alpha)


## 기술 그림 진하기 배율 (순수): 지름 size 그림이 pos에서 발 고리(feet)를 덮고 t초 지났으면 흐리게.
static func decal_alpha(pos: Vector2, size: float, t: float, feet_list: PackedVector3Array, d: BossInkData) -> float:
	if t <= d.foot_clear_time:
		return 1.0
	for f in feet_list:
		if pos.distance_to(Vector2(f.x, f.y)) < size * 0.5 + f.z * 0.5:
			return lerpf(1.0, d.foot_clear_alpha, clampf((t - d.foot_clear_time) / maxf(d.foot_clear_fade, 0.001), 0.0, 1.0))
	return 1.0
