class_name ChainLashFx
extends Node2D
## 와키 사슬 끝 베기 (29): 손에서 맞는 자리까지 쇠사슬이 0.2초 스치고 거둔다 — 원이 어디서 온 공격인지 이어지게.
## 쇠사슬 디버프(BossChainView)는 몸에 감겨 팽팽히 남고, 이것은 걸지 않고 바로 돌아간다. 고리 그림·그늘은 같은 ChainLinks.
## 그림만 (판정·시간 그대로). 어느 기술에 붙나 = BossElementSet.lash_moves.

const LINKS := preload("res://data/fx/kur_chain_links.tres")
const SHADOW := Color(0.0, 0.0, 0.02, 1.0)
const OUT := 0.06
const STAY := 0.03
const BACK := 0.11
## 이보다 가까우면 안 그린다: 뻗을 자리가 없어 대장 몸 앞에 뭉쳤다 (원소③ 세션 12-24). 원은 바로 앞이라 이을 것도 없다.
const MIN_PX := 160.0
const HAND := 72.0  ## 손 높이 (px, 발에서). 무기 끝 기록은 다 휘두른 발치라 못 쓴다. 사슬 돌리는 높이(BossChainView.LIFT)의 0.75.
## 걸린 디버프 표시 (= BossDebuff.META). BossDebuff·BossChainView를 이름으로 부르면 SkillVfxData → 적 공격 그림 → 여기 → 디버프 → FarAnswers의 자료로
## 도는 읽기 고리가 생겨, 디버프 시험을 혼자 돌리면 스크립트가 안 읽혔다. 값이 같은지는 test_chain_lash가 본다.
const DEBUFF := &"boss_debuff"
const META := &"chain_lash"  ## 적에게 걸어 둔 이번 사슬 (StrikeLift가 맞힌 순간 막 위로)

var boss: WeakRef
var _hand := Vector2.ZERO  # 대장 자리 기준
var _at := Vector2.ZERO
var _t := 0.0
var _serial := 0
var stay := STAY
var _links: ChainLinks


## 치는 순간 (CommanderBasicFx.strike가 부름): 사슬 기술이면 던진다.
static func strike(e: Enemy, d: EnemyAttackData) -> ChainLashFx:
	var s := e.data.attack_fx.element_set() if e != null and e.data and e.data.attack_fx else null
	if s == null or d == null or e.attack == null or e.get_parent() == null or not s.lash_moves.has(BossElementFx.move_id(d)):
		return null
	if e.global_position.distance_to(e.attack.target_point) < MIN_PX:
		return null
	if e.has_meta(DEBUFF):  # 걸린 쇠사슬이 아직 팽팽하면 그것이 이미 잇는다 (사슬 두 줄 금지)
		return null
	var v := ChainLashFx.new()
	v.boss = weakref(e)
	v._serial = e.attack.windup_serial
	e.set_meta(META, v)
	v.z_index = 7  # 몸 위 (BossChainView와 같은 층)
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 그늘은 몸 뒤 바닥에
	v.global_position = Vector2.ZERO
	v._at = e.attack.target_point
	v._hand = Vector2(0, -HAND)
	var w := FxWeightData.data()
	var k := w.width(FxWeightData.tier_of(e, d)) / w.width(BossFxFrame.BASE_TIER)
	var links := LINKS
	if k > 1.0:  # 어려움·지옥 (37): 같은 고리를 더 굵게, 물고 있는 것도 조금 더 길게
		links = LINKS.duplicate() as ChainLinksData
		links.link_px = LINKS.link_px * k
		v.stay += w.finish_hold
	v._links = ChainLinks.make(v, links, Color(SHADOW, links.shadow_alpha), -v._hand, true)
	var from := e.global_position + v._hand
	v._links.begin_fly(from, v._at)
	return v


## 뻗은 몫 (순수, 시험용): 0 = 손, 1 = 맞는 자리.
static func reach(t: float, hold: float = STAY) -> float:
	if t < OUT:
		return ease(t / OUT, 0.5)
	return 1.0 - ease(clampf((t - OUT - hold) / BACK, 0.0, 1.0), 1.6)


func _process(delta: float) -> void:
	_t += delta
	var e := boss.get_ref() as Enemy
	if e == null or _t >= OUT + stay + BACK:
		queue_free()
		return
	var from := e.global_position + _hand
	_links.tick(delta, from, from.lerp(_at, maxf(reach(_t, stay), 0.02)), 1.0)
