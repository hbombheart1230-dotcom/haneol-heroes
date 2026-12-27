class_name BossClearView
extends RefCounted
## 우두머리 몸·발밑을 가리지 않게 (메인 12-10 승인, Codex "작은 몸이 효과·UI에 묻힘"):
##   가운데 안내 띠 (FirstTimeTip·WaveBanner): 우두머리가 살아 있으면 체력 막대 바로 아래로 올리고 옅게 (BossInkData.band_*).
##   큰 기술 그림 (VfxDecals): 우두머리 발밑 먹 고리를 덮은 그림은 foot_clear_time초 뒤 foot_clear_fade초에 걸쳐 foot_clear_alpha로.
## 시뮬(GameTime.clock)에선 아무것도 안 함. 우두머리 자리는 한 프레임에 한 번만 모은다.

static var _frame := -1
static var _feet := PackedVector3Array()  # (발 x, 발 y, 고리 반지름)
static var _tree: SceneTree
static var _bodies := PackedVector3Array()  # (몸 가운데 x, y, 몸 반지름)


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
	_bodies = PackedVector3Array()
	for node in tree.get_nodes_in_group(Enemy.BOSS_GROUP):
		var e := node as Enemy
		if e and e.data and e.data.is_boss and e.health and not e.health.is_dead():
			var r := e.body_radius * EnemySprite.look(e) * Feedback.feel_data().enemy_shadow_scale * BossInk.data().ring(2).x
			_feet.append(Vector3(e.global_position.x, e.global_position.y + e.body_radius * 0.7, r))
			var up := (e.data.sprite_offset.y if e.data else -24.0) * EnemySprite.look(e) * 0.5
			_bodies.append(Vector3(e.global_position.x, e.global_position.y + up, e.body_radius * EnemySprite.look(e) * BossInk.data().body_clear_k))
	return _feet


## 살아 있는 우두머리의 몸 원 (가운데·반지름, 이번 프레임). 우두머리 없음·시뮬이면 빈 배열.
static func bodies(n: Node) -> PackedVector3Array:
	if feet(n).is_empty():
		return PackedVector3Array()
	return _bodies


## 영웅 타격·기술 그림 진하기 배율 (순수): 지름 size 그림이 몸 원과 겹치면 — 몸보다 크면 처음부터 body_big_alpha,
## body_clear_time초 뒤엔 body_clear_fade초에 걸쳐 body_clear_alpha로. 겹치지 않으면 1.
## hole = 고리 그림의 빈 가운데 반지름 (그림 지름 대비 uv, SkillVfxData.band_inner_uv): 몸이 그 안에 있으면 덮지 않으니 그대로 (대장 효과 새로 12-17 —
## 몸 둘레 고리·충격파가 0.15초 뒤 25~35%로 꺼지던 것).
static func body_alpha(pos: Vector2, size: float, t: float, body_list: PackedVector3Array, d: BossInkData, hole: float = 0.0) -> float:
	for b in body_list:
		var dist := pos.distance_to(Vector2(b.x, b.y))
		if hole > 0.0 and dist + b.z <= hole * size:
			continue
		if dist < size * 0.5 + b.z:
			var a := d.body_big_alpha if size * 0.5 > b.z else 1.0
			var k := clampf((t - d.body_clear_time) / maxf(d.body_clear_fade, 0.001), 0.0, 1.0)
			return minf(a, lerpf(1.0, d.body_clear_alpha, k))
	return 1.0


## 우두머리 싸움 중인가 (살아 있는 우두머리가 있음).
static func boss_fight(n: Node) -> bool:
	return not feet(n).is_empty()


## 안내 띠 자리 (화면 높이 비율)와 진하기 배율: 우두머리 싸움이면 막대 아래·옅게, 아니면 그대로.
static func band(n: Node, y_ratio: float) -> Vector2:
	if not boss_fight(n):
		return Vector2(y_ratio, 1.0)
	var d := BossInk.data()
	return Vector2(d.band_boss_y_ratio, d.band_boss_alpha)


## 우두머리를 덮었는지 따질 지름: 머무는 그림(decal_stays)은 처음 크기로 (장이 늘어 커졌다고 먼저 걷히지 않게, 12-27).
static func cover_size(d: SkillVfxData, size: float) -> float:
	return minf(size, d.decal_size) if d.decal_stays else size


## 기술 그림 진하기 배율 (순수): 지름 size 그림이 pos에서 발 고리(feet)를 덮고 t초 지났으면 흐리게.
static func decal_alpha(pos: Vector2, size: float, t: float, feet_list: PackedVector3Array, d: BossInkData, hole: float = 0.0) -> float:
	if t <= d.foot_clear_time:
		return 1.0
	for f in feet_list:
		var dist := pos.distance_to(Vector2(f.x, f.y))
		if hole > 0.0 and dist + f.z * 0.5 <= hole * size:
			continue  # 발 고리가 고리 그림의 빈 가운데 안: 덮지 않음
		if dist < size * 0.5 + f.z * 0.5:
			return lerpf(1.0, d.foot_clear_alpha, clampf((t - d.foot_clear_time) / maxf(d.foot_clear_fade, 0.001), 0.0, 1.0))
	return 1.0
