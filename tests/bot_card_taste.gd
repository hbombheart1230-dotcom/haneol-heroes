class_name BotCardTaste
extends RefCounted
## 봇 17의 패 고르기 (12-25 메인): 사람마다 다른 취향으로 고른다. 두 줄 셈(SkillRows)에서 사람은 화면의 점을 보고 모으던 기술을 채우려 한다.
## 봇 16까지는 (1) '피해 먼저'가 속성 이름 표로 매겨 낙뢰 패(max_bolts·splash_radius)가 0점, (2) '한 갈래 모으기'가 30에서 갈래가 없어져 무작위였다.
## 패의 줄(row)·대상·지금 찬 점만 본다 (이름 표 없음). 값은 모두 [약함] = 사람 자료가 아니라 폭만 정한 것. 사용자 기록에 맞추지 않는다.
## 점수 = 채우기(찬 몫 + 이번에 완성) + 줄 취향 + 종류 취향 + 좋아하는 기술 + 흔들림. 가장 높은 패. 같은 사람·같은 씨앗 = 같은 고르기.

## [낮은 끝, 높은 끝, g 부하, s 부하, 치우침 k] (BotPersona.AXES와 같은 꼴).
const AXES := {
	"c_fill": [0.0, 3.0, 0.2, 0.0, 1.0],    # 모으던 기술을 마저 채우고 싶은 마음 (0 = 신경 안 씀)
	"c_many": [-0.8, 0.8, 0.0, 0.3, 1.0],   # + 많이 (몇 번 더) / − 넓게. 욕심 많은 사람은 조금 더 많이 쪽
	"c_speed": [-1.0, 0.8, 0.0, 0.2, 1.0],  # 속도 패 (치기·모으기·내닫기·걸음)
	"c_life": [-1.0, 1.0, -0.2, -0.5, 1.0], # 생존 패 (막기·약초). 욕심 많은 사람은 덜
	"c_slot": [0.0, 0.8, 0.0, 0.0, 1.0],    # 좋아하는 기술이 뚜렷한 정도
	"c_noise": [0.25, 1.4, -0.3, 0.0, 1.0], # 그때그때 흔들림 (큰 사람은 거의 아무거나)
}
const SLOTS: Array[StringName] = [&"tap", &"dash", &"charge", &"counter"]
## 이번 고르기로 두 줄이 다 차면 더하는 몫 (금테가 보인다): 채우기 마음 × 이 값.
const FINISH := 0.6

enum Kind { WIDE, MANY, SPEED, LIFE, OTHER }


## 순수: 패의 종류. 두 줄 패는 줄로, 나머지는 막기·회복이면 생존, 그 밖의 값 패는 속도.
static func kind(u: UpgradeDef) -> Kind:
	if u.row == &"wide":
		return Kind.WIDE
	if u.row == &"many":
		return Kind.MANY
	if u is FillerCard:
		return Kind.LIFE
	for m in u.mods:
		if m and (String(m.property).contains("guard") or String(m.property).contains("hp") or String(m.property).contains("heal")):
			return Kind.LIFE
	return Kind.SPEED if not u.mods.is_empty() else Kind.OTHER


static func slot_of(u: UpgradeDef) -> StringName:
	return u.mods[0].target if u.row != &"" and not u.mods.is_empty() else &""


## 순수: i번째 사람이 이 기술을 좋아하는 정도 (−1~1, 판마다 같다).
static func liking(i: int, slot: StringName) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["persona", i, "slot", String(slot)])
	return r.randf() * 2.0 - 1.0


## 순수: 패 하나의 점수. filled = 그 기술에 찬 점, steps = 이번에 켜질 점, total = 두 줄의 점, u01 = 흔들림 주사위 (0~1).
static func score(p: Dictionary, who: int, u: UpgradeDef, filled: int, steps: int, total: int, u01: float) -> float:
	var s := 0.0
	match kind(u):
		Kind.WIDE:
			s -= float(p["c_many"])
		Kind.MANY:
			s += float(p["c_many"])
		Kind.SPEED:
			s += float(p["c_speed"])
		Kind.LIFE:
			s += float(p["c_life"])
	if u.row != &"" and total > 0:
		s += float(p["c_fill"]) * (float(filled) / total + (FINISH if filled + steps >= total else 0.0))
		s += float(p["c_slot"]) * liking(who, slot_of(u))
	return s - float(p["c_noise"]) * log(-log(clampf(u01, 0.0001, 0.9999)))  # Gumbel: 점수 차이만큼 더 자주 고른다


## 순수: 고른 자리. dice(k) = k번째 패의 0~1 주사위. 판(build)이 없으면 점을 못 보는 것으로 친다.
static func choose(p: Dictionary, who: int, choices: Array, b: RunBuild, gain: int, dice: Callable) -> int:
	var best := 0
	var top := -INF
	for k in choices.size():
		var u := choices[k] as UpgradeDef
		if u == null:
			continue
		var sk := SkillRows.skill_of(b, u)
		var full := SkillRows.full()
		var filled := SkillRows.count(sk, &"wide") + SkillRows.count(sk, &"many")
		var steps := mini(maxi(gain, 1), full - SkillRows.count(sk, u.row)) if sk else 1
		var v := score(p, who, u, filled, steps, full * 2 if sk else 0, float(dice.call(k)))
		if v > top:
			top = v
			best = k
	return best


## 순수: i번째 사람의 취향 여섯.
static func sample(i: int) -> Dictionary:
	var p := {}
	for k: String in AXES:
		p[k] = snappedf(BotPersona.axis_of(i, k, AXES[k]), 0.001)
	return p
