class_name ApPick
extends RefCounted
## 자동 조종 봇의 강화 패 고르기 (측정 전용, 사용자 12-08 "강화 패도 아무거나 막 눌러도 같은 결론인 느낌"):
## HH_AP_PICK = first (기본, 예전처럼 첫 장) · random (씨앗 고정 무작위) · focus (처음 고른 패의 기술에 몰아주기)
## · spread (가장 덜 고른 기술 쪽으로 고루) · build (추천: 성장 단계 오르는 패 먼저, 그다음 몰아주기).
## 게임 값은 그대로, 봇의 고르기만 바꾼다.

var policy: String = "first"
var rng := RandomNumberGenerator.new()
## 기술(StatMod.target)별 고른 패 수.
var owned := {}
var focus: StringName = &""


func _init(p_policy: String, seed_v: int) -> void:
	policy = p_policy if p_policy != "" else "first"
	rng.seed = hash("ap_pick_%d" % seed_v)


## 고를 장 번호.
func choose(choices: Array[UpgradeDef]) -> int:
	if choices.is_empty():
		return 0
	var i := 0
	match policy:
		"random":
			i = rng.randi_range(0, choices.size() - 1)
		"focus":
			i = _best(choices, func(u: UpgradeDef) -> float: return 10.0 if focus != &"" and _target(u) == focus else 0.0)
		"spread":
			i = _best(choices, func(u: UpgradeDef) -> float: return -float(owned.get(_target(u), 0)))
		"build":
			i = _best(choices, func(u: UpgradeDef) -> float:
				return float(u.vfx_level_gain) * 5.0 + (10.0 if focus != &"" and _target(u) == focus else 0.0))
	var t := _target(choices[i])
	owned[t] = int(owned.get(t, 0)) + 1
	if focus == &"" and t != &"":
		focus = t
	return i


## 점수가 가장 높은 장 (같으면 앞 장).
func _best(choices: Array[UpgradeDef], score: Callable) -> int:
	var best := 0
	var bs := -INF
	for k in choices.size():
		var s: float = score.call(choices[k])
		if s > bs:
			bs = s
			best = k
	return best


## 패가 주로 바꾸는 기술 (첫 StatMod의 target).
static func _target(u: UpgradeDef) -> StringName:
	return u.mods[0].target if u and not u.mods.is_empty() else &""
