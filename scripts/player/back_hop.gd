class_name BackHop
extends RefCounted
## 뒤로 훌쩍 뛰어 빠지기 (2026-12-02 사용자): 적을 본 채(DashDirection.begin이 facing을 적 쪽으로) 뒤로 내닫는 동안
## 그림을 포물선으로 살짝 띄우고(DashDirData.back_hop_height), 3D 영웅은 뒤로 빠지는 동작(back_anim)을 쓴다.
## 판정·거리·무적은 일반 내닫기 그대로 — 그림만.


static func _data(p: Player) -> DashDirData:
	return p.hero.dash_dir if p and p.hero else null


## 뛰는 전체 시간 (내닫기 + 끝에 더 떠 있는 시간).
static func total(p: Player) -> float:
	var d := _data(p)
	return p.dash_duration * p._dash_tk + (d.back_hop_tail if d else 0.0)


## 지금 뒤로 훌쩍 뛰는 중인지 (뒤로 내닫기 시작 뒤 total초 안).
static func active(p: Player) -> bool:
	if p == null or p.dash_kind != DashDirection.Kind.BACK or p._since_dash_start >= total(p) or p.is_dead():
		return false
	if p.is_dashing():
		return true
	# 끝에 더 떠 있는 동안: 그 사이 치거나 맞으면 바로 끝 (그 동작을 뒤로 빠지는 그림으로 덮지 않게, 검토 47b760cd)
	# 맞음은 '뛰기 시작 뒤에 맞았나'로 본다 (맞은 뒤 무적 중에 뒤로 빠져도 꼬리는 그대로, 검토 05f3faf7)
	var hurt_after := p.hurt_time_left() > 0.0 and p.hurt_elapsed() < p._since_dash_start
	return p.since_strike > p._since_dash_start and not hurt_after


## 뛰는 진행 0~1.
static func progress(p: Player) -> float:
	return clampf(p._since_dash_start / maxf(total(p), 0.0001), 0.0, 1.0)


## 3D 동작을 훑을 시각 (초).
static func clip_time(p: Player) -> float:
	var d := _data(p)
	return progress(p) * (d.back_anim_span if d else 0.5)


## 띄울 높이 (px, 0이면 땅).
static func height(p: Player) -> float:
	var d := _data(p)
	if d == null or d.back_hop_height <= 0.0 or not active(p):
		return 0.0
	return sin(progress(p) * PI) * d.back_hop_height


## 그림 노드를 띄운다. prev = 지난 틱에 올린 높이 (그만큼 되돌리고 새로 올린다: 구역 넘기 등 다른 높이와 겹치지 않게).
static func lift(view: Node2D, p: Player, prev: float) -> float:
	if p and not p.is_physics_processing():  # 구역 넘기 등이 그림 높이를 직접 쓰는 동안: 건드리지 않고 우리 몫은 잊는다 (검토 47b760cd)
		return 0.0
	var h := height(p)
	if h == prev:
		return prev
	view.position.y += prev - h
	return h


## 3D 영웅이 뒤로 내닫는 중이고 그 동작이 있으면 그 이름, 아니면 "".
static func anim_3d(p: Player, rig: Object) -> String:
	var d := _data(p)
	if d == null or rig == null or not active(p):
		return ""
	var a := String(d.back_anim)
	return a if bool(rig.call("has_anim", a)) else ""
