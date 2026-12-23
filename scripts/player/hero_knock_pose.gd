class_name HeroKnockPose
extends RefCounted
## 날아감·뜸·내려찍힘·밀려남의 3D 몸 (순수 계산, HeroKnock 상태 → 동작·시각·보는 쪽·재주넘기). 값은 HeroKnockPoseData, 그리기는 PlayerView3D.
## 두 동작 모두 뒤로 눕는 것이라 몸은 날아가는 쪽의 반대를 본다 → 어느 쪽으로 날아가도 그쪽으로 눕는다.

var anim: StringName = &""
var time := 0.0
var face := Vector2.DOWN
## 뒤로 재주넘은 각 (라디안, 뒤로 = -).
var flip := 0.0
## 허리를 더 접는 각 (라디안).
var bend := 0.0
## 팔다리를 활짝 편 정도 0~1.
var spread := 0.0


## 지금 자세를 정한다. 쓸 자세가 없으면 (안 날거나 붙잡힌 중) false.
func update(k: HeroKnock, d: HeroKnockPoseData) -> bool:
	flip = 0.0
	bend = 0.0
	spread = 0.0
	if not k.active() or k.held():
		return false
	face = -k.fly_dir()
	if k.flying():
		_fly(k, d)
	else:
		_down(k, d)
	return true


func _fly(k: HeroKnock, d: HeroKnockPoseData) -> void:
	var u := k.progress()
	if k.on_feet() or (k.kind == HeroKnockData.Knock.PUSH and not k.bounced()):
		bend = deg_to_rad(d.push_bend) * smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(d.push_bend_until - 0.15, d.push_bend_until, u))
	if k.on_feet():
		anim = d.fall_anim
		time = HeroKnockPoseData.sample(d.feet_curve, u)
		return
	if k.bounced():
		anim = d.fly_anim
		time = lerpf(d.bounce_span.x, d.bounce_span.y, u)
		return
	match k.kind:
		HeroKnockData.Knock.SLAM:
			anim = d.fall_anim
			time = HeroKnockPoseData.sample(d.slam_curve, u)
		HeroKnockData.Knock.PUSH:
			anim = d.fall_anim
			time = HeroKnockPoseData.sample(d.push_curve, u)
		HeroKnockData.Knock.LAUNCH:
			anim = d.fly_anim
			time = HeroKnockPoseData.sample(d.launch_curve, u)
			spread = smoothstep(d.spread_in.x, d.spread_in.y, u) * (1.0 - smoothstep(d.spread_out.x, d.spread_out.y, u))
		_:
			anim = d.fly_anim
			time = HeroKnockPoseData.sample(d.fly_curve, u)
	var span := d.launch_turn_span if k.kind == HeroKnockData.Knock.LAUNCH else d.turn_span
	var t := smoothstep(span.x, span.y, u)
	if k.turn == HeroKnock.Turn.SPIN:
		t = 1.0 - pow(1.0 - clampf(remap(u, span.x, span.y, 0.0, 1.0), 0.0, 1.0), d.spin_ease)
	if k.turn == HeroKnock.Turn.FLIP:
		flip = -TAU * d.flip_turns * t
	elif k.turn == HeroKnock.Turn.SPIN:
		face = face.rotated(TAU * d.spin_turns * t * k.turn_sign)


func _down(k: HeroKnock, d: HeroKnockPoseData) -> void:
	if k.on_feet():
		anim = d.fall_anim
		time = d.feet_curve[d.feet_curve.size() - 1].y if not d.feet_curve.is_empty() else 0.0
		return
	if k.down_left() < d.rise_show:  # 일어나기: 눕기를 거꾸로
		anim = d.fall_anim
		time = lerpf(d.rise_to, d.lie_fall, clampf(k.down_left() / maxf(d.rise_show, 0.001), 0.0, 1.0))
		return
	var s := clampf(k.since_land() / maxf(d.settle, 0.001), 0.0, 1.0)
	var fall := (k.kind == HeroKnockData.Knock.SLAM or k.kind == HeroKnockData.Knock.PUSH) and not k.bounced()
	anim = d.fall_anim if fall else d.fly_anim
	var c := d.fly_curve
	if k.kind == HeroKnockData.Knock.SLAM:
		c = d.slam_curve
	elif k.kind == HeroKnockData.Knock.PUSH:
		c = d.push_curve
	elif k.kind == HeroKnockData.Knock.LAUNCH:
		c = d.launch_curve
	var from := d.bounce_span.y if k.bounced() else HeroKnockPoseData.sample(c, 1.0)
	time = lerpf(from, d.lie_fall if fall else d.lie_fly, s)
