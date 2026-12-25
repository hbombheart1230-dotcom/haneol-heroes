class_name UpgradeDef
extends Resource
## 레벨업 때 고르는 성장 하나 (기술 변형·능력치). 수치 변화는 mods에 데이터로 적는다.

@export var id: StringName = &""
@export var title: String = ""
@export_multiline var description: String = ""
## 패 화면의 한 줄 (30, 사용자 12-25 "너무 빽빽해. 이걸 언제 다 읽어"): 공백 빼고 12자 안, 무엇이 달라지는지만. 자세한 글은 description.
@export var line: String = ""
## 인장에 그릴 아이콘 (없으면 color 원 + 제목 첫 글자).
@export var icon: Texture2D
@export var color: Color = Color(0.3, 0.5, 0.8)
## 한 판에 최대 몇 번까지 고를 수 있는지.
@export var max_stacks: int = 3
## 선택지에 나올 가중치.
@export var weight: float = 1.0
## 갈래 (UpgradePool.branches의 BranchDef.id, 사용자 12-08 카드 개편 '가'). 비면 공용 (발놀림·막기 등).
@export var branch: StringName = &""
@export var mods: Array[StatMod] = []
## 이 성장이 건드린 기술의 이펙트 강화 단계를 얼마나 올리는지 (큰 변형은 크게).
@export var vfx_level_gain: int = 1
## 형 (사용자 12-13 '추천' 1): 같은 기술 칸(tap·dash·charge·counter)의 큰 변형끼리 하나만. 하나를 고르면 그 칸의 다른 형은
## 그 판에 닫힌다 (FormPick). 비면 형이 아닌 큰 변형 (예전처럼 아무 때나).
@export var form_of: StringName = &""
## 갈래 성격 작은 글 ("한 방" / "범위"): 카드와 입은 패 목록의 기술 이름 줄에 붙는다 (12-24 메인). 비면 없음.
@export var style_tag: String = ""
