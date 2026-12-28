class_name UpgradeDef
extends Resource
## 레벨업 때 고르는 성장 하나 (기술 변형·능력치). 수치 변화는 mods에 데이터로 적는다.

@export var id: StringName = &""
@export var title: String = ""
@export_multiline var description: String = ""
## 패 화면의 한 줄 (30, 사용자 12-25 "너무 빽빽해. 이걸 언제 다 읽어"): 공백 빼고 12자 안, 무엇이 달라지는지만. 자세한 글은 description.
@export var line: String = ""
## 패의 큰 말 한마디 ("더 넓게", "세 번 더"). 완성(auto)이 저절로 붙는 칸이면 마지막 장에 적히는 말.
@export var word: String = ""
## 넷째 장(어려움·지옥의 끝 장, SkillRows.TOP)에서만 쓰는 큰 말: 앞 석 장과 늘어나는 것이 다를 때 (해룡참 많이: 용은 넷까지, 넷째 장은 무는 수만). 비면 word 그대로.
@export var top_word: String = ""
## 그 넷째 장을 고른 뒤 떠오르는 글 (비면 description).
@export var top_description: String = ""
## 큰 말 위에 작게 적는 이름 (비면 그 패가 건드리는 기술의 이름).
@export var who: String = ""
## 두 줄 셈 (SkillRows): wide = 넓게, many = 많이. 비면 기술 패가 아님.
@export var row: StringName = &""
## 그 기술의 완성. 변형(side) 둘이 있는 칸에서는 저절로 안 붙고 변형을 고를 때 바탕으로 함께 얹힌다 (side가 있으면 그 변형 자신).
## 변형이 없는 칸에서만 넓게·많이가 다 차는 순간 저절로 붙는다.
@export var auto: bool = false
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
## 변형(side)을 골랐을 때 mods 위에 더 얹는 값 (32).
@export var chosen_mods: Array[StatMod] = []
## 이 성장이 건드린 기술의 이펙트 강화 단계를 얼마나 올리는지 (큰 변형은 크게).
@export var vfx_level_gain: int = 1
## 형 (사용자 12-13 '추천' 1): 같은 기술 칸(tap·dash·charge·counter)의 큰 변형끼리 하나만. 하나를 고르면 그 칸의 다른 형은
## 그 판에 닫힌다 (FormPick). 비면 형이 아닌 큰 변형 (예전처럼 아무 때나).
@export var form_of: StringName = &""
## 갈래 성격 작은 글 ("한 방" / "범위"): 카드와 입은 패 목록의 기술 이름 줄에 붙는다 (12-24 메인). 비면 없음.
@export var style_tag: String = ""
## 변형의 쪽 (32): sweep = 쓸어버리기 (왼쪽), focus = 몰아치기 (오른쪽). 비면 변형 고르기 패가 아님.
@export var side: StringName = &""
## 짝패 (32): [부르는 기술 칸, 불리는 기술 칸]. 비면 짝패가 아님.
@export var pair: Array[StringName] = []
