class_name GallopRun
extends RefCounted
## 기마 돌진 지나가기 (GallopData): 머리 방향·빠르기를 들고 가며 머리 돌리기에 상한을 둔다.
## 영웅 쪽으로 줄이 맞으면 빨라지고, 지나쳐 등지면 느려지며 넓게 돈다. 줄이 안 맞은 동안은 돌진 예고를 미룬다.
## EnemySteer.chase·busy가 묻고, EnemySprite가 몸 방향·기울기·뜸을 묻는다. steer()는 노드 없이 시험한다.

const META := &"gallop_run"

var heading := Vector2.ZERO
var speed := 0.0
## 이번 걸음에 돈 각속도 (rad/s, 부호 = 도는 쪽): 기울기에 쓴다.
var turn_w := 0.0
var _loop_prev := 0.0
## 빠져나가는 중 (곧게 달려 멀어진 뒤 돈다).
var run_out := false


## 머리를 want 쪽으로 상한만큼 돌리고, 줄이 맞을수록 빠르게 (base = 이 적의 지금 걷기 빠르기).
func steer(want: Vector2, dt: float, d: GallopData, base: float) -> void:
	if want == Vector2.ZERO:
		return
	if heading == Vector2.ZERO:
		heading = want
		speed = base * d.turn_mult
	var lim := deg_to_rad(d.turn_rate_deg) * dt
	var step := clampf(heading.angle_to(want), -lim, lim)
	heading = heading.rotated(step).normalized()
	turn_w = step / maxf(dt, 0.0001)
	var align := maxf(heading.dot(want), 0.0)
	approach(base * lerpf(d.turn_mult, d.run_mult, align * align), dt, d)


func approach(target: float, dt: float, d: GallopData) -> void:
	speed = move_toward(speed, target, (d.accel if target > speed else d.decel) * dt)


## 빠져나가기를 이어 갈지: 멀어지면 끝, 너무 붙으면 시작 (머리가 아직 없으면 안 함).
func break_off(dist: float, d: GallopData) -> bool:
	if heading == Vector2.ZERO:
		return false
	if run_out:
		return dist < d.runout_px
	return dist < d.close_px


## 줄이 맞았는지 (영웅 쪽과 align_deg 안).
func aligned(want: Vector2, d: GallopData) -> bool:
	return heading != Vector2.ZERO and absf(heading.angle_to(want)) <= deg_to_rad(d.align_deg)


static func data_of(e: Enemy) -> GallopData:
	return e.brain.beh.gallop if e != null and e.brain != null and e.brain.beh != null else null


static func of(e: Enemy) -> GallopRun:
	var g: GallopRun = e.get_meta(META) if e.has_meta(META) else null
	if g == null:
		g = GallopRun.new()
		e.set_meta(META, g)
	return g


static func active(e: Enemy) -> bool:
	return data_of(e) != null and e.has_meta(META)


## 쉬는 동안 이동 (EnemySteer.chase). 기마가 아니면 INF.
static func velocity_of(e: Enemy) -> Vector2:
	var d := data_of(e)
	if d == null:
		return Vector2.INF
	var g := of(e)
	e.z_index = 0
	var dt := e.get_physics_process_delta_time()
	var to_hero := EnemySteer.dir_to_target(e)
	var dist := e.global_position.distance_to(e.target.global_position) if e.target else 0.0
	g.run_out = g.break_off(dist, d)
	if g.run_out and g.speed > 60.0 and e.get_real_velocity().length() < g.speed * 0.35:
		g.run_out = false  # 벽·가장자리에 막힘: 그 자리에서 돌아선다
	var want := g.heading if g.run_out else to_hero
	var turn := CommanderFormation.rush_orbit(e)  # 다른 적장이 돌진 중: 옆으로 돌며 기다린다 (12-25)
	if turn != Vector2.ZERO:
		want = turn
		g.run_out = false
	g.steer(want, dt, d, e.move_speed * e.speed_scale())
	if e.attack and e.attack.state == EnemyAttack.State.READY and (g.run_out or not g.aligned(to_hero, d)):
		e.attack.hold(dt * 1.5)  # 줄이 안 맞으면 겨누지 않는다 (옆으로 겨눠 몸이 휙 돌지 않게)
	hooves(e, g, d)
	return g.heading * g.speed


## 공격 중 이동 (EnemySteer.busy): 예고 동안 통로 안으로 모아 달리고, 돌진 뒤엔 앞으로 미끄러지며 느려진다. 기마가 아니면 INF.
static func busy_velocity(e: Enemy) -> Vector2:
	var d := data_of(e)
	var a := e.attack
	if d == null or a == null:
		return Vector2.INF
	var g := of(e)
	var dt := e.get_physics_process_delta_time()
	var base := e.move_speed * e.speed_scale()
	g.turn_w = 0.0
	e.z_index = d.charge_z  # 돌진 예고·돌진 동안 앞 층 (velocity_of에서 되돌림)
	if e.is_charging():  # 돌진 미끄러짐(트윈)이 몸을 옮긴다: 끝나면 달리던 빠르기 그대로 넘쳐 나간다
		g.heading = a.aim_dir
		g.run_out = true
		g.speed = base * d.run_mult
		hooves(e, g, d)
		shove(e, g, d)
		return Vector2.ZERO
	if a.state == EnemyAttack.State.WINDUP:
		g.heading = a.aim_dir
		g.approach(base * d.windup_run, dt, d)
		shove(e, g, d)
	else:
		g.approach(base * d.turn_mult, dt, d)
	hooves(e, g, d)
	return g.heading * g.speed


## 몸이 볼 쪽 (달리는 쪽). 기마가 아니면 ZERO.
static func face(e: Enemy) -> Vector2:
	return of(e).heading if active(e) else Vector2.ZERO


## 달리기 한 바퀴 안 자리 0~1 (그림 칸에서, 다리와 박자가 맞게).
static func loop_pos(e: Enemy) -> float:
	var s := e.sprite
	if s == null or s.sprite_frames == null or not s.sprite_frames.has_animation(s.animation):
		return 0.0
	var n := maxi(s.sprite_frames.get_frame_count(s.animation), 1)
	return (float(s.frame) + s.frame_progress) / float(n)


## 그림 자세 [뜸 px, 기울기 rad] (판정 그대로).
static func pose(e: Enemy) -> Vector2:
	var d := data_of(e)
	if d == null or not e.has_meta(META):
		return Vector2.ZERO
	var g := of(e)
	var k := clampf(g.speed / maxf(e.move_speed * d.run_mult, 1.0), 0.0, 1.0)
	var lift := absf(sin(PI * float(d.bounces_per_loop) * loop_pos(e))) * d.bob_px * k
	var lean := clampf(g.turn_w / maxf(deg_to_rad(d.turn_rate_deg), 0.01), -1.0, 1.0) * deg_to_rad(d.lean_deg)
	return Vector2(lift, lean)


## 디딤 (한 바퀴의 뜸이 바닥에 닿는 순간)마다 말발굽 먼지·소리.
static func hooves(e: Enemy, g: GallopRun, d: GallopData) -> void:
	var p := fmod(loop_pos(e) * float(maxi(d.bounces_per_loop, 1)), 1.0)
	var landed := p < g._loop_prev
	g._loop_prev = p
	if not landed or g.speed < e.move_speed * d.run_mult * d.fx_min_ratio or Feedback.instance == null:
		return
	var foot := e.global_position + Vector2(0, e.body_radius * 0.8) - g.heading * 14.0
	if d.dust_vfx:
		Feedback.vfx_burst(d.dust_vfx, foot, -g.heading)
	if d.hoof_sfx != &"":
		Feedback.instance.play(d.hoof_sfx, 0.08, d.hoof_pitch * VfxRng.range_f(0.94, 1.06))


## 앞길의 졸병을 달리는 쪽 옆으로 밀친다 (말이 사람 무리를 가르며 지나감, 그림이 겹쳐 안 읽히던 것). 기마·정예 이상은 안 민다.
static func shove(e: Enemy, g: GallopRun, d: GallopData) -> void:
	if d.shove_px <= 0.0 or not e.is_inside_tree():
		return
	var reach := e.body_radius * e.size_mult + d.shove_px
	for n in EnemySteer.peers(e.get_tree()):
		var o := n as Enemy
		if o == null or o == e or not is_instance_valid(o) or o.data == null or o.data.is_elite or o.data.boss_feel or o.data.is_boss 				or active(o) or o.health == null or o.health.is_dead():
			continue
		var off := o.global_position - e.global_position
		var along := off.dot(g.heading)
		if along < -8.0 or along > reach * 1.6 or absf(off.cross(g.heading)) > reach:
			continue
		var side := g.heading.orthogonal()
		if off.dot(side) < 0.0:
			side = -side
		if o.knockback.dot(side) < d.shove_knock * 0.5:  # 한 번 밀린 적은 밀림이 잦아들 때까지 다시 안 민다
			o.apply_knockback(side * d.shove_knock)
