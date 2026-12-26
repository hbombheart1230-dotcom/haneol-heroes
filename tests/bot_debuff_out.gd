class_name BotDebuffOut
extends RefCounted
## 손 봇 11판 (12-24): 대장 디버프에 걸린 뒤 빠져나오기 (빌드 25, BossDebuff). 걸리기 전의 예고는 다른 예고처럼 본다 (BotEyes — 처음 보면 잘 못 읽음).
##  사슬에 걸림 (TETHER, 와키): 내닫기 한 번이면 끊긴다 → 알아챈 뒤 대장 반대쪽으로 내닫는다 (방향 오차 = 그 손의 aim_err). 내닫기가 없으면 그대로 끌려간다.
##  삼켜짐 (SWALLOW, 오이당): 두드릴수록 빨리 뱉는다 → 알아챈 뒤 평소 탭 빠르기로 두드린다. 그 전에는 손을 안 쓴다 (평소 연타가 저절로 풀어 주지 않게).
## 알아채기까지 = 그 손의 react (걸릴 때마다 한 번) + 처음 READS번은 위 띠 글을 읽는 시간 (BotProfile.ANSWER_READ) — 게임도 글을 판마다 두 번만 띄운다.
## 화면에 보이는 것만: 사슬·뱃속 그림과 글. 남은 시간·끌리는 빠르기는 읽지 않는다. 클래스가 없는 빌드(24 이하)에서도 읽히게 표시(meta) 이름으로 읽는다.

const HELD := &"boss_debuffed"  # 영웅 meta (BossDebuff.HELD)
const RUN := &"boss_debuff"  # 우두머리 meta: 지금 도는 실행 (BossTether · BossSwallow)
const READS := 2

static var _on := false
static var _n := 0
static var _see_at := INF
static var _tap := 0.0
static var c := {}


static func reset() -> void:
	c = {"tether": 0, "tether_dash": 0, "swallow": 0, "taps": 0, "late_s": 0.0}
	_on = false
	_n = 0
	_see_at = INF
	_tap = 0.0


## 순수: 알아채기까지 (초).
static func notice(react: float, nth: int, read: float) -> float:
	return react + (read if nth <= READS else 0.0)


## 순수: 걸린 것의 종류 ("tether" · "swallow" · "").
static func kind_of(run: Object) -> String:
	if run == null:
		return ""
	return "swallow" if run.has_method(&"inside") else ("tether" if &"broken" in run else "")


## 매 틱 (BotDecision, 피하는 손만): "swallow" 삼켜져 있다 (이 틱의 다른 입력은 없다) · "tether" 사슬에 걸려 있다 · "".
static func tick(bot: StageSim, boss: Enemy, now: float) -> String:
	if c.is_empty():
		reset()
	var p := bot.player
	var run: Object = boss.get_meta(RUN) as Object if boss != null and is_instance_valid(boss) and boss.has_meta(RUN) and p.has_meta(HELD) else null
	var kind := kind_of(run)
	if kind == "":
		_on = false
		return ""
	if not _on:
		_on = true
		_n += 1
		c[kind] += 1
		var re: Array = BotHands.P["react"]
		var react := BotRng.range_f(&"debuff_react", [_n], float(re[0]), float(re[1]))
		var data := run.get(&"d") as BossDebuffData
		_see_at = now + (react + BotHints.meet(boss, str(BossDebuffData.Kind.find_key(data.kind)), null, BotProfile.ANSWER_READ,
			BossDebuffData.at(data.seconds, boss.difficulty_mode)) if BotHints.on() and data
			else notice(react, _n, BotProfile.ANSWER_READ))
		_tap = 0.0
	if now < _see_at:
		c["late_s"] += BotDecision.DT
		return kind
	if kind == "tether":
		if not p.is_dashing() and p.dash.can_consume():
			var away: Vector2 = run.call(&"way_out") if run.has_method(&"way_out") else p.global_position - boss.global_position  # 방패 우리(29)는 틈으로
			var dir := away.normalized() if away.length_squared() > 1.0 else Vector2.DOWN
			if BotLift.dash(p, dir.rotated(deg_to_rad(BotRng.range_f(&"debuff_aim", [_n], -BotHands.f("aim_err"), BotHands.f("aim_err"))))):
				c["tether_dash"] += 1
		return kind
	_tap -= BotDecision.DT
	if _tap <= 0.0 and BotLift.may_tap():
		_tap = BossSim.TAP_GAP
		BotLift.note("tap")
		if BotFinger.active():
			BotFinger.tap()
		else:
			BotSwap.real(bot.caster.combo_tap)  # 삼켜진 동안의 탭은 두드림 한 번이 된다 (SkillCaster.combo_tap → HeroHinder.struggle)
		c["taps"] += 1
	return kind
