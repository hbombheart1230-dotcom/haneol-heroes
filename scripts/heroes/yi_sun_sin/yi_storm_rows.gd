class_name YiStormRows
extends RefCounted
## 칼바람 줄 쌓기의 계산 (순수·정적): 칼 시각표, 줄이 늦게 닿아 못 맞은 잔 칼의 이어 맞기 (BladeStormSkill에서 뗌, 400줄 규칙).


## 칼 n개의 시각(초, 첫 칼 0 ~ 막타 total): 잔 칼 간격은 accel.x → accel.y배로 고르게 변하고 막타 앞은 final_pause배, 전체를 total에 맞춘다.
static func cut_times(s: BladeStormSkill, n: int, total: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	if n < 2:
		return out
	var w := PackedFloat32Array()
	var fixed := s.final_pause_s > 0.0 and n > 2 and s.final_pause_s < total * 0.5
	for i in n - 1:
		var last := i == n - 2
		w.append(s.final_pause if last else lerpf(s.accel.x, s.accel.y, float(i) / maxf(n - 3, 1)))
	var sum := 0.0
	for i in w.size():
		if not (fixed and i == w.size() - 1):
			sum += w[i]
	var span := total - s.final_pause_s if fixed else total
	var t := 0.0
	for i in w.size():
		if fixed and i == w.size() - 1:
			t = total
		else:
			t += span * w[i] / (sum if fixed else sum)
		out.append(t)
	if not fixed:
		out[out.size() - 1] = total
	return out


## 줄에 못 맞은 잔 칼은 막타 앞 WAVE_LEAD초 동안 큰 파도 그림에 닿은 적(부채 안, 닿는 끝까지)에게 TICK초 간격으로 최대 MAX_TICKS번 (날리기 전이라 거부되지 않는다, 더 못 맞은 수는 버린다, 12-28 메인).
const WAVE_LEAD := 0.12
const TICK := 0.04
const MAX_TICKS := 3


static func wave_ticks(s: BladeStormSkill, ctx: SkillContext, run: SkillRun, center: Vector2, dir: Vector2, total: float) -> void:
	if s.look == null or s.look.crescent == null or s.is_line() or s._row_n < 3:
		return
	var caught := {}
	for j in MAX_TICKS:
		TickDelay.after(ctx.player, maxf(total - WAVE_LEAD + TICK * j, 0.0), func() -> void:
			if run.finished or not is_instance_valid(ctx.player) or ctx.player.is_dead():
				return
			for en in StrongestFoe.in_sight(ctx.enemies_in_radius(center, s.radius)):
				var id := en.get_instance_id()
				if not s.in_cone(center, dir, en.global_position) or int(caught.get(id, 0)) >= MAX_TICKS or s._row_n - 1 - int(s._row_seen.get(id, 0)) <= 0:
					continue
				if ctx.hit(en, s._vs(en, s._row_small), false, HitReaction.Power.LIGHT):
					caught[id] = int(caught.get(id, 0)) + 1
					s._row_seen[id] = int(s._row_seen.get(id, 0)) + 1)
