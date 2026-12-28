class_name BossFrenzySwap
extends RefCounted
## 광폭 중 목록 밖에서 끼우는 공격도 광폭 빠르기로 (12-22 '광폭 = 쉼 없는 몰아치기'): 버릇 읽기(BossReads)·욕심 벌 털기(Brace)·
## 광폭 밀고 당기기(BossFrenzyShove)·받아치기 반격(HitCounter)은 공격 목록이 아닌 데이터(성질·틀·느낌·자세)에서 공격을 꺼내
## AttackSwap으로 끼운다 — 광폭이 갈아 끼운 목록(BossFrenzy.tuned_for)을 거치지 않아 광폭 전 빠르기 그대로 나갔다.
## 끼우기 전에 live(e, d)를 거치면 광폭 목록과 같은 손질을 한 사본 (우두머리마다 원본 → 사본 기억, 같은 공격은 늘 같은 사본 —
## 끼운 것과 견주는 되돌리기 표시가 그대로 맞게). 광폭이 아니거나 목록을 아직 안 갈아 끼웠으면 d 그대로.
##   표시(BossSpeedAfter.PRE/POST)가 있는 공격 (목록·단계 공격의 이름 짝): 목록과 똑같이 BossFrenzy.tuned_for.
##   표시가 없는 공격 (틀·느낌·성질 데이터): 광폭 뒤 빠르기 단계(BossSpeed.chosen_after)를 바로 건 사본을 tuned_for에 (바닥은 틀 읽기 바닥).
## 필살(큰 박자)은 일부러 빼고 그대로 (BossSpeed 머리말).

const MEMO := &"frenzy_live"
## 대장 평타 표시 (CommanderBasic.MARK, 시마즈 가지 12-22): 평타 예고 .70은 정해 둔 값 — 광폭 빠르기를 걸지 않는다 (글자 그대로 둬 그 클래스에 안 기댐).
const BASIC := &"commander_basic"


static func live(e: Enemy, d: EnemyAttackData) -> EnemyAttackData:
	if e == null or d == null or d.has_meta(BASIC) or not BossFrenzy.on(e) or e.has_meta(BossFrenzy.PENDING):
		return d
	var memo: Dictionary = e.get_meta(MEMO, {})
	if memo.has(d):
		return memo[d]
	for v in memo.values():
		if v == d:
			return d  # 이미 광폭 사본
	if e.attack and e.attack.patterns.has(d):
		return d  # 광폭 목록 안 공격 (이미 손질됨)
	var src := plain_after(e, d)
	var t := BossFrenzy.tuned_for(e, [src])
	var out := t[0] as EnemyAttackData if not t.is_empty() and t[0] else d
	memo[d] = out
	e.set_meta(MEMO, memo)
	return out


## 표시 없는 공격에 광폭 뒤 단계를 건 사본 (표시가 있거나 광폭 뒤 단계가 없으면 d 그대로 — tuned_for가 맡음).
static func plain_after(e: Enemy, d: EnemyAttackData) -> EnemyAttackData:
	if d.has_meta(BossSpeedAfter.POST) or not BossSpeedAfter.active():
		return d
	var post := BossSpeed.chosen_after()
	if post == null or post == BossSpeed.chosen():
		return d
	var fr: BossFrameData = e.data.boss_feel.frame if e.data and e.data.boss_feel else null
	var lo := Vector2(fr.read_min_windup, fr.chain_min_tell) if fr else Vector2(post.read_floor, post.chain_floor)
	return BossSpeed.attack_at(d, post, lo, e.difficulty_mode)
