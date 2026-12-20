class_name FrenzyRoll
extends RefCounted
## 광폭 시작 뽑기·채우기 (FrenzyRollData, 사용자 12-20): 우두머리 광폭 문턱을 싸움마다 starts 가운데 하나로 고르게 뽑고
## (막대에 문턱 눈금 없음 — 예측 못하게), 외침(무적) 동안 refill_to까지 고르게 채운다.
## 뽑기는 판 씨앗으로 (생성기 rng.seed·뽑기 씨앗·우두머리 id·시뮬 나온 차례 — 값을 꺼내 쓰지 않아 다른 무작위 줄은 그대로). 전역 randi 없음.

const PATH := "res://data/combat/frenzy_roll.tres"
## 뽑은 문턱 (싸움마다 한 번).
const LINE := &"frenzy_roll_line"

## 시험용.
static var override: FrenzyRollData = null


static func data() -> FrenzyRollData:
	if override:
		return override
	return load(PATH) as FrenzyRollData if ResourceLoader.exists(PATH) else null


## 이 적에 뽑기·채우기를 거는가 (켜짐 + 우두머리).
static func applies(e: Enemy) -> bool:
	var d := data()
	return d != null and d.on and e != null and e.data != null and e.data.is_boss and not d.starts.is_empty()


## 광폭 문턱 (applies일 때만 부른다): 처음 볼 때 뽑아 붙여 둔다.
static func line(e: Enemy) -> float:
	if e.has_meta(LINE):
		return float(e.get_meta(LINE))
	var v := pick(data().starts, key_of(e))
	e.set_meta(LINE, v)
	return v


## 판 씨앗 열쇠: 생성기 씨앗(판마다, Godot 4 새 RNG는 실행마다 다름 · 시뮬은 판 씨앗)·뽑기 씨앗·구역 차례·우두머리 id.
## 적 인스턴스 id는 넣지 않는다 (같은 프로세스에서 같은 판을 두 번 돌리면 달라져 결정성 검사가 깨짐).
static func key_of(e: Enemy) -> int:
	var sp := e.get_parent() as EnemySpawner
	var parts := [String(e.data.id), e.ai_seed]
	if sp:
		parts.append_array([sp.rng.seed, sp.draw_seed, sp.zone_gen])
	return hash(parts)


## 순수: 열쇠로 후보 하나 (고르게).
static func pick(starts: PackedFloat32Array, key: int) -> float:
	return starts[posmod(key, starts.size())]


## 순수: 외침 time초 동안 체력 cur을 to_frac × max까지 고르게 채우는 초당 양 (이미 넘었으면 0).
static func per_s(cur: float, max_hp: float, to_frac: float, time: float) -> float:
	if time <= 0.0:
		return 0.0
	return maxf(to_frac * max_hp - cur, 0.0) / time
