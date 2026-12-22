class_name FrenzyRoll
extends RefCounted
## 광폭 시작 뽑기·채우기 (FrenzyRollData, 사용자 12-20): 우두머리 광폭 문턱을 싸움마다 starts 가운데 하나로 고르게 뽑고
## (막대에 문턱 눈금 없음 — 예측 못하게), 외침(무적) 동안 refill_to까지 고르게 채운다.
## 총량 고정 (12-22 사용자 승인): 시작 s면 최대 체력 × 1/(1.5 − s) — 깎을 몫 (1 − s) + 채운 뒤 0.5가 언제나 50% 시작과 같다.
## 문턱 멈춤 (12-22): 광폭 전에는 큰 한 방도 문턱 아래로 못 깎는다 (한 번 멈춤 → 광폭).
## 뽑기는 판 씨앗으로 (생성기 rng.seed·뽑기 씨앗·우두머리 id·시뮬 나온 차례 — 값을 꺼내 쓰지 않아 다른 무작위 줄은 그대로). 전역 randi 없음.

const PATH := "res://data/combat/frenzy_roll.tres"
## 뽑은 문턱 (싸움마다 한 번).
const LINE := &"frenzy_roll_line"
## 이 우두머리에 무작위 광폭을 거나 (처음 읽은 스위치).
const ON := &"frenzy_roll_on"

## 시험용.
static var override: FrenzyRollData = null


## 시험용: 예전 길 (고정 문턱·채우기 없음) — 고정 문턱을 전제한 옛 시험이 쓴다.
static func legacy() -> FrenzyRollData:
	var d := FrenzyRollData.new()
	d.on = false
	return d


static func data() -> FrenzyRollData:
	if override:
		return override
	return load(PATH) as FrenzyRollData if ResourceLoader.exists(PATH) else null


## 이 적에 뽑기·채우기를 거는가 (켜짐 + 우두머리).
## 스위치는 우두머리마다 처음 볼 때 한 번 읽어 붙여 둔다 (싸움 중 바꿔도 그 대장은 그대로). 시뮬 HH_FRENZY_AT이 있으면 켬.
static func applies(e: Enemy) -> bool:
	if e == null or e.data == null or not e.data.is_boss:
		return false
	if e.has_meta(ON):
		return bool(e.get_meta(ON))
	var d := data()
	var env := OS.get_environment("HH_FRENZY_AT") != "" and OS.is_debug_build()
	var v := d != null and (d.on or env) and not d.starts.is_empty() and BossFrenzy.data_of(e) != null  # 광폭 자료 없는 우두머리는 문턱 멈춤도 없음
	e.set_meta(ON, v)
	return v


## 광폭 문턱 (applies일 때만 부른다): 처음 볼 때 뽑아 붙여 둔다.
static func line(e: Enemy) -> float:
	if e.has_meta(LINE):
		return float(e.get_meta(LINE))
	var v := pick(data().starts, key_of(e))
	var env := OS.get_environment("HH_FRENZY_AT") if OS.is_debug_build() else ""  # 시뮬: 시점 고정 (0.1~0.5), seed = 판 씨앗 % 후보 수
	if env == "seed":
		var sp := e.get_parent() as EnemySpawner
		v = data().starts[posmod(int(sp.rng.seed) if sp else 0, data().starts.size())]
	elif env != "":
		v = env.to_float()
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


## 순수: 시작 s의 체력 배율 — 깎을 총량 (1 − s) + refill 이 50% 시작과 같게. 50% → 1.0, 10% → 0.714.
static func hp_scale(s: float, refill: float = 0.5) -> float:
	return (1.0 - 0.5 + refill) / maxf(1.0 - s + refill, 0.01)


## 순수: 문턱 체력 (이 이하면 광폭 — BossFrenzy.check는 비율 ≤ line).
static func floor_hp(line_frac: float, max_hp: int) -> int:
	return maxi(floori(line_frac * max_hp), 1)


## 나무에 들어올 때 (EnemySetup, 체력을 정한 뒤): 문턱을 뽑고 총량을 맞추고, 광폭 전엔 죽지 않게.
static func setup(e: Enemy) -> void:
	if not applies(e):
		return
	var s := line(e)
	e.health.max = maxi(roundi(e.health.max * hp_scale(s, data().refill_to)), 1)
	e.health.current = e.health.max
	e.health.killable = false
	e.health.not_killable.connect(func(_n: Node) -> void: _lethal(e))


## 맞은 뒤 (EnemyDamage, 다른 체력 문턱보다 먼저): 광폭 전이면 문턱 아래로 못 내려간다.
## 되돌린 만큼 뺀 실제 맞은 피해를 돌려준다 (넘친 몫이 무력화 게이지·피해 글자에 안 들어가게, 12-22).
static func hold(e: Enemy, applied: int = 0) -> int:
	if not applies(e) or BossFrenzy.on(e) or e.health.killable:
		return applied
	var back := maxi(floor_hp(line(e), e.health.max) - e.health.current, 0)
	e.health.current += back
	return maxi(applied - back, 0)


## 광폭 전 한 방이 체력 이상: 피해 없이 돌아온 것을 문턱까지만 깎는다 (damaged가 나가 광폭이 켜진다).
static func _lethal(e: Enemy) -> void:
	if not is_instance_valid(e):
		return
	var cut := e.health.current - (1 if BossFrenzy.on(e) else floor_hp(line(e), e.health.max))  # 전환 대기 중 (광폭은 켜졌고 아직 못 죽음): 1까지만
	if cut > 0:  # 받는 피해 배율(modifier)을 다시 거치지 않게 바로 깎고 맞은 뒤 처리를 부른다
		e.health.current -= cut
		EnemyDamage.on_damaged(e, cut)


## 광폭이 켜짐 (BossFrenzy.check): 이제 죽을 수 있다.
static func on_frenzy(e: Enemy) -> void:
	if applies(e):
		e.health.killable = true
