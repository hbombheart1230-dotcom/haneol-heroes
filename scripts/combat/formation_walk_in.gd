class_name FormationWalkIn
extends RefCounted
## 대형 걸어 들어오기 (FormationBrain에서 나눔, 12-13). 밖에 처진 대형은 멈춤·장전 중에도 영웅 쪽으로 걷고 겨누지 않는다.
## 걸어 들어오는 때: 가운데가 화면 안쪽(ranged_inset) 밖이거나 (A), 가운데는 안이어도 살아 있는 구성원 members_off_ratio 이상이
## 화면 밖이고 영웅과 stop_range보다 멀 때 (12-13 다음 손잡이). 그치면 halt_time 뒤 겨눔(예고) — FormationCycle.tick(walk_in).
## 속도는 영웅 걷는 속도 근처 (①), 막히면 그 주기는 그만 (walk_in_stall). 수치는 OffscreenCatchupData.
## 대형을 들고 있지 않는다 (FormationBrain이 들고 있으니 서로 붙들지 않게, 부를 때 넘김).

## 이번 틱 걸어 들어오는 가운데 속도 (0 = 아님): 구성원 자리 따라가기 하한 (FormationBrain.steer).
var speed := 0.0
## 걸어 들어오는데 가운데가 나아가지 못한 시간. walk_in_stall을 넘으면 이번 주기는 그만 (새 MOVE에서 0).
var stall := 0.0
## 이번 주기에 걸어 들어온 시간. walk_in_max를 넘으면 그 주기는 그만 (구성원이 자리로 못 가 멈춤에 갇히지 않게, 검토 12-13).
var walked := 0.0


## 새 움직임 단계 (FormationBrain.tick, cycle.entered == MOVE): 이번 주기 막힘·시간을 비운다.
func new_cycle() -> void:
	stall = 0.0
	walked = 0.0


## 이번 틱 걸어 들어오는지. 모이기·겨눔 중, 한 번 선 제자리 대형, 막혀 그만둔 주기는 아님.
func active(b: FormationBrain, player: Node2D) -> bool:
	return b.cycle.phase != FormationCycle.Phase.FORM and b.cycle.phase != FormationCycle.Phase.AIM and wants(b, player)


## 단계와 상관없이 걸어 들어와야 하는 자리인지. 겨누기 바로 앞에서도 묻는다 (FormationAim: 절반 넘게 화면 안이어야 일제 사격 시작, 12-29).
func wants(b: FormationBrain, player: Node2D) -> bool:
	if ShieldScreen.anchor(b) != Vector2.INF:
		return false  # 방패 벽이 데리고 걷는다
	var cu := OffscreenCatchup.get_default()
	if cu == null or not cu.enabled or not cu.formation_walk_in or b.spawner == null or not b.spawner.is_inside_tree():
		return false
	if (b.data.move == FormationData.Move.HOLD and b._held) \
			or stall >= cu.walk_in_stall or walked >= cu.walk_in_max:  # 막힘·너무 오래: 예전처럼 주기대로 (멈춤에 갇혀 안 쏘지 않게, 검토 12-13)
		return false
	var vp := b.spawner.get_viewport()
	if not inside(b, vp):
		return true
	return player != null and b.anchor.distance_to(player.global_position) > b.data.stop_range and members_off(b, vp, cu.members_off_ratio)


## 살아 있는 구성원 중 ratio 이상이 화면 밖(점이 보이는 곳 밖)인지. ratio <= 0이면 끔.
static func members_off(b: FormationBrain, vp: Viewport, ratio: float) -> bool:
	if ratio <= 0.0:
		return false
	var al := b.alive()
	if al.is_empty():
		return false
	var off := 0
	for e: Enemy in al:
		if OffscreenCatchup.is_off(vp, e.global_position, 0.0):
			off += 1
	return float(off) >= ratio * al.size()


## 가운데가 화면 안쪽에 들었나. 쏘는 줄은 발만이 아니라 그 자리에 선 몸의 가운데까지 (위에서 온 줄이 머리가 잘린 채 서서 못 쏘지 않게: PocketGuard.feet_rect와 같은 자).
static func inside(b: FormationBrain, vp: Viewport) -> bool:
	if not OffscreenCatchup.hold_ready(vp, b.anchor):
		return false
	for e: Enemy in b.alive():
		return not PocketGuard.body_in_view(e) or OffscreenCatchup.hold_ready(vp, b.anchor + e.data.sprite_offset * EnemySprite.look(e))
	return true


## 제자리(HOLD) 대형: 멈춤·장전 중에 걸어 들어왔어도 화면 안쪽에 들면 '섰음' (다시 영웅을 따라오지 않게, 12-10 독립 검토).
static func latch_hold(b: FormationBrain) -> void:
	if b.data.move == FormationData.Move.HOLD and not b._held and b.spawner and b.spawner.is_inside_tree() \
			and b.cycle.phase != FormationCycle.Phase.FORM and inside(b, b.spawner.get_viewport()):
		b._held = true


## 가운데를 영웅 쪽으로 (base = 원래 속도, 따라붙기 배율 포함). 뛰는 영웅도 따라잡게 (①), 순간이동 아님.
func step(b: FormationBrain, delta: float, player: Node2D, base: float) -> void:
	speed = OffscreenCatchup.walk_in_speed(base, player)
	walked += delta
	var to := player.global_position - b.anchor
	var dist := to.length()
	var was := b.anchor
	if dist >= 1.0:
		b.anchor = b.spawner.bounded(b.anchor + to / dist * minf(speed * delta, dist))
	var cu := OffscreenCatchup.get_default()
	stall = stall + delta if b.anchor.distance_to(was) < speed * delta * cu.stall_progress else 0.0  # 영웅 위에 닿아도 막힘으로 센다
