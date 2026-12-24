class_name HomeSummonEntry
extends Resource
## 원정 온 영웅을 도울 수 있는 주인 영웅 하나와, 나타나며 쓰는 기술의 칸 (HomeSummonData.entries).
## 피해·범위·모습을 부르기만 다르게 하는 값은 두지 않는다 (사용자 12-24 "실제 쓰는 영웅 그대로 불러, 중간에 건드리지 말고"):
## 영웅이 바뀌면 부르기도 저절로 따라간다.

@export var hero_id: StringName = &""
## 주인 영웅 기술 묶음(SkillKit)의 어느 칸 (SkillCaster.Slot: 1 탭, 2 내닫기, 3 모으기, 4 반격). 기본 = 모으기 기술.
@export var slot: int = 3
