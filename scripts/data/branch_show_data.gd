class_name BranchShowData
extends Resource
## 패 화면 갈래 표시 (사용자 12-14 '추천' 가·나, 20.0에서 형·갈래 잠금이 눈에 안 띔). 데이터: data/ui/branch_show.tres.
## 갈래마다 테두리 색·이름은 영웅 데이터(BranchDef.title·frame)에 — 여기는 모든 영웅이 같이 쓰는 모양과 글.
## 시험판 '시험' 화면 스위치(TestToggles '패 화면 갈래 표시')가 on을 끈다(지금 = 예전 화면). 출시 빌드는 이 파일 값 그대로 (새로).

const PATH := "res://data/ui/branch_show.tres"

## 켬(새로): 갈래 테두리 색, 패 화면 위 갈래 칸, 잠기는 순간 큰 붓글씨, 형 패 테두리·'형' 도장·큰 닫힘 줄.
## 끔(지금): 예전 화면 그대로 (등급 테두리, 닫힘 줄은 미리 보기 줄 안, 잠김은 갈래 패 미리 보기 줄에만).
@export var on: bool = true

@export_group("갈래 칸 (패 화면 위)")
## 글자 크기, 칸 점 반지름 (화면 px, 720 폭 기준), 칸 사이. 칸 수는 BranchDef.reward_at (마지막 칸이 간판).
@export var track_px: int = 32
@export var pip_r: float = 11.0
@export var pip_gap: float = 30.0
## 두 갈래 줄 사이 "/" 자리 넓이.
@export var split_w: float = 46.0
## 잠긴 갈래 뒤 글, 다른 갈래(닫힌 쪽)의 흐림.
@export var locked_word: String = "잠김"
@export var shut_alpha: float = 0.4

@export_group("잠기는 순간 (붓글씨 띠)")
## "%s"에 갈래 이름. 띠는 패 화면이 닫히고 판이 다시 돌 때 show_time초, 끝 fade_time초 흐려짐.
@export var lock_text: String = "%s 갈래로 잠김!"
## 아랫줄: 무엇이 닫히는지 ("%s"에 다른 갈래 이름 — BranchLock: 다른 갈래 변형은 더 안 나온다). 다른 갈래가 없으면 안 씀.
@export var lock_sub: String = "%s 갈래 변형은 닫힘"
## 반대 갈래 일반 패까지 닫힐 때 (UpgradeFormsData.lock_shuts_cards, 12-15).
@export var lock_sub_cards: String = "%s 갈래 패는 닫힘"
@export var lock_sub_px: int = 34
## 셋째 줄: 켜진 갈래 규칙 (BranchDef.rule, 12-14 '다') — "%s · %s"에 규칙 이름·설명. 줄이 있으면 띠가 그만큼 높고 rule_show_add초 더 보인다.
@export var rule_line: String = "%s · %s"
@export var rule_px: int = 32
@export var rule_show_add: float = 0.8
@export var lock_px: int = 64
@export var lock_y_ratio: float = 0.3
@export var lock_band_h: float = 150.0
@export var show_time: float = 1.8
@export var fade_time: float = 0.4

@export_group("형 패")
## 형 패 테두리 색 (빨강 = 적 예고, 금 = 무력화 성공이라 쓰지 않는다), 도장 글, 도장 크기.
@export var form_frame: Color = Color(0.62, 0.5, 0.78)
@export var form_word: String = "형"
@export var stamp_r: float = 22.0
@export var stamp_px: int = 26
## "고르면 ○○ 닫힘" 패 아래 글 크기 (예전 미리 보기 줄 22).
@export var close_px: int = 30

static var _cached: BranchShowData


## 잠김 띠 아랫줄 틀: 반대 갈래 패까지 닫히면 lock_sub_cards, 아니면 lock_sub (변형만).
func sub_format() -> String:
	return lock_sub_cards if UpgradeFormsData.get_default().lock_shuts_cards else lock_sub


static func get_default() -> BranchShowData:
	if _cached == null:
		_cached = load(PATH) as BranchShowData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = BranchShowData.new()
	return _cached
