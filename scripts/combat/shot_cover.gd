class_name ShotCover
extends RefCounted
## 적 탄을 막는 엄폐물 (EnemyData.blocks_enemy_shots, 벤치마크 패턴 12 '엄폐': 신라 구원 큰 나무 방패).
## EnemySetup이 엄폐물을 GROUP에 넣고, EnemyArrow.step이 날아가는 동안 몸 원에 닿으면 탄을 멈춘다 (영웅이 방패 뒤로 숨어 일제 사격을 피함).

const GROUP := &"shot_cover"


## 탄 자리 pos(반지름 r)가 살아 있는 엄폐물 몸에 닿았나.
static func blocks(tree: SceneTree, pos: Vector2, r: float) -> bool:
	if tree == null or not tree.has_group(GROUP):  # 엄폐물이 없는 전장은 바로 (탄마다 매 프레임)
		return false
	for n in tree.get_nodes_in_group(GROUP):
		var c := n as Enemy
		if c == null or c.health == null or c.health.is_dead():
			continue
		var rr := c.body_radius * c.size_mult + r
		if c.global_position.distance_squared_to(pos) <= rr * rr:
			return true
	return false
