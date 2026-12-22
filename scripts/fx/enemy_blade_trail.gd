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
## 3D 동작(live_anim) → 다른 손 {bone, tip, blade_share} (와키 3연 베기는 왼손 부채, 12-22). 없는 동작은 처음 손.
var hands := {}
var _base := {}
var _grip_now := &""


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
	t.hands = c.get("hands", {})
	t._base = c
	p_e.add_child(f)
	p_e.add_child(t)
	p_e.set_meta(META, t)
	return t


func _process(_delta: float) -> void:
	if not is_instance_valid(e) or not is_instance_valid(fx) or e.attack == null:
		return
	if skips(e.attack.data):
		return
	grip(e.attack.data)
	if e.attack.windup_left() <= lead:  # 칼이 실제로 도는 구간: 예고 끝 직전부터 (예고 중 나머지는 그리지 않음)
		fx._left = maxf(fx._left, after)


## 이 공격을 휘두르는 손으로 띠를 옮긴다 (손이 바뀌면 옛 점은 버린다 — 두 손을 잇는 줄이 안 생기게).
func grip(d: EnemyAttackData) -> void:
	var key := d.live_anim if d != null and hands.has(String(d.live_anim)) else &""
	if key == _grip_now:
		return
	_grip_now = key
	var h: Dictionary = hands[String(key)] if key != &"" else _base
	fx._tip = h.get("tip", Vector3.ZERO)
	fx.share = float(h.get("blade_share", fx.data.blade_share))
	fx.set_meta(&"bone_name", String(h.get("bone", "RightHand")))
	fx._skel = null  # 뼈 번호를 다시 찾게
	fx._pts.clear()


func skips(d: EnemyAttackData) -> bool:
	return no_charge and d != null and d.kind == EnemyAttackData.Kind.CHARGE
