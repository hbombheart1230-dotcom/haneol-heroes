class_name EnemyBladeTrail
extends Node
## 적장 칼끝 붓 띠 (12-20 메인): 실시간 3D 적(EnemySprite3D 리그)의 손뼈 + 칼끝을 영웅과 같은 BladeTrailFx로 그린다.
## 예고 중에는 그리지 않고, 실제로 휘두르는 구간만 — 예고 끝 lead초 전부터 친 뒤 after초까지 (BladeTrailData.enemies[적 id]).
## BladeTrailFx API는 그대로 쓴다 (영웅 attach 대신 같은 칸을 적 설정으로 채움). 적 id가 늘면 데이터만 적는다.

const META := &"enemy_blade_trail"

var e: Enemy
var fx: BladeTrailFx
var lead := 0.12
var after := 0.18
## 돌진(CHARGE) 동안은 안 그림: 몸이 훌쩍 날아가면 띠가 곧은 막대로 늘어나 다음 예고 위에 떴다 (죽림공 뛰어 덮치기, 12-22 메인).
var no_charge := false
## 이 3D 동작(live_anim)들엔 안 그림 (와키 3연 베기 12-22: 왼손 부채로 휘두르고 바람 한 획만).
var skip_anims := []


## 예고 시작에 부른다: 붙어 있지 않으면 붙인다 (적 id가 enemies에 있고 3D 리그가 있을 때만). 붙었으면 그 띠.
static func ensure(p_e: Enemy) -> EnemyBladeTrail:
	if p_e == null or p_e.data == null or not BladeTrailFx.enabled:
		return null
	var held := MetaRef.live(p_e, META) as EnemyBladeTrail
	if held != null:
		return held
	var d := BladeTrailFx.load_data()
	var rig := EnemySprite3D.rig_of(p_e)
	if d == null or rig == null or p_e.sprite == null or not d.enemies.has(String(p_e.data.id)):
		return null
	var c: Dictionary = d.enemies[String(p_e.data.id)]
	var f := BladeTrailFx.new()
	f.data = d
	f.rig = rig
	f.sprite = p_e.sprite
	f._tip = c.get("tip", Vector3.ZERO)
	f.color = c.get("color", d.color)
	f.edge = c.get("edge", f.edge)
	f.rim_ink = float(c.get("rim_ink", 0.0))
	f.share = float(c.get("blade_share", d.blade_share))
	f.life = float(c.get("life", d.life))
	f.set_meta(&"bone_name", String(c.get("bone", "RightHand")))
	f.name = "BladeTrailFx"
	var t := EnemyBladeTrail.new()
	t.name = "EnemyBladeTrail"
	t.e = p_e
	t.fx = f
	t.lead = float(c.get("lead", t.lead))
	t.after = float(c.get("after", t.after))
	t.no_charge = bool(c.get("no_charge", false))
	t.skip_anims = c.get("skip_anims", [])
	p_e.add_child(f)
	p_e.add_child(t)
	p_e.set_meta(META, t)
	return t


## 이 적의 손 자리 (월드 좌표, 3D 몸이 없거나 뼈를 못 읽으면 INF).
static func hand(p_e: Enemy) -> Vector2:
	var t := ensure(p_e)
	return t.fx.hand_at() if t and is_instance_valid(t.fx) else Vector2.INF


## 이 공격에 제 그림이 있나 (휘두름·맞닿음 칸 또는 원소 획).
static func has_art(d: EnemyAttackData, fx_set: EnemyFxSet) -> bool:
	if d == null:
		return false
	if CommanderBasic.is_basic(d):  # 대장 평타는 몸동작만 (12-22 메인: 획은 예고 안에 뜬 칼날 조각처럼 보여 뺌)
		return true
	if fx_set and fx_set.element_set() and fx_set.element_set().cut_for(BossElementFx.move_id(d), d):  # 벤 자국 한 획 (BladeCutFx): 허리 높이에 띠가 하나 더 떠 두 번 벤 것처럼 보였다 (12-25)
		return true
	if RoadFx.of(fx_set, d) or BossElementFx.band_brush(fx_set, d):
		return true
	if EnemyAttackFx.pick(d, fx_set, EnemyFxSet.Slot.STRIKE) or EnemyAttackFx.pick(d, fx_set, EnemyFxSet.Slot.IMPACT):
		return true
	return BossElementFx.on(fx_set) and fx_set.element_set().strike_for(int(d.kind)) != null


func _process(_delta: float) -> void:
	if not is_instance_valid(e) or not is_instance_valid(fx) or e.attack == null:
		return
	if skips(e.attack.data):
		return
	if fx.data.enemies_only_plain and has_art(e.attack.data, e.data.attack_fx if e.data else null):
		return  # 획은 하나: 기술 그림이 그린다
	if e.attack.windup_left() <= lead:  # 칼이 실제로 도는 구간: 예고 끝 직전부터 (예고 중 나머지는 그리지 않음)
		fx._left = maxf(fx._left, after)


func skips(d: EnemyAttackData) -> bool:
	return d != null and ((no_charge and d.kind == EnemyAttackData.Kind.CHARGE) or skip_anims.has(String(d.live_anim)))
