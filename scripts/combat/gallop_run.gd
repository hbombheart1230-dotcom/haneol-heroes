class_name GallopRun
extends RefCounted
## 졸병 기마의 걸음 (GallopData): 멀면 달려오고, 서고 돌아서고 버티는 것은 RiderStance (중장과 같은 짜임). 돌진 앞길의 졸병을 밀치고 발굽 먼지를 낸다.
## EnemySteer.chase·busy가 묻고, EnemySprite가 몸 방향·뜸을 묻는다.

const META := &"gallop_run"

var heading := Vector2.ZERO
var speed := 0.0
var _loop_prev := 0.0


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
	var to_hero := EnemySteer.dir_to_target(e)
	var dist := e.global_position.distance_to(e.target.global_position) if e.target else 0.0
	var own := e.move_speed * e.speed_scale()
	var turn := CommanderFormation.rush_orbit(e)  # 다른 적장이 돌진 중: 옆으로 돌며 기다린다 (12-25)
	var s := RiderStance.of(e)
	var near := d.close_px if s.standing else d.stand_px - d.stand_band  # 한번 서면 영웅이 바짝 붙기 전까지 그 자리 (언 바닥에서 미끄러져도)
	var v := turn * own
	if turn == Vector2.ZERO:  # 멀면 달려와 stand_px에서 서고, 너무 붙었으면 걸어 나간다
		v = to_hero * own * (d.run_mult if dist > d.stand_px + d.stand_band else -1.0 if dist < near else 0.0)
	var out := s.go(e, v, e.target if e.target else e, d, own, turn != Vector2.ZERO)
	g.heading = s.heading
	g.speed = s.speed
	hooves(e, g, d)
	return out


## 공격 중 이동 (EnemySteer.busy): RiderStance 그대로 (예고는 제자리, 돌진 뒤 버팀). 기마가 아니면 INF.
static func busy_velocity(e: Enemy) -> Vector2:
	var d := data_of(e)
	var a := e.attack
	if d == null or a == null:
		return Vector2.INF
	var g := of(e)
	var base := e.move_speed * e.speed_scale()
	e.z_index = d.charge_z  # 돌진 예고·돌진 동안 앞 층 (velocity_of에서 되돌림)
	var out := RiderStance.busy_velocity(e)
	var s := RiderStance.of(e)
	g.heading = s.heading
	g.speed = base * d.run_mult if e.is_charging() else s.speed
	if e.is_charging() or a.state == EnemyAttack.State.WINDUP:
		shove(e, g, d)
	hooves(e, g, d)
	return Vector2.ZERO if out == Vector2.INF else out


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


## 달리는 다리에 맞춰 그림만 뜨는 높이 (px, 판정 그대로).
static func lift(e: Enemy) -> float:
	var d := data_of(e)
	if d == null or not e.has_meta(META):
		return 0.0
	var g := of(e)
	var k := clampf(g.speed / maxf(e.move_speed * d.run_mult, 1.0), 0.0, 1.0)
	return absf(sin(PI * float(d.bounces_per_loop) * loop_pos(e))) * d.bob_px * k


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
