class_name DashAutoSkill
extends RefCounted
## 내닫아 치기 (사용자 2026-11-24 "내닫고 떼기가 헷갈린다"): 내닫기 길이 적에 닿으면 둘째 기술(Slot.DASH)이 저절로 나간다.
## 빈 곳으로 내닫으면 그냥 피하기. 쿨타임이면 지금의 돌진 타격(DashDirection)만. 켬·끔과 수치는 SkillKit (dash_auto*).
## 한 번 내닫는 동안 (이어 내닫기 포함, 내닫기가 끝날 때까지) 한 번만.

var _fired: bool = false
## 이번 내닫기에서 처음 닿은 적 (시험·보고용).
var last_target: Enemy
## 지난 틱 영웅 자리 (처음엔 NAN → 내닫기 시작 자리): 한 틱 걸음이 속도 × delta보다 길어도 건너뛰지 않게.
var _prev := Vector2(NAN, NAN)
## 걸음 기운 (W1): 걸으면 차고, 가득 찬 채 내닫아 치면 센 한 방 (WalkChargeData).
var walk := WalkCharge.new()
## 이번 내닫아 치기가 가득 찬 기운으로 나갔는지·고른 적·그때 체력 (_on_cast가 맞힘을 확인한 뒤 쓴다).
var _charged := {}


## SkillCaster.tick에서 매 틱. 반환: 이번 틱에 둘째 기술을 냈으면 true.
func tick(c: SkillCaster, delta: float) -> bool:
	var p := c.player
	if p == null or c.kit == null or not c.kit.dash_auto:
		return false
	if p.is_dead():
		walk.reset()  # 쓰러지면 기운·꼬리를 비운다 (Codex 10c0b185)
		return false
	if not c.skill_cast.is_connected(_on_cast):
		c.skill_cast.connect(_on_cast)
	walk.tick(delta, p.walk_velocity(), p.move_speed, p.is_dashing())
	if not p.is_dashing():
		_fired = false
		_prev = p.global_position
		return false
	if p.dash_kind == DashDirection.Kind.BACK and p.hero and p.hero.dash_dir and p.hero.dash_dir.backstep_enabled:
		_fired = true  # 백스텝에서는 내닫기 자동 기술이 나가지 않는다
		return false
	var prev := _prev if _prev.is_finite() else p.dash_start_position()  # 내닫기 첫 틱: 박차고 나간 자리부터
	_prev = p.global_position
	if _fired or not c.is_ready(SkillCaster.Slot.DASH):
		return false
	var list: Array = c.enemy_source.call()
	var cone := c.kit.dash_auto_cone_deg + (walk.data.cone_add_deg if walk.full() and c.kit.dash_auto_cone_deg > 0.0 else 0.0)
	var hit := touched(p, list, delta, c.kit.dash_auto_reach, cone, prev) if c.kit.dash_auto_needs_touch 		else ahead(p, list, c.kit.dash_auto_ahead_range, cone)
	if hit == null:
		return false
	_fired = true
	last_target = hit
	_charged = {"on": walk.full(), "target": hit, "hp": hit.health.current}  # 기운은 실제로 맞혔다는 알림(_on_cast) 뒤에 쓴다
	c.cast(SkillCaster.Slot.DASH, 0.0, c.kit.dash_auto_damage_mult * walk.mult())
	return true


## 둘째 기술(Slot.DASH)이 끝나 맞힌 수를 알릴 때 (SkillCaster.skill_cast): 가득 찬 채 냈고 하나라도 맞혔으면 기운을 쓴다.
## 면역 단계 등으로 피해가 0이면 기운은 그대로 남는다. 휘청은 고른 적이 실제로 피해를 입었고 잡몹일 때만 (우두머리·정예·중장병은 자세 규칙 그대로).
func _on_cast(slot: int, hits: int) -> void:
	if slot != SkillCaster.Slot.DASH or _charged.is_empty():
		return
	var ch := _charged
	_charged = {}
	if not ch["on"] or hits <= 0:
		return
	# 기술의 맞힌 수는 범위 안 대상 수일 수 있다 (순신 파도: 리팩터링 보존 집계, test_data) → 고른 적이 실제로 체력을 잃었거나
	# 쓰러졌을 때만 쓴다. 무적·면역 단계라 피해가 0이면 기운은 남는다 (Codex 32c8c457).
	var alive := is_instance_valid(ch["target"])
	var e: Enemy = ch["target"] as Enemy if alive else null
	var hurt := not alive or e.health.is_dead() or e.health.current < int(ch["hp"])
	if not hurt:
		return
	walk.spend()
	if e and walk.data.stagger_time > 0.0 and not e.health.is_dead() and not EnemyHits.is_armored(e):
		e.reaction.add_stagger(walk.data.stagger_time)


## 이번 틱 내닫기 길(방금 지나온 걸음 + 다음 걸음: 지금 자리 ∓ 속도 × delta)에 닿는 첫 적. reach: 몸 둘레에 더하는 거리(px).
## 지나온 걸음도 보는 까닭: 영웅이 SkillCaster보다 먼저 움직이면 빠른 내닫기는 한 틱에 적을 건너뛴다.
## prev(지난 틱 자리)를 주면 지나온 걸음은 거기서부터 (한 틱 걸음이 속도 × delta보다 긴 경우: 내닫기 첫 박차기 등).
## cone_deg > 0이면 내닫는 쪽 그 각도(전체) 안의 적만 (적을 향해 내닫을 때만).
static func touched(p: Player, list: Array, delta: float, reach: float, cone_deg: float, prev := Vector2(NAN, NAN)) -> Enemy:
	var from := p.global_position - p.velocity * delta
	if prev.is_finite() and prev.distance_squared_to(p.global_position) > from.distance_squared_to(p.global_position):
		from = prev
	var to := p.global_position + p.velocity * delta
	var dir := p.get_dash_direction()
	var half := deg_to_rad(cone_deg * 0.5)
	for e in list:
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.health.is_dead():
			continue
		var near := Geometry2D.get_closest_point_to_segment(en.global_position, from, to)
		if en.global_position.distance_to(near) > reach + en.body_radius * en.size_mult:
			continue
		if cone_deg > 0.0 and dir.length_squared() > 0.0001:
			var off := en.global_position - from
			if off.length_squared() > 1.0 and absf(dir.angle_to(off)) > half:
				continue
		return en
	return null


## 닿지 않아도 되는 영웅 (SkillKit.dash_auto_needs_touch 끔): 내닫는 쪽 cone_deg(전체) 안, range px 안의 가장 가까운 적.
static func ahead(p: Player, list: Array, range_px: float, cone_deg: float) -> Enemy:
	var dir := p.get_dash_direction()
	if dir.length_squared() < 0.0001:
		return null
	var half := deg_to_rad(maxf(cone_deg, 1.0) * 0.5)
	var best: Enemy = null
	var best_d := range_px
	for e in list:
		if not is_instance_valid(e):
			continue
		var en := e as Enemy
		if en == null or en.health.is_dead():
			continue
		var off := en.global_position - p.global_position
		var d := off.length()
		if d <= best_d and (d < 1.0 or absf(dir.angle_to(off)) <= half):
			best_d = d
			best = en
	return best
