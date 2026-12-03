class_name HeroFlinchData
extends Resource
## 영웅 맞는 반응 (data/feel/hero_flinch.tres, 2026-12-03 사용자 "영웅이 맞는 리액션이 너무 없어" → 메인 결정 안 (나)):
## 작은 맞음은 가볍게, 한 번에 최대 체력의 big_hp_frac 이상 잃는 큰 한 방은 크게 (Hades·디아블로 참고).
## 조작 방해 없음 — 입력 잠금·경직 없음, 밀림은 걷기에 더해지고 끌리는 중에는 빠진다. 빨강 없음 (빨강 = 적 예고).

const PATH := "res://data/feel/hero_flinch.tres"

@export var enabled: bool = true
## 이만큼(최대 체력 몫) 이상 한 번에 잃으면 큰 한 방 단계.
@export_range(0.0, 1.0) var big_hp_frac: float = 0.2
@export var small: HeroFlinchTier
@export var big: HeroFlinchTier
## 번쩍 실루엣 색 (한지색)·진하기.
@export var flash_color: Color = Color(0.97, 0.94, 0.86)
@export var flash_alpha: float = 0.9
## 맞은 곳을 모를 때(접촉 피해) 이 거리(px) 안 가장 가까운 적 쪽에서 맞은 것으로 본다.
@export var source_radius: float = 260.0


func tier_for(amount: int, max_hp: int) -> HeroFlinchTier:
	if big and max_hp > 0 and float(amount) >= float(max_hp) * big_hp_frac:
		return big
	return small


static func get_default() -> HeroFlinchData:
	var d := load(PATH) as HeroFlinchData
	return d if d else HeroFlinchData.new()
