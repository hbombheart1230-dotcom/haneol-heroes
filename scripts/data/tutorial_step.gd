class_name TutorialStep
extends Resource
## 조작 안내 한 단계: 붓글씨 제목 + 설명, 무엇을 몇 번 하면 넘어가는지.
## event: &"move"(걸은 거리 px) / &"skill_tap"(손으로 연타를 이은 뒤 첫째 기술로 마무리)
## / &"dash" / &"skill_dash" / &"skill_charge" / &"evade"(적의 예고 공격을 대시로 피하기)
## / &"skill_counter"(피한 직후 반격) / &"upgrade"(연습 강화 카드 하나 고르기) / &"wait"(초).

@export var caption: String = ""
@export_multiline var hint: String = ""
## 스킬 단추를 켠 경우의 설명 (비우면 hint).
@export_multiline var button_hint: String = ""
## 영웅마다 다른 설명 (영웅 id 글자열 → 글). 평타가 근접·중거리·원거리로 다른 단계에 쓴다. 없으면 hint.
@export var hero_hints: Dictionary = {}
## 물결 모드 무대(StageTheme.waves)에서의 설명 (비우면 위 규칙대로).
@export_multiline var wave_hint: String = ""
@export var event: StringName = &"wait"
@export var amount: float = 1.0
## 이 단계 동안 세워 둘 연습 상대 (비우면 없음). 이어진 단계가 같은 상대면 그대로 둔다 (TutorialSparring).
@export var practice_enemy: EnemyData
## 안내 띠를 화면 위쪽에 (싸움 가운데·아래쪽 게임 안내를 가리지 않게. 예: 반격 단계 — 피하는 자리와 오른쪽 아래 반격 단추).
@export var banner_top: bool = false
## 이 단계가 시작된 뒤 이 시간(초)이 차기 전에는 해냈어도 넘기지 않는다 (피한 직후 우연한 톡으로 안내 글을 읽기도 전에
## 지나가지 않게). 해낸 것으로는 쳐서, 시간이 차면 바로 넘어간다. 0이면 바로.
@export var min_show: float = 0.0
## 해냈지만 아직 넘기지 않는 동안(min_show) 설명 대신 보여 줄 글 (비우면 설명 그대로).
@export_multiline var done_hint: String = ""
## 이 단계로 넘어온 뒤 이 시간(초)이 지나서야 단계의 일(연습 강화 패 열기 등)을 한다 (앞 단계의 마무리가 눈에 보이게).
@export var enter_delay: float = 0.0
## 이 시간(초)이 지나도 못 해냈으면 다음 단계로 넘긴다 (회피·반격처럼 어려운 동작에 막혀 떠나지 않게). 0이면 끝까지 기다린다.
@export var max_time: float = 0.0
## 연습 상대 둘레에 함께 세울 허수아비 수 (연타 마무리: 이 단계의 기술이 나가는 순간 모두 한 방에 날아간다, TutorialSparring.burst). 0이면 없음.
@export var crowd: int = 0
## 연습 상대를 세울 거리 (플레이어 위쪽, px). 0이면 TutorialData.practice_distance.
@export var practice_distance: float = 0.0
## 영웅과 상관없는 일반 조작 (걷기·회피·강화 고르기): 이미 튜토리얼을 본 영웅이 있으면 두 번째 영웅부터 건너뛴다 (그 영웅만 다른 기술만 보인다).
@export var general: bool = false


## 지금 보여 줄 설명: 물결 모드 → 스킬 단추 → 영웅별 → 기본 순.
func text_for(hero_id: StringName, button: bool, waves: bool) -> String:
	if waves and wave_hint != "":
		return wave_hint
	if button and button_hint != "":
		return button_hint
	return String(hero_hints.get(String(hero_id), hint))
