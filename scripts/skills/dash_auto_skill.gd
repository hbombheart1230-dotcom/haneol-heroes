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
## 걸음 기운 (W1): 걸으면 차고, 가득 찬 채 내닫으면 그 내닫기가 길게 나간다 (WalkChargeData, 긴 내닫기).
var walk := WalkCharge.new()
var _player: Player
## 지난 틱에 내닫는 중이었나 (내닫기가 끝나는 틱을 알아 fallback).
var _was_dashing := false
## 안 나간 내닫기가 끝났고, 이어 내닫기 틈이 지나기를 기다리는 중 (fallback).
var _pending := false


## 영웅의 내닫기 시작·끝에 잇는다 (tick이 처음에 부른다, 시험에서도 바로).
func attach(p: Player) -> void:
	if _player == p:
		return
	if _player and is_instance_valid(_player):
		_player.dash_started.disconnect(_on_dash_started)
		_player.dash_ended.disconnect(_on_dash_ended)
	_player = p
	p.dash_started.connect(_on_dash_started)
	p.dash_ended.connect(_on_dash_ended)


## 내닫기 시작 (PlayerDash.request가 거리 배율을 정한 뒤, 첫 걸음 전): 가득 찼으면 거리를 늘린다. 백스텝은 늘리지 않는다.
func _on_dash_started(d: Vector2) -> void:
	var p := _player
	if p == null or (p.dash_kind == DashDirection.Kind.BACK and p.hero and p.hero.dash_dir and p.hero.dash_dir.backstep_enabled):
		return
	p._dash_dk *= walk.begin_dash(p.global_position, d)
	_reserve(p)


## 파란 칸을 내닫기 칸에 지켜 둔다: 덤 비용(내닫아 친 대가)은 노란 칸만 쓴다 (WalkChargeData.spare_blue).
func _reserve(p: Player) -> void:
	p.dash.reserved = walk.stacks if walk.data.enabled and walk.data.spare_blue else 0


func _on_dash_ended() -> void:
	if _player:
		walk.end_dash(_player.global_position)


## SkillCaster.tick에서 매 틱. 반환: 이번 틱에 둘째 기술을 냈으면 true.
func tick(c: SkillCaster, delta: float) -> bool:
	var p := c.player
	if p == null or c.kit == null or not c.kit.dash_auto:
		return false
	if p.is_dead():
		_was_dashing = false
		_pending = false
		walk.reset_all()  # 쓰러지면 고리·쌓인 긴 내닫기를 비운다 (Codex 10c0b185)
		p.dash.reserved = 0
		return false
	attach(p)
	walk.tick(delta, p.walk_velocity(), p.move_speed, p.is_dashing(), p.dash.charges)
	_reserve(p)
	if not p.is_dashing():
		if _was_dashing and not _fired:
			_pending = true  # 피하는 데 쓴 내닫기: 잠깐(fallback_delay) 이어 내닫기를 기다린 뒤 가까운 적 쪽으로 (검토 12-08)
		_was_dashing = false
		_fired = false
		_prev = p.global_position
		if _pending and p._since_dash_end >= _fallback_wait(c, p):
			_pending = false
			return fallback(c, p, c.enemy_source.call())
		return false
	if p.dash_kind == DashDirection.Kind.BACK and p.hero and p.hero.dash_dir and p.hero.dash_dir.backstep_enabled:
		_fired = true  # 백스텝에서는 내닫기 자동 기술이 나가지 않는다
		return false
	_was_dashing = true
	_pending = false  # 이어 내닫기: 앞 내닫기의 대신 펼침은 버리고 이번 내닫기로 (닿으면 그대로, 안 닿으면 끝난 뒤 다시)
	var prev := _prev if _prev.is_finite() else p.dash_start_position()  # 내닫기 첫 틱: 박차고 나간 자리부터
	_prev = p.global_position
	var list: Array = c.enemy_source.call()
	var stop := walk.long_dash and walk.data.stop_on_hit and _hits_ahead(c, p, list, delta, prev)
	var fired := _try_cast(c, p, list, delta, prev)
	if stop:
		stop_long(p)
	return fired


## 긴 내닫기를 멈출 적: 내닫는 쪽 stop_cone_deg 안에서 닿은 적만 (옆·뒤에 붙은 적에서 빠져나가는 내닫기는 끝까지 — 검토 832e0753).
func _hits_ahead(c: SkillCaster, p: Player, list: Array, delta: float, prev: Vector2) -> bool:
	return touched(p, list, delta, c.kit.dash_auto_reach, walk.data.stop_cone_deg, prev) != null


func _try_cast(c: SkillCaster, p: Player, list: Array, delta: float, prev: Vector2) -> bool:
	if _fired or not c.is_ready(SkillCaster.Slot.DASH):
		return false
	var cone := c.kit.dash_auto_cone_deg
	var hit := touched(p, list, delta, c.kit.dash_auto_reach, cone, prev) if c.kit.dash_auto_needs_touch 		else ahead(p, list, c.kit.dash_auto_ahead_range, cone)
	if hit == null:
		return false
	_fired = true
	last_target = hit
	c.cast(SkillCaster.Slot.DASH, 0.0, c.kit.dash_auto_damage_mult * walk.mult())
	return true


## 피하는 데 쓴 내닫기 (끝날 때까지 안 나감): SkillKit.dash_auto_fallback_range 안 가장 가까운 적 쪽으로 둘째 기술을 펼친다.
## 몸을 그쪽으로 잠깐 돌린다. 아무도 없거나 대기 중이거나 백스텝이면 안 나감. 반환: 냈으면 true.
func fallback(c: SkillCaster, p: Player, list: Array) -> bool:
	var r := c.kit.dash_auto_fallback_range
	if _fired or r <= 0.0 or not c.is_ready(SkillCaster.Slot.DASH):
		return false
	if p.dash_kind == DashDirection.Kind.BACK and p.hero and p.hero.dash_dir and p.hero.dash_dir.backstep_enabled:
		return false
	var en := nearest(p.global_position, list, r)
	if en == null:
		return false
	_fired = true
	last_target = en
	var to := en.global_position - p.global_position
	FaceTarget.look(p, to, c.kit.dash_auto_fallback_turn)
	c.dash_aim = to
	c.cast(SkillCaster.Slot.DASH, 0.0, c.kit.dash_auto_damage_mult * walk.mult())
	c.dash_aim = Vector2.ZERO
	return true


## 펼치기 전 기다림: dash_auto_fallback_delay, 이어 내닫기 틈(chain_gap)이 있으면 그보다 길지 않게.
static func _fallback_wait(c: SkillCaster, p: Player) -> float:
	var w := c.kit.dash_auto_fallback_delay
	if p.hero and p.hero.dash_dir and p.hero.dash_dir.chain_gap > 0.0:
		w = minf(w, p.hero.dash_dir.chain_gap)
	return w


## at에서 range_px 안 가장 가까운 산 적 (어느 쪽이든).
static func nearest(at: Vector2, list: Array, range_px: float) -> Enemy:
	var best: Enemy = null
	var best_d := range_px
	for e in list:
		if not is_instance_valid(e):
			continue
		var en := e as Enemy
		if en == null or en.health.is_dead():
			continue
		var d := en.global_position.distance_to(at)
		if d <= best_d:
			best_d = d
			best = en
	return best


## 긴 내닫기가 적에 닿으면 그 자리에서 멈춘다 (사용자 2026-12-01 가안: 빈 곳으로 낼 때만 끝까지 — 적 너머로 지나쳐
## 되돌아 걷지 않게). 다음 걸음에서 끝나고(dash_ended → 자국), 끝 미끄러짐은 보통 내닫기 빠르기로.
## 남은 내닫기 시간만큼 무적은 그대로 준다 (피하기 시간은 긴 내닫기와 같게 — 검토 832e0753).
static func stop_long(p: Player) -> void:
	if p.is_dashing():
		p.grant_invulnerability(p._dash_time_left)
		p._dash_time_left = minf(p._dash_time_left, 0.000001)
		p._dash_dk = 1.0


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
		if d <= best_d and (cone_deg >= 360.0 or d < 1.0 or absf(dir.angle_to(off)) <= half):  # 360 = 어느 쪽이든 (바로 뒤 π는 float32라 half보다 살짝 큼)
			best_d = d
			best = en
	return best
