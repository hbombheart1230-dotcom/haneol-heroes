class_name BossModeSet
extends Resource
## 우두머리 설정 묶음 (BossModePick): boss_id 우두머리에 pick을 건다 (12-14부터 모든 빌드가 이 파일 값 '아주 빠름').
## modes는 비교용 자료 (지금·빠름·아주 빠름).

@export var boss_id: StringName = &""
@export var modes: Array[BossModeData] = []
@export var pick: BossModeData
## 시험판 스위치 이름 (TestToggles 후보 id, 12-17 대장 압박 시험): 있으면 시험판에서 그 스위치 차례의 modes[차례]를 건다
## (판 시작 순서상 StageApply가 TestToggles.apply보다 먼저라, 스위치 값을 여기서 직접 읽는다). Play 빌드·시뮬은 pick.
@export var toggle_id: StringName = &""
