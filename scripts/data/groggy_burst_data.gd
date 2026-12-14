class_name GroggyBurstData
extends Resource
## 그로기 끝 밀쳐내기 (사용자 12-14 "대장이 그로기 끝날 때 영웅을 확 밀쳐. 화면 끝까지, 끝에 부딪히면 튕기는 효과까지 눈에 확"):
## 틀이 걸린 우두머리(대장 12명)의 그로기가 끝나는 순간 기를 터뜨린다 — 짧은 붓 예고 뒤 둘레 원 안의 영웅을 화면 끝까지 민다
## (공격 칸 hero_knock = 화면 끝, HeroKnockData의 EDGE 값). 내닫기 무적으로 피한다. 피해는 작게 (frame_hp_frac).
## 시험 스위치 '그로기 밀쳐내기' (data/feel/test_toggles.tres)가 enabled를 켜고 끈다.

const PATH := "res://data/combat/groggy_burst.tres"

@export var enabled: bool = true
## 터뜨림 공격 (원 SHOCKWAVE, hero_knock = 화면 끝). 비면 없음.
@export var attack: EnemyAttackData
## 그로기가 끝난 뒤 이만큼(초) 안에 걸 틈(준비·기절 아님·영웅이 무적 아님)이 나야 한다. 지나면 이번엔 접는다.
@export var start_window: float = 1.0

static var _cached: GroggyBurstData


static func get_default() -> GroggyBurstData:
	if _cached == null:
		_cached = load(PATH) as GroggyBurstData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = GroggyBurstData.new()
			_cached.enabled = false
		if OS.is_debug_build() and OS.get_environment("HH_AP_GROGGY_BURST") == "0":
			_cached.enabled = false  # 짝 측정 '전' (시뮬만, 시험 스위치 '끔' 차례와 같음)
	return _cached
