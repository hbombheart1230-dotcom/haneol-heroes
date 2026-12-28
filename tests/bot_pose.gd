class_name BotPose
extends RefCounted
## 봇 15 (12-25 메인): 바닥 예고가 안 보이는 공격은 몸짓만 보고 피한다 (TellShowData: 어려움은 치기 0.4초 전부터, 지옥은 거의 안 보임).
## 봇 14까지는 끝만 ±30% 틀리게 보고, 남은 때는 진짜 값 · 부채 각과 방향도 진짜 값이라 지옥에서 '맞을 것'에 맞은 몫이 보통보다 낮았다 (보통 13% · 어려움 12% · 지옥 10%, 48판씩).
## 바닥이 보이는 공격 (보통 모두 · 남기는 규칙의 공격 · 눈보라 속)은 여기를 안 지난다 → 보통에서는 봇 14와 글자까지 같다.
##  알아채기: 몸짓을 읽는 반응 = 사람마다 가운데 0.25~0.45초 [메인이 준 범위: 단순 반응 0.2~0.25 + 어느 공격인지 고르는 시간]. 이미 뽑은 그 손의 반응보다 빨라질 수는 없다
##    (그려진 바닥보다 몸짓을 먼저 알아보지 못한다). 낯설면 CONFUSE초까지 더.
##  언제: 떨어질 때를 전체 예고의 몫으로 틀리게 안다 (그 손의 시간 감각 tw + 낯섦 × LATE_W).
##  어디: 적의 몸은 보이니 가운데는 안다. 방향은 ±도, 끝은 ±몫만큼 틀리게. 낯설수록 크게.
##  익숙함 m = 1 − (1 − pose_learn)^본 수. 출발값 = 앞 난이도를 한 번씩 이기고 온 만큼: 보통 한 판에 한 공격을 대장 2번 · 그밖 4번 본다 (봇 48판의 가운데값) × 난이도 단계.
## CONFUSE·LATE_W·TURN·FAR·pose_learn은 [짐작]. 사람 기록에 맞춘 값이 아니다. 예고 소리와 맞기 직전 번쩍은 BotCue.

const AXES := {
	"pose_react": [0.25, 0.45, -0.5, 0.0, 1.0],  # 몸짓 반응의 가운데 (초)
	"pose_learn": [0.1, 0.35, 0.5, 0.0, 1.0],    # 한 번 볼 때마다 익는 몫 [짐작]
}
const CONFUSE := 0.15
const LATE_W := 0.25
const TURN := Vector2(5.0, 25.0)  ## 방향 오차 (도, 표준편차): 익음 · 낯섦
const FAR := Vector2(0.2, 0.5)  ## 끝 오차 (±몫): 익음 · 낯섦
const SEEN_BOSS := 2
const SEEN_REST := 4

## HH_BOT_POSE0=1: 앞 난이도에서 몸짓은 하나도 안 익었다고 본다 (거기서는 바닥만 보고 피했으니) → 어려움의 위 끝. 기본은 아래 끝 (본 만큼 다 익음, 지옥에서 평균 0.9).
## 진짜 사람은 둘 사이다. 결과는 늘 둘을 함께 적는다.
static var ZERO: bool = OS.get_environment("HH_BOT_POSE0") == "1"
static var _met := {}
static var c := {}


static func reset() -> void:
	_met = {}
	c = {"n": 0, "m": 0.0, "guess_hit": 0, "guess_safe": 0, "wrong_safe": 0, "wrong_hit": 0}


static func on() -> bool:
	return BotHands.P.has("pose_learn")


## 순수: 바닥이 처음부터 안 보이는 공격인가 (mode = 그 적의 난이도 보이기, keeps = 남기는 규칙).
static func hidden_of(mode: TellShowData.Mode, keeps: bool) -> bool:
	return not keeps and mode in [TellShowData.Mode.NONE, TellShowData.Mode.LATE]


static func hidden(a: EnemyAttack) -> bool:
	if a == null or a.data == null or a.is_shoot():
		return false
	var ts := TellShowData.get_default()
	return hidden_of(ts.mode_for(a.tell_level), ts.keeps_floor(a.data) or a.has_meta(Whiteout.TOLD) or BossDebuff.keeps_tell(a) or TellShowData.middle_told(a))


## 순수: 익숙함 0~1.
static func known(learn: float, seen: int) -> float:
	return 1.0 - pow(1.0 - clampf(learn, 0.0, 1.0), maxi(seen, 0))


## 처음 화면에 보인 순간 (BotEyes): 안 보이는 공격이면 어림의 틀을 정하고, 늦춘 알아채기 시간을 돌려준다. 보이는 공격이면 delay 그대로.
static func meet(e: Enemy, a: EnemyAttack, info: Dictionary, delay: float, tells := 1) -> float:
	if not on() or not hidden(a):
		return delay
	if c.is_empty():
		reset()
	var name: String = info["name"]
	var before := (SEEN_BOSS if e.data and e.data.is_boss else SEEN_REST) * maxi(e.difficulty_mode, 0) if a.data.draw_name == "" and not ZERO else 0  # 뽑기 기술은 어려움부터 = 처음
	var seen := int(_met.get(name, before))
	_met[name] = seen + 1
	var m := known(BotHands.f("pose_learn"), seen)
	var s: Array = info["serial"]
	info["pose"] = {"m": m, "turn": deg_to_rad(lerpf(TURN.y, TURN.x, m) * BotRng.n(&"pose_turn", s)),
		"far": 1.0 + lerpf(FAR.y, FAR.x, m) * (2.0 * BotRng.f(&"pose_far", s) - 1.0),
		"late": (float(BotHands.P.get("tw", 0.0)) + LATE_W * (1.0 - m)) * BotRng.n(&"pose_late", s) * a.windup_left()}
	BotCue.plan(e, a, info, CONFUSE * (1.0 - m), float(info["seen"]), tells)
	c["n"] += 1
	c["m"] += m
	return maxf(delay, BotHands.f("pose_react") + 0.1 * (BotRng.f(&"pose_react", s) - 0.5)) + CONFUSE * (1.0 - m)


## 지금 어림으로 보고 있나 (안 보이는 공격이고, 늦게 뜬 바닥도 아직 못 알아봄).
static func guessing(inf: Dictionary, now: float) -> bool:
	return on() and inf.has("pose") and not BotEyes.floor_known(inf, now)


## 어림한 남은 시간.
static func left_of(inf: Dictionary, left: float, now := 0.0) -> float:
	if BotCue.timed(inf, now):
		return left  # 번쩍을 봤다: 언제 치는지는 안다
	return maxf(left + float(inf["pose"]["late"]), 0.0)


## 어림한 넓이로 q가 맞을 자리인가: 가운데 둘레로 돌려 보고, 끝은 far배.
static func covers(inf: Dictionary, q: Vector2) -> bool:
	var a: EnemyAttack = inf["a"]
	var at := a.target_point if a.data.kind == EnemyAttackData.Kind.SLAM else a.aim_origin
	var off := q - at
	if off.length_squared() < 1.0:
		return true
	return off.length() <= SimHuman.edge(a, at, off.normalized().rotated(float(inf["pose"]["turn"]))) * float(inf["pose"]["far"])


## 셈 (판단마다 한 번): 어림이 진짜와 어긋난 수.
static func tally(inf: Dictionary, guess: bool, p: Vector2) -> void:
	if bool(inf["pose"].get("told", false)):
		return
	inf["pose"]["told"] = true
	var real := bool(BotSight.truth(SimDodge.sees.bind(inf["a"], p)))
	c["guess_hit" if guess else "guess_safe"] += 1
	if guess != real:
		c["wrong_hit" if guess else "wrong_safe"] += 1
