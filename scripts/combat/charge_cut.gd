class_name ChargeCut
extends RefCounted
## 졸병 아닌 돌진의 내려침 (36, 그림만): 돌진은 몸이 닿을 때 맞으므로 (ChargeRun) 젖힌 무기도 그때에 맞춰 내려온다.
##   예고 끝까지 젖힌 채 → 달리기 시작하면 닿을 때까지 남은 시간에 내려침 → 닿는 순간 무기가 내려온 점 → 회복.
## 길에 영웅이 없으면 내려치지 않고 달려 지나간다. 제 동작(live_anim)이 있는 돌진은 달리기가 없으니 길 끝에서 내려친다.
## 말 탄 적(달리는 말이 멎어 보인다, RiderPose·달리기가 그린다)과 대장(is_boss, 예고 끝에 맞음)은 이 길이 아니다.

const CUT := &"charge_cut"  # [예고 차례, 내려치기 시작한 달린 초, 지금 칸, 닿았거나 끊긴 때의 회복 몫(-1 = 아직), 달린 초 → 끊긴 뒤에는 휘두름을 마저 끝내는 회복의 몫]
const DASHES: Array[StringName] = [&"run", &"charge"]


## 이 돌진이 쓸 3D 동작 (맞닿는 점이 있는 것만), 없으면 "".
static func key(e: Enemy, l: Live3DHeroData) -> String:
	var a := e.attack
	if not WindupBeatData.get_default().enabled or a == null or a.data == null or e.data.is_boss or e.data.rider != null or MountStride.is_mount(e):  # 말은 달린다
		return ""
	if not ChargeRun.deferred(a) or a.data.anim not in DASHES:
		return ""
	var own := String(a.data.live_anim)
	var k := own if own != "" else (String(WindupBeatData.get_default().charge_key) if a.data.anim == &"run" else "")
	return k if k != "" and l.clip(k).has("strike_i") else ""


## EnemySprite3D.sync가 묻는다: 이 돌진의 시각표 번호(소수), 이 길이 아니면 -1.
static func index(e: Enemy, clip: Dictionary) -> float:
	var a := e.attack
	var s := int(clip["strike_i"])
	if a.state == EnemyAttack.State.WINDUP:
		return (s - 1) * BossMotion.wind(LateStop.ratio(a) if LateStop.on(a) else a.strike_progress(), BossMotionData.get_default()) if a.data.live_anim != &"" else -1.0
	if a.state != EnemyAttack.State.RECOVER:
		return -1.0
	var m: Array = e.get_meta(CUT, [])
	var on := m.size() == 5 and int(m[0]) == a.windup_serial
	var r := e.charge_run
	if r == null:  # 쳤거나 빗나갔다: 휘두르던 것은 끝까지
		if not on:
			if not a.last_hit and a.data.live_anim == &"":
				return -1.0  # 떠나기 전에 피했다: 달려 지나간다
			m = [a.windup_serial, 0.0, s - 1.0, -1.0, 0.0]  # 코앞이라 떠나는 틱에 맺었다
			e.set_meta(CUT, m)
		if float(m[3]) < 0.0:
			m[3] = a.recover_ratio()
			m[4] = clampf((a.data.charge_time - float(m[4])) / maxf(a._timer, 0.01), 0.05, 0.6)  # 피함: 남은 길을 가는 동안 마저 휘두른다 (한 자세로 미끄러지지 않게)
			if a.last_hit:
				m[2] = float(s)  # 닿은 그 틱에 무기가 내려와 있다
		var q := clampf((a.recover_ratio() - float(m[3])) / maxf(1.0 - float(m[3]), 0.001), 0.0, 1.0)
		return lerpf(float(m[2]), LiveAttackMotion.recover_index(clip["times"], s, q, BossMotion.weight(e)), clampf(q / float(m[4]), 0.0, 1.0))
	var left := touch_in(e, r)
	if left == INF:
		if not on and a.data.live_anim == &"":
			return -1.0
		left = maxf(r.time - r.elapsed, 0.0)
	if not on:
		m = [a.windup_serial, r.elapsed, s - 1.0, -1.0, r.elapsed]
		e.set_meta(CUT, m)
	var gone := r.elapsed - float(m[1])  # 닿을 때는 틱마다 다시 셈한다 (달아나거나 비켜서면 늦어진다: 먼저 내려온 채 미끄러지지 않게)
	m[2] = maxf(float(m[2]), s - 1 + progress(gone, gone + left, WindupBeatData.get_default().charge_swing))
	m[4] = r.elapsed
	return float(m[2])


## 순수: 내려치기로 한 뒤 gone초, 닿기까지 lead초 → 0(젖힘)~1(닿음). 멈춘 자세로 미끄러지지 않게 떠나면서부터 움직이고,
## 길이 swing초보다 길수록 처음은 천천히 끝은 빠르게.
static func progress(gone: float, lead: float, swing: float) -> float:
	if lead <= 0.001:
		return 1.0
	return pow(clampf(gone / lead, 0.0, 1.0), maxf(lead / maxf(swing, 0.01), 1.0))


## 몸 앞머리가 영웅에 닿기까지 남은 초 (ChargeRun._meet와 같은 셈). 길 밖이거나 이미 지나쳤으면 INF.
static func touch_in(e: Enemy, r: ChargeRun) -> float:
	var a := e.attack
	var p := MetaRef.valid(e.target) as Player
	if p == null or p.is_dead() or a._evaded or not a.contains(p.global_position):
		return INF
	var body := (r.from.lerp(r.base, clampf(r.elapsed / r.time, 0.0, 1.0)) - a.aim_origin).dot(a.aim_dir)
	var reach := e.body_radius * e.size_mult + p.body_radius
	var at := (p.global_position - a.aim_origin).dot(a.aim_dir)
	if at < body - reach:
		return INF
	var speed := r.from.distance_to(r.base) / r.time
	return clampf((at - reach - body) / maxf(speed, 1.0), 0.0, maxf(r.time - r.elapsed, 0.0))
