class_name EnemyBladeTrail
extends Node
## 적장 칼끝 붓 띠 (12-20 메인): 실시간 3D 적(EnemySprite3D 리그)의 손뼈 + 칼끝을 영웅과 같은 BladeTrailFx로 그린다.
## 예고 중에는 그리지 않고, 실제로 휘두르는 구간만 — 예고 끝 lead초 전부터 친 뒤 after초까지 (BladeTrailData.enemies[적 id]).
## BladeTrailFx API는 그대로 쓴다 (영웅 attach 대신 같은 칸을 적 설정으로 채움). 적 id가 늘면 데이터만 적는다.
## enemies[id].slash가 있으면 붓 한 획(BladeSlashFx, 12-22): 그 공격의 3D 동작이 실제로 휘두르는 구간(strike_i 앞 칸 → 맞닿음)
## 전체를 긋고, 친 뒤 SETTLE초에 멈춘다 (고정 lead 0.12초는 갈다합 도끼 0.33초의 뒤 절반만, after 0.26초는 칼 거두는 길까지 그렸다).

const META := &"enemy_blade_trail"
const SETTLE := 0.07
## 지나가는 획(slash.trail)이 지나는 자리: 맞는 부채 반지름 · 반각의 이 몫 (붓 폭까지 부채 안).
const SWEEP_R := 0.78
const SWEEP_A := 0.92

var e: Enemy
var fx: BladeTrailFx
var lead := 0.12
var after := 0.18
## 돌진(CHARGE) 동안은 안 그림: 몸이 훌쩍 날아가면 띠가 곧은 막대로 늘어나 다음 예고 위에 떴다 (죽림공 뛰어 덮치기, 12-22 메인).
var no_charge := false
var slash: BladeSlashFx
var _settle := 0.0
var _side := 1.0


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
	var sl: Dictionary = c.get("slash", {})
	var f: BladeTrailFx = BladeTrailFx.new() if sl.is_empty() else BladeSlashFx.new()
	f.data = d
	f.rig = rig
	f.sprite = p_e.sprite
	f._tip = c.get("tip", Vector3.ZERO)
	f.color = c.get("color", d.color)
	f.edge = c.get("edge", f.edge)
	f.rim_ink = float(c.get("rim_ink", 0.0))
	f.share = float(c.get("blade_share", d.blade_share))
	f.life = float(c.get("life", d.life))
	if f is BladeSlashFx:
		(f as BladeSlashFx).setup(sl)
	f.set_meta(&"bone_name", String(c.get("bone", "RightHand")))
	f.name = "BladeTrailFx"
	var t := EnemyBladeTrail.new()
	t.name = "EnemyBladeTrail"
	t.e = p_e
	t.fx = f
	t.slash = f as BladeSlashFx
	t.lead = float(c.get("lead", t.lead))
	t.after = float(c.get("after", t.after))
	t.no_charge = bool(c.get("no_charge", false))
	p_e.add_child(f)
	p_e.add_child(t)
	p_e.set_meta(META, t)
	return t


## 이 공격에 제 그림이 있나 (휘두름·맞닿음 칸 또는 원소 획).
static func has_art(d: EnemyAttackData, fx_set: EnemyFxSet) -> bool:
	if d == null or CommanderBasic.is_basic(d):  # 평타는 그림이 없다 (칼붓만)
		return false
	if EnemyAttackFx.pick(d, fx_set, EnemyFxSet.Slot.STRIKE) or EnemyAttackFx.pick(d, fx_set, EnemyFxSet.Slot.IMPACT):
		return true
	return BossElementFx.on(fx_set) and fx_set.element_set().strike_for(int(d.kind)) != null


## 이 공격이 실제로 휘두르기 시작하는 때 (칠 때까지 남은 초): 3D 동작의 꼭대기 → 맞닿음 (LiveAttackMotion.windup_index와 같은 식).
func swing_lead() -> float:
	var a := e.attack
	var l := fx.rig.get("data") as Live3DHeroData
	var clip: Dictionary = l.clip(EnemySprite3D.live_key(e, String(a.data.anim), l)) if l else {}
	if not clip.has("strike_i"):
		return lead
	var times: Array = clip["times"]
	var s := mini(int(clip["strike_i"]), times.size() - 1)
	if s <= 0:
		return lead
	var secs := (float(times[s]) - float(times[s - 1])) / maxf(BossCommit.swing_mult(a.data) * CommanderBasic.swing_speed(e), 0.1)
	return clampf(secs, 0.0, LiveAttackMotion.strike_total(a) * 0.5) + 0.03


func _process(delta: float) -> void:
	if not is_instance_valid(e) or not is_instance_valid(fx) or e.attack == null:
		return
	if skips(e.attack.data) or (fx.data.enemies_only_plain and has_art(e.attack.data, e.data.attack_fx if e.data else null)):
		if slash:
			slash.finish()
		return  # 획은 하나: 기술 그림이 그린다
	if slash:
		var a := e.attack
		if a.state == EnemyAttack.State.WINDUP:
			_settle = 0.0 if slash.trail else SETTLE
			if (1.0 - a.strike_progress()) * LiveAttackMotion.strike_total(a) <= swing_lead():
				if slash.trail:
					_sweep(a)
				else:
					slash.begin(a.data.kind == EnemyAttackData.Kind.SLAM)
		elif slash.drawing:
			_settle -= delta
			if _settle <= 0.0:
				slash.finish()
		return
	if e.attack.windup_left() <= lead:  # 칼이 실제로 도는 구간: 예고 끝 직전부터 (예고 중 나머지는 그리지 않음)
		fx._left = maxf(fx._left, after)


## 지나가는 획: 휘두름 동안 칼이 있는 쪽에서 반대쪽으로 맞는 부채를 쓸고 간다 (치는 순간 끝에 닿고, 꼬리부터 사라진다).
func _sweep(a: EnemyAttack) -> void:
	if not slash.drawing:
		slash.begin(false)
		var tip := slash.tip_now()
		_side = 1.0 if tip == Vector2.INF or a.aim_dir.cross(tip - a.aim_origin) >= 0.0 else -1.0
	var lead_s := maxf(swing_lead() - 0.03, 0.05)
	var left := (1.0 - a.strike_progress()) * LiveAttackMotion.strike_total(a)
	slash.put(sweep_at(a.aim_origin, a.aim_dir, a.data.radius, a.data.angle_degrees, _side, 1.0 - left / lead_s))


## 순수: 휘두름 u(0~1)일 때 획 앞머리 자리.
static func sweep_at(origin: Vector2, aim: Vector2, radius: float, angle_deg: float, side: float, u: float) -> Vector2:
	var half := deg_to_rad(angle_deg) * 0.5 * SWEEP_A
	return origin + aim.normalized().rotated(half * side * (1.0 - 2.0 * smoothstep(0.0, 1.0, clampf(u, 0.0, 1.0)))) * radius * SWEEP_R


func skips(d: EnemyAttackData) -> bool:
	return no_charge and d != null and d.kind == EnemyAttackData.Kind.CHARGE
