class_name UpgradeFormsData
extends Resource
## 형 고르기 · 갈래 잠금 규칙 (사용자 12-13 '추천' 1+2, docs/research/upgrade_cards_12-13.md). 데이터: data/upgrades/forms_rules.tres.
## 시험판 '시험' 화면 스위치(TestToggles)가 forms_on·lock_on을 끈다. 출시 빌드는 스위치를 읽지 않아 이 파일 값 그대로 (켬).

const PATH := "res://data/upgrades/forms_rules.tres"

@export_group("형 고르기 (1)")
## 켬: 정예를 잡으면 아직 형을 고르지 않은 기술 하나의 형 둘이 뜨고, 고르면 그 기술의 다른 형은 닫힌다.
## 끔: 예전처럼 큰 변형 더미에서 셋을 뽑는다 (형끼리도 함께 가질 수 있음).
@export var forms_on: bool = true

@export_group("갈래 잠금 (2)")
## 켬: 한 갈래 일반 패가 lock_at장이 되고 다른 갈래보다 많으면 그 갈래로 잠긴다 — 잠긴 갈래 패 뽑기 × lock_weight,
## 반대 갈래의 갈래 변형은 닫힘, 잠긴 갈래 패는 보통 난이도의 기술당 패 상한(SkillGrowthData.card_gate)을 넘을 수 있다.
@export var lock_on: bool = true
@export var lock_at: int = 3
@export var lock_weight: float = 2.0
## 잠긴 갈래 패가 난이도 맨 위 단계 문턱(card_capped)에 막히지 않는다.
@export var lock_lifts_cap: bool = true
## 켬: 잠기면 반대 갈래 일반 패도 더는 뜨지 않는다 (사용자 12-15 버그 보고 "반대 테크 막는 거"). 끔 = 20.4까지 (반대 갈래는 변형만 닫힘).
@export var lock_shuts_cards: bool = true
## 잠긴 갈래 일반 패의 최대 단계 덧 (사용자 12-16 '광개토 기술 패가 끊김', 메인 '가'): 잠긴 갈래는 반대 갈래 몫까지 받으므로
## 판 끝 1/3쯤 잠긴 갈래 패가 바닥나 공용(빠르기) 패만 남던 것을 막는다. 범위·수 패 그대로 한 단계 더. 한 번뿐인 패(큰 변형·간판)는 그대로.
@export var lock_extra_stacks: int = 1

@export_group("갈래 규칙 (12-14 '다')")
## 켬: 갈래 고유 규칙 (BranchDef.rule, BranchRules) — 잠긴 갈래의 규칙이 켜진다 (잠금을 끈 판이면 일반 패 rule_at장 이상인 갈래).
## 시험 스위치 '갈래 규칙'이 끈다 (손맛 비교). 시뮬 짝: HH_BRANCH_RULES=off.
@export var rules_on: bool = true
@export var rule_at: int = 3

static var _cached: UpgradeFormsData


static func get_default() -> UpgradeFormsData:
	if _cached == null:
		_cached = load(PATH) as UpgradeFormsData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = UpgradeFormsData.new()
		if OS.is_debug_build():  # 출시 빌드는 환경 변수를 읽지 않는다
			sim_env(_cached, OS.get_environment("HH_FORMS"))
			if OS.get_environment("HH_BRANCH_RULES") == "off":
				_cached.rules_on = false
	return _cached


## 시뮬 짝 비교용 HH_FORMS: off = 둘 다 끔, forms = 형만, lock = 잠금만, 비면 데이터 그대로.
static func sim_env(d: UpgradeFormsData, env: String) -> void:
	if env == "off" or env == "forms" or env == "lock":
		d.forms_on = env == "forms"
		d.lock_on = env == "lock"
