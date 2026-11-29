class_name ChaseSwitch
extends RefCounted
## 보고용 (시뮬 전·후 비교, 게임 코드는 건드리지 않는다).
##   HH_NO_CHASE=1: 따라붙는 내닫기(BossFeelData.chase_dash)를 끈 판.
##   HH_OLD_WALK=1: 0.4.3 걷기 올림 전 속도 (우두머리 chase_speed 135, 근접 중간 우두머리 move_speed 80).
## apply_env는 캐시에 불러 둔 데이터를 바꾸고(스위트 after()에서 restore), patch는 캐시 없이 새로 읽은 사본(CACHE_MODE_IGNORE_DEEP)을 바꾼다.

const BOSSES := ["waegun_commander", "boss_general", "jurchen_chieftain", "cc_frog"]
const MIDS := ["waegun_elite", "elite_warrior", "jurchen_elite", "cc_mantis"]
const OLD_BOSS_WALK := 135.0
const OLD_MID_WALK := 80.0


## apply_env가 바꾸기 전 값 ({EnemyData: [chase_dash, chase_speed, move_speed]}). restore로 되돌린다.
static var _saved := {}


## 캐시에 불러 둔 데이터를 환경 변수대로 바꾼다. 같은 실행의 뒤 시험이 물려받지 않게 스위트 after()에서 restore를 부른다.
static func apply_env() -> void:
	if OS.get_environment("HH_NO_CHASE") != "1" and OS.get_environment("HH_OLD_WALK") != "1":
		return
	for id in BOSSES + MIDS:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		if d == null or d.boss_feel == null or _saved.has(d):
			continue
		_saved[d] = [d.boss_feel.chase_dash, d.boss_feel.chase_speed, d.move_speed]
		patch(d)


static func restore() -> void:
	for d: EnemyData in _saved:
		var v: Array = _saved[d]
		d.boss_feel.chase_dash = v[0]
		d.boss_feel.chase_speed = v[1]
		d.move_speed = v[2]
	_saved.clear()


static func patch(d: EnemyData) -> EnemyData:
	set_old(d, OS.get_environment("HH_NO_CHASE") == "1", OS.get_environment("HH_OLD_WALK") == "1")
	return d


## 한 적 데이터를 이전 상태로 (no_chase: 내닫기 끔, old_walk: 이전 걷기 속도). 대상이 아니면 그대로.
static func set_old(d: EnemyData, no_chase: bool, old_walk: bool) -> void:
	if d == null or d.boss_feel == null or not (String(d.id) in BOSSES + MIDS):
		return
	if no_chase:
		d.boss_feel.chase_dash = null
	if old_walk:
		if String(d.id) in BOSSES:
			d.boss_feel.chase_speed = OLD_BOSS_WALK
		else:
			d.move_speed = OLD_MID_WALK
