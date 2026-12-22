class_name OffscreenCatchup
extends RefCounted
## 화면 밖 적 따라붙기 (OffscreenCatchupData, 사용자 12-10): EnemySteer.chase·FormationBrain이 묻는다.
## 밖에 나간 시각은 적 meta에 (EnemyAttack.now_sec: 시뮬은 고정 틱 시간). 난수를 쓰지 않는다.
## 빼는 것: 데이터가 막은 적(EnemyData.offscreen_exempt: 의도된 화면 밖 동작), 세운 것(move_speed 0: 명량 고정 우두머리 등),
## 숨은 매복·솟는 중·도약 숨음·무적 틈·휩쓸기 중. 따라붙는 내닫기(BossChaseDash)·대형 자리는 각자 길.

const DATA_PATH := "res://data/combat/offscreen_catchup.tres"
const SINCE := &"offscreen_since"
## 이 초보다 오래 안 물었으면 밖에 있던 시간을 처음부터 다시 센다.
const GAP := 0.1

static var _data: OffscreenCatchupData


static func get_default() -> OffscreenCatchupData:
	if _data == null:
		_data = (load(DATA_PATH) as OffscreenCatchupData).duplicate()  # 사본: 시험이 바꾼 값이 캐시에 남지 않게 (reset이 정말 되돌림)
	return _data


## 시험·시뮬이 바꾼 값을 되돌린다.
static func reset() -> void:
	_data = null


## p가 판정 화면(흔들림 뺌) 밖인지 (가장자리 + margin). 카메라가 없으면 false.
static func is_off(vp: Viewport, p: Vector2, margin: float) -> bool:
	var r := CameraView.rect(vp)
	if r.size == Vector2.ZERO:
		return false
	return not r.grow(margin).has_point(p)


## 이 적이 따라붙기 대상인지 (밖인지와 상관없이).
static func eligible(e: Enemy) -> bool:
	if e == null or e.data == null or e.data.offscreen_exempt or e.data.move_speed <= 0.0 or not e.data.auto_target:
		return false
	if e.health == null or e.health.is_dead() or e.phase_invuln > 0.0:
		return false
	if BossBreakCheck.checking(e) or (BossFrenzy.on(e) and not CommanderBasic.catches_up(e)):  # 보스 틀 깨기·광폭 동안은 틀 속도만 (19.2 합치기, Codex 192 high)
		return false
	if SpawnEntry.rising(e) or EnemyLeap.is_hidden(e):
		return false
	if e.brain and e.brain.sweep_left > 0.0:  # 휩쓸기(무리 사건)는 일부러 화면을 가로질러 나간다
		return false
	return not (e.brain and e.brain.style() == EnemyBehaviourData.Style.AMBUSH and not e.brain.revealed)


## 이 적의 배율 (단단함·원거리 중 큰 쪽).
static func mult_for(e: Enemy, d: OffscreenCatchupData) -> float:
	var k := d.mult_normal
	if is_ranged(e):
		k = maxf(k, d.mult_ranged)
	if e.data.is_elite or e.data.is_boss or e.data.boss_feel != null or e.data.super_armor:
		k = maxf(k, d.mult_hard)
	if BossFrenzy.on(e):  # 광폭 걷기 위에 곱하지 않는다: 화면 밖 빠르기는 광폭 전과 같게 (시마즈 12-22, catches_up인 대장만 여기 온다)
		k = maxf(k / maxf(BossSpeedAfter.move_ratio(e), 0.01), 1.0)
	return k


static func is_ranged(e: Enemy) -> bool:
	if e.data.preferred_range > 0.0:
		return true
	var a: EnemyAttackData = e.attack.data if e.attack and e.attack.data else e.data.attack
	return a != null and a.kind == EnemyAttackData.Kind.SHOOT


## 이번 틱 이동 배율 (1 = 평소). 밖에 delay초 넘게 '이어서' 있으면 mult_for. 화면 안이면 시각을 지운다.
## 원거리는 화면 안쪽 ranged_inset px까지 와야 '안' (가장자리 바깥 띠에 반쯤 걸쳐 서지 않게, 독립 검토).
## meta = Vector2(밖에서 센 처음 시각, 마지막으로 본 시각): 공격·내닫기 등으로 이 길을 안 지난 틈이 GAP초를 넘으면 처음부터 다시 센다
## (그 사이 화면에 들어왔다 나갔을 수 있으니, 독립 검토).
static func mult(e: Enemy) -> float:
	var d := get_default()
	if d == null or not d.enabled or not e.is_inside_tree():
		return 1.0
	var m := -d.ranged_inset if e.data and is_ranged(e) else d.margin
	if not eligible(e) or not is_off(e.get_viewport(), e.global_position, m):
		if e.has_meta(SINCE):
			e.remove_meta(SINCE)
		return 1.0
	var now := EnemyAttack.now_sec()
	var s: Vector2 = e.get_meta(SINCE, Vector2(now, now))
	if now - s.y > GAP:
		s.x = now
	e.set_meta(SINCE, Vector2(s.x, now))
	return mult_for(e, d) if now - s.x >= d.delay else 1.0


## 걸어 들어오는 등장 자리의 화면 밖 여유 (SpawnEntry.walk_in_point): 원거리면 ranged_walk_in_margin (더 가깝게), 아니면 base.
static func walk_in_margin(d: EnemyData, base: float) -> float:
	var c := get_default()
	if c == null or not c.enabled or d == null or c.ranged_walk_in_margin < 0.0:
		return base
	var a := d.attack
	if d.preferred_range > 0.0 or (a != null and a.kind == EnemyAttackData.Kind.SHOOT):
		return minf(base, c.ranged_walk_in_margin)
	return base


## 발 기준 자리에서 그림이 화면 쪽으로 넘어오는 만큼 (옆, 아래 가장자리): 그림 가운데가 발 위 |sprite_offset.y|라 옆 반폭 ≈ 그만큼, 위로 두 배.
static func sprite_pad(d: EnemyData) -> Vector2:
	if d == null:
		return Vector2.ZERO
	var oy := absf(d.sprite_offset.y)
	return Vector2(oy, oy * 2.0)


## 제자리 대형(HOLD)의 가운데가 화면 안쪽 ranged_inset까지 들어왔는지 (아니면 먼저 걸어 들어온 뒤 선다, 12-10). 끔이면 true.
static func hold_ready(vp: Viewport, anchor: Vector2) -> bool:
	var c := get_default()
	return c == null or not c.enabled or not is_off(vp, anchor, -c.ranged_inset)


## 대형 가운데 (FormationBrain._move_anchor): 다가올 때만, 구성원 종류 배율, delay는 대형이 센다. 끔·뺀 구성원이면 1.
static func anchor_mult(member: EnemyData, approaching: bool, off_for: float) -> float:
	var d := get_default()
	if d == null or not d.enabled or member == null or member.offscreen_exempt or not approaching or off_for < d.delay:
		return 1.0
	var k := d.mult_normal
	var a := member.attack
	if member.preferred_range > 0.0 or (a != null and a.kind == EnemyAttackData.Kind.SHOOT):
		k = maxf(k, d.mult_ranged)
	if member.is_elite or member.boss_feel != null or member.super_armor:
		k = maxf(k, d.mult_hard)
	return k


## 거리 유지형이 화면 안 가장자리(edge_keep 안쪽)에 있어 물러나면 화면 밖으로 나갈 때: 물러나지 않고 선다.
static func hold_edge(e: Enemy, away: Vector2) -> bool:
	var d := get_default()
	if d == null or not d.enabled or not e.is_inside_tree() or away == Vector2.ZERO:
		return false
	var r := CameraView.rect(e.get_viewport())
	if r.size == Vector2.ZERO:
		return false
	return not r.grow(-d.edge_keep).has_point(e.global_position + away.normalized() * d.edge_keep)


## 걸어 들어오는 대형 가운데 속도 (12-13 ①): 원래 속도와 영웅 걷는 속도 × walk_in_hero_mult 중 큰 쪽.
static func walk_in_speed(base: float, player: Node2D) -> float:
	var d := get_default()
	var p := player as Player
	if d == null or not d.enabled or d.walk_in_hero_mult <= 0.0 or p == null:
		return base
	return maxf(base, p.move_speed * d.walk_in_hero_mult)


## 세로 화면에서 대형이 맞춰야 할 옆 폭 (12-13 ②). 0 = 맞추지 않음 (가로·끔·화면 없음).
static func fit_width(vp: Viewport) -> float:
	var d := get_default()
	if d == null or not d.enabled or not d.portrait_fit or vp == null:
		return 0.0
	var r := CameraView.rect(vp)
	if r.size == Vector2.ZERO or r.size.y <= r.size.x:
		return 0.0
	return maxf(r.size.x - 2.0 * d.fit_margin, 1.0)
