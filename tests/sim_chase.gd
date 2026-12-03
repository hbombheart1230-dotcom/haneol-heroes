class_name SimChase
extends RefCounted
## 봇이 물러나며 쏘는·도망치는 상대를 붙잡는 법 (사람처럼): 가는 쪽 앞을 겨눠 다가가고(예측), 판 가운데 쪽에서 다가가 벽 쪽으로
## 몰고, 멀면 내닫기로 붙는다 (내닫기 하나는 피하기로 남김). 서서 버티는 상대에겐 지금과 같다 (멀어지는 상대만).
## HH_CHASE=0이면 예전대로 (곧장 다가감). 사임당 한산·경복궁 셋, v05 초충도2 셋 120초 끊김 (혼자 남은 명수·명궁) — 메인 2026-12-04.

static var ON := OS.get_environment("HH_CHASE") != "0"
## 앞을 겨누는 시간(초), 상대 안쪽(판 가운데 쪽)에 설 비율(손 닿는 거리 want 대비), 내닫기로 붙는 거리(want + 이만큼).
const LEAD := 0.5
const INSIDE := 0.6
const DASH_GAP := 180.0


## 쫓는 상대인가: 거리를 지키는 적(preferred_range)·물러나며 겨누는 적·지금 멀어지는 적.
static func fleeing(t: Enemy, p: Vector2) -> bool:
	if t == null or not is_instance_valid(t) or t.data == null:
		return false
	if t.data.preferred_range > 0.0 or (t.attack and t.attack.data and t.attack.data.kite_while_aiming > 0.0):
		return true
	return t.velocity.dot(t.global_position - p) > 0.0 and t.velocity.length() > 20.0


## 다가갈 방향 (상대 앞을 겨누고, 판 가운데 쪽에서). 쫓는 상대가 아니면 곧장.
static func move_dir(sim: BossSim, t: Enemy, want: float) -> Vector2:
	var p := sim.player.global_position
	var to := t.global_position - p
	if not ON or not fleeing(t, p):
		return to.normalized()
	var ahead := t.global_position + t.velocity * LEAD
	var c := center(sim)
	var out := ahead - c
	var goal := ahead - out.normalized() * want * INSIDE if out.length() > want else ahead
	var d := goal - p
	return d.normalized() if d.length_squared() > 1.0 else to.normalized()


## 멀면 내닫기로 붙는다 (내닫기 둘 이상일 때만 — 하나는 피하기로).
static func maybe_dash(sim: BossSim, t: Enemy, want: float) -> void:
	var p := sim.player
	if not ON or p.is_dashing() or p.dash == null or p.dash.charges < 2 or not fleeing(t, p.global_position):
		return
	var to := (t.global_position + t.velocity * LEAD) - p.global_position
	if to.length() > want + DASH_GAP:
		p.request_dash(to.normalized())


## 판 가운데 (걸을 수 있는 곳 무게중심 → 사각 판 가운데 → 원점).
static func center(sim: BossSim) -> Vector2:
	var poly := sim.player.walk_area
	if poly.size() >= 3:
		var s := Vector2.ZERO
		for v in poly:
			s += v
		return s / poly.size()
	if sim.player.arena_rect.has_area():
		return sim.player.arena_rect.get_center()
	return Vector2.ZERO
