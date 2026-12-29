class_name FullUnlockRules
extends Resource
## '한 번 사면 전체판' 잠금 규칙 (사용자 결정 2026-12-02). 수치·목록은 모두 여기 (data/monetization/full_unlock_rules.tres).
## enabled가 꺼져 있으면 아무것도 잠기지 않는다 (시험판 기본). 정식 출시 판에서 켠다.

## 규칙을 걸지 (꺼 두면 모든 칸·난이도·원정이 지금처럼 열림).
@export var enabled: bool = false
## 잠금이 꺼져 있어도 시작 때 Play에 연결해 상품·소유를 조회할지 (결제 시험판용, 출시 기본은 끔).
@export var query_on_start: bool = false
## Play Console 인앱 상품 id (만든 뒤에는 바꿀 수 없다).
@export var product_id: String = "full_unlock"
## 사지 않아도 열린 전장 칸: 영웅 id → 칸 번호들 (0부터). "*" = 아래 적지 않은 모든 영웅.
@export var free_slots: Dictionary = {"*": PackedInt32Array([0])}
## 사지 않아도 쓸 수 있는 난이도 단계 (DifficultyData.level; 0 = 보통).
@export var free_difficulty_levels: PackedInt32Array = PackedInt32Array([0])
## 원정(다른 영웅의 전장)이 사지 않아도 열리는지.
@export var expedition_free: bool = false
## 가격 글 (Play가 돌려주는 값이 없을 때만 쓰는 대체 글. 실제 값은 Play Console 상품에서 정한다).
@export var price_fallback: String = "4,900원"
@export var launch_price_fallback: String = "3,900원"


func is_slot_free(hero_id: StringName, slot_index: int) -> bool:
	return slots_for(hero_id).has(slot_index)


## 이 영웅의 무료 칸 번호들 ("*" = 적지 않은 영웅).
func slots_for(hero_id: StringName) -> PackedInt32Array:
	return PackedInt32Array(free_slots.get(String(hero_id), free_slots.get("*", PackedInt32Array([0]))))


func is_difficulty_free(level: int) -> bool:
	return free_difficulty_levels.has(level)
