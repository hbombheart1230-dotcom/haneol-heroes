class_name BossCage
extends RefCounted
## 디버프 CAGE 방패 우리 (오시와케 광폭 29): 내려찍은 원 둘레에 큰 쇠 방패가 둘러 떨어진다. 안에서는 걷기·공격·내닫기 다 되고, 방패만 못 지나간다.
## 나가는 길 둘: 늘 비어 있는 틈으로 나가기 · 방패 하나를 쳐서 넘어뜨리고 그 자리로 나가기. 나가면 대장이 비틀거린다. 놔두면 저절로 쓰러진다.
## 봇·시험이 읽는 곳: way_out() = 틈 쪽 (단위 벡터), standing(i), blocked(각).

const OUT := 12.0  ## 방패 줄을 이만큼 지나면 나온 것
const JUMP := 150.0  ## 한 틱에 이보다 멀리 옮겨졌으면 (순간 이동 기술) 막지 않는다

var d: BossDebuffData
var center := Vector2.ZERO
var gap := 0.0  # 틈 가운데 각
var step := 0.0  # 방패 하나가 막는 각
var angles := PackedFloat32Array()  # 방패마다 각
var hp := PackedInt32Array()
var until := 0.0
var broken := false
var _p: Player
var _last := Vector2.ZERO
var _view: BossCageView


func start(e: Enemy, data: BossDebuffData, p: Player, secs: float) -> void:
	_p = p
	until = EnemyAttack.now_sec() + secs
	plan(e, data, p, int(e.get_meta(BossDebuff.SERIAL, 0)))
	_last = p.global_position
	_listen(true)
	_view = MetaRef.live(e, BossDebuff.VIEW) as BossCageView
	if _view:
		_view.shut(self, p)


## 방패가 설 자리 (serial = 몇 번째 디버프: 틈이 좌우로 번갈아). 그림이 치기 직전에 미리 떨구려고도 부른다 (BossCageView).
func plan(e: Enemy, data: BossDebuffData, p: Player, serial: int) -> void:
	d = data
	center = e.attack.target_point if e.attack.target_point.distance_to(p.global_position) < d.cage_px else p.global_position
	var mode := e.difficulty_mode
	var n := maxi(int(BossDebuffData.at(d.shields, mode)), 1)
	var hole := deg_to_rad(BossDebuffData.at(d.gap_deg, mode))
	step = (TAU - hole) / n
	gap = _pick_gap(e, p, serial)
	for i in n:
		angles.append(gap + hole * 0.5 + step * (i + 0.5))
		hp.append(maxi(int(BossDebuffData.at(d.shield_hits, mode)), 1))


## 틈: 대장 반대쪽에서 옆으로 비낀 두 쪽 가운데 나갈 땅이 있는 쪽 (번갈아). 없으면 곧은 반대쪽, 그것도 없으면 대장 쪽.
func _pick_gap(e: Enemy, p: Player, serial: int) -> float:
	var away := (center - e.global_position).angle() if center.distance_to(e.global_position) > 1.0 else PI * 0.5
	var side := 1.0 if serial % 2 == 0 else -1.0
	var s := PilsalPushPlan.space_of(e, p)  # 걸을 곳 + 바위·소품
	s.boss_r = 0.0
	s.boss = Vector2.INF
	s.inner = Rect2()
	for turn: float in [side * 0.9, -side * 0.9, 0.0, side * 1.6, -side * 1.6, PI]:
		if PilsalPushPlan.room(center, Vector2.from_angle(away + turn), d.cage_px + 90.0, s) >= d.cage_px + 90.0:
			return away + turn
	return away


func way_out() -> Vector2:
	return Vector2.from_angle(gap)


func standing(i: int) -> bool:
	return hp[i] > 0


## 이 각에 선 방패가 있나.
func blocked(ang: float) -> bool:
	for i in angles.size():
		if hp[i] > 0 and absf(angle_difference(ang, angles[i])) <= step * 0.5:
			return true
	return false


## 끝났으면 true.
func tick(_e: Enemy, p: Player) -> bool:
	if EnemyAttack.now_sec() >= until or p.knock.active():
		return true
	var off := p.global_position - center
	var moved := p.global_position.distance_to(_last)
	var inner := d.cage_px - p.body_radius
	if off.length() > inner and blocked(off.angle()) and moved < JUMP:
		p.global_position = center + off.normalized() * inner  # 방패에 막힘: 둘레를 따라 미끄러진다
	elif off.length() > d.cage_px + OUT:
		broken = true
		return true
	_last = p.global_position
	return false


func clear(e: Enemy, _hero: Player) -> void:
	_listen(false)
	if is_instance_valid(_view):
		_view.open()
	if broken:
		BossDebuff.broke_free(e, d.break_reel)


## 예고 앞쪽(back_part)에서 과녁이 min_range보다 가까우면 뒤로 뛰어 물러나는 속도 (아니면 ZERO).
static func back_off(e: Enemy) -> Vector2:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.WINDUP or a.data.debuff == null or a.data.debuff.kind != BossDebuffData.Kind.CAGE:
		return Vector2.ZERO
	var off := e.global_position - a.target_point
	var left := (a.data.debuff.back_part - a.windup_ratio()) * a.data.windup
	var need := a.data.min_range - off.length()
	if left <= 0.0 or need <= 1.0:
		return Vector2.ZERO
	return (off.normalized() if off.length() > 1.0 else Vector2.UP) * minf(need / maxf(left, 0.05) * 1.6, a.data.debuff.back_speed)


# --- 방패 치기 ---

## 영웅의 평타·기술 신호를 듣는다 (이름 있는 함수로 잇고 끝나면 끊는다).
func _listen(on: bool) -> void:
	if not is_instance_valid(_p):
		return
	var aa := _p.get_node_or_null(^"AutoAttack") as AutoAttack
	var c := _p.get_node_or_null(^"SkillCaster") as SkillCaster
	var links: Array = []
	if aa:
		links.append([aa.melee_swung, _on_swung])
		links.append([aa.ranged_windup, _on_shot])
	if c:
		links.append([c.skill_cast, _on_cast])
	for l: Array in links:
		var sig: Signal = l[0]
		if on and not sig.is_connected(l[1]):
			sig.connect(l[1])
		elif not on and sig.is_connected(l[1]):
			sig.disconnect(l[1])


func _on_swung(way: Vector2, _hits: int) -> void:
	strike(way)


func _on_shot(way: Vector2) -> void:
	strike(way)


func _on_cast(_slot: SkillCaster.Slot, _hits: int) -> void:
	for i in angles.size():
		_dent(i, 2)


## 휘두른 쪽에 가장 곧게 선 가까운 방패 하나가 한 대 맞는다. 맞은 방패 번호 (없으면 -1).
func strike(way: Vector2) -> int:
	if not is_instance_valid(_p) or way == Vector2.ZERO:
		return -1
	var best := -1
	var least := INF
	for i in angles.size():
		var off := center + Vector2.from_angle(angles[i]) * d.cage_px - _p.global_position
		var turn := absf(way.angle_to(off))
		var cost := off.length() * (1.0 + turn)
		if hp[i] > 0 and off.length() < d.shield_reach and turn <= PI / 3.0 and cost < least:
			least = cost
			best = i
	if best >= 0:
		_dent(best, 1)
	return best


func _dent(i: int, n: int) -> void:
	if hp[i] <= 0:
		return
	hp[i] = maxi(hp[i] - n, 0)
	if is_instance_valid(_view):
		_view.dent(i, hp[i] <= 0)
