class_name ShieldPose
extends RefCounted
## 모습만 남긴 방패 세우기 (12-29, 무리를 끈 신라 보통): 방패병이 영웅 앞에 스스로 멈춰 섰을 때만 방패를 쿵 세우고, 걷기 시작하면 바로 든다.
## 걸음·공격 차례·막는 앞면은 건드리지 않는다 (받는 피해가 그대로). 난수 없음.

const REST := &"shield_pose_rest"
const STILL := &"shield_pose_still"  # [선 때부터, 마지막으로 본 때]


static func tick(e: Enemy, now: float, d: ShieldMarchData) -> void:
	if ShieldMarch.holding(e, now):
		if e.velocity.length() > d.pose_walk:
			e.remove_meta(&"pose")
		return
	# velocity는 지난 틱의 것: 치고 나서·기절에서 깨어 막 걸으려는 때와 가르려고, 할 일 없이 pose_wait초 이어서 서 있어야 선 것
	if e.velocity.length() > d.pose_still or e.has_meta(&"pose") or e.attack == null or e.attack.is_busy() \
			or ShieldGrunt.is_down(e, now) or e.is_stunned() or e.health.is_dead():
		e.remove_meta(STILL)
		return
	var s: Array = e.get_meta(STILL, [now, now])
	var since: float = s[0] if now - float(s[1]) <= 0.1 else now
	e.set_meta(STILL, [since, now])
	if now - since < d.pose_wait or now < float(e.get_meta(REST, -INF)) or not is_instance_valid(e.target) \
			or e.global_position.distance_to(e.target.global_position) > d.plant_far:
		return
	e.set_meta(REST, now + d.pose_time + d.pose_rest)
	ShieldMarch.plant(e, now, d.pose_time)


## 방패 앞에서 튀는 짧은 붓 획 (막힌 타 1배, 무너질 때 크게). 난수 없음, 시뮬엔 없음.
static func sparks(e: Enemy, k: float) -> void:
	if GameTime.clock.is_valid():
		return
	var d := ShieldMarch.DATA
	var f: Vector2 = e.get_meta(ShieldBlock.FACE, Vector2.DOWN)
	var c := e.global_position + f * e.body_radius * 0.8 + Vector2(0.0, -e.body_radius)
	var n := 3 if k <= 1.0 else 5
	for i in n:
		var dir := f.rotated((i - (n - 1) * 0.5) * 0.75)
		var far := d.clink_px * k * (0.7 + 0.3 * (i % 2))
		Feedback.vfx_stroke(c + dir * far * 0.3, c + dir * far, d.clink_width * sqrt(k), d.clink_life * sqrt(k), d.clink_color)


## 벽에 서 있는 방패병의 그림 칸 (EnemySprite, "attack" 동작에서, ShieldMarchData.wall_cells). 아니면 -1. 치는 중·걷는 중·무너진 동안은 제 그림.
static func cell(e: Enemy, busy: bool) -> int:
	var d: ShieldMarchData = ShieldMarch.DATA  # 상수에서 바로 읽으면 --import 때 null로 접힌다 (ShieldMarch.spot_of)
	if busy or not ShieldBand.bound(e) or not d.wall_cells.has(e.data.id):
		return -1
	var b := ShieldBand.band_of(e)
	if not b.wall or b.front.y < 0.6 or not b.shields.has(e) or (e.velocity - e.knockback).length() > d.pose_walk:
		return -1
	return d.wall_cells[e.data.id].x


## 넘어진 방패병의 그림 칸 [동작, 칸, 돌릴 방향 수] (EnemySprite, ShieldMarchData.fall_*). 넘어지지 않았거나 자료에 없는 적이면 빈 배열 (예전대로 눕힌다).
static func fall(e: Enemy) -> Array:
	var d: ShieldMarchData = ShieldMarch.DATA
	if e.reaction == null or not e.reaction.is_down() or not d.fall_ids.has(e.data.id):
		return []
	var i := 0
	while i < d.fall_until.size() - 1 and e.reaction.down_progress() > d.fall_until[i]:
		i += 1
	return [d.fall_anims[i], d.fall_cells[i], d.fall_turn if d.fall_anims[i] == "death" else 0]
