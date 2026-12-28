class_name TelegraphRim
extends Node2D
## 적 예고의 테두리만 기술 효과 위 층에 (색 규칙 B, 사용자 2026-11-24): 채움은 적 노드(바닥)에, 테두리는 여기서
## 절대 z(EnemyAIData.telegraph_rim_z, 기본 22: 검기 4·효과 5·타격 섬광 20·탄 부서짐 21 위)로 그려
## 큰 기술이 터져도 예고 선은 늘 보인다. 적과 같은 좌표계 (위치·변형 없음).

var enemy: Enemy
var _was: bool = false
## 영웅 가까운 예고의 채움 (테 바로 밑 z, 옅게): EnemyArt.fill_on_top일 때만 그린다.
var fill_top: Node2D


func _ready() -> void:
	name = "TelegraphRim"
	z_as_relative = false
	z_index = Enemy.ai_data().telegraph_rim_z
	fill_top = Node2D.new()
	fill_top.name = "FillTop"
	fill_top.z_index = -1  # 테(22) 바로 밑 = 21: 영웅 효과·타격 섬광(20) 위
	fill_top.modulate.a = Enemy.ai_data().tell_near_fill_alpha
	fill_top.draw.connect(_draw_fill_top)
	add_child(fill_top)


func _process(_delta: float) -> void:
	var on := enemy != null and EnemyArt.telling(enemy)
	_pin(on and ChargeRun.running(enemy))
	if on or _was:
		queue_redraw()  # 예고 중엔 매 프레임, 끝난 그 프레임에 한 번 더 (지우기)
		fill_top.queue_redraw()
	_was = on


## 돌진 몸이 달리는 동안 띠를 땅에 박아 둔다: 적의 자식으로 그리면 물리 보간이 띠까지 몸 따라 앞으로 끌고 간다 (12-28).
func _pin(fixed: bool) -> void:
	if fixed == top_level:
		return
	top_level = fixed
	transform = Transform2D.IDENTITY
	reset_physics_interpolation()
	fill_top.reset_physics_interpolation()


func _draw_fill_top() -> void:
	if enemy and EnemyArt.fill_on_top(enemy):
		EnemyArt.telegraph_part(enemy, fill_top, EnemyArt.FILL)


func _draw() -> void:
	if enemy:
		EnemyArt.telegraph_part(enemy, self, EnemyArt.RIM)
