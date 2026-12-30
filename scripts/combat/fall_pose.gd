class_name FallPose
extends RefCounted
## 넘어짐 동작이 없는 졸병의 넘어짐 (38): 선 그림을 통째로 돌리는 대신 죽는 동작의 칸으로 떠올라 → 발부터 닿아 무너져 → 누웠다가
## → 거꾸로 일어난다. 그림만 — 시간·뜨는 높이·판정은 HitReaction 그대로. 값은 FallPoseData.

const ANIM := "death"


## 이 적이 쓰는 칸 [닿는 칸, 누운 칸, 앉는 칸], 안 쓰면 비었음 (3D 몸·제 넘어짐 동작이 있는 적은 그대로).
static func cells(e: Enemy) -> PackedInt32Array:
	var none := PackedInt32Array()
	if e.reaction == null or not e.reaction.is_down() or e.data == null or e.data.sprite_sheet == null:
		return none
	var sheet := e.data.sprite_sheet
	if sheet.has_anim("down") or not sheet.has_anim(ANIM) or e.has_meta(EnemySprite3D.META):
		return none
	return FallPoseData.get_default().cells.get(e.data.id, none)


## 넘어진 적이 지금 보일 [동작, 칸, 돌릴 방향 수], 제 칸이 없으면 빈 배열 (EnemySprite가 묻는 한 곳). 방패병은 제 자료의 무릎 (ShieldPose.fall).
static func of(e: Enemy) -> Array:
	var wall := ShieldPose.fall(e)
	if not wall.is_empty():
		return wall
	var c := cell(e)
	return [ANIM, c, FallPoseData.get_default().turn] if c >= 0 else []


## 지금 보일 칸, 안 쓰면 -1.
static func cell(e: Enemy) -> int:
	var c := cells(e)
	if c.size() != 3:
		return -1
	var r := e.reaction
	if r.sit_share() >= 0.0:
		return roundi(r.sit_share() * c[2])
	return at(r.down_progress(), r.lift_share(), c[0], c[1], FallPoseData.get_default())


## 넘어진 몫 k(0~1)의 칸 (순수): 떠 있는 동안 닿는 칸 바로 앞까지, 닿아서 눕고, rise_at부터 거꾸로.
static func at(k: float, lift: float, land: int, lie: int, d: FallPoseData) -> int:
	if k < lift:
		return mini(int(k / lift * land), land - 1)
	if k < d.lie_at:
		return mini(land + int((k - lift) / maxf(d.lie_at - lift, 0.001) * (lie - land + 1)), lie)
	if k < d.rise_at:
		return lie
	return clampi(lie - int((k - d.rise_at) / maxf(1.0 - d.rise_at, 0.001) * (lie + 1)), 0, lie)


## 보는 쪽: 쓰러져 있는 동안은 돌지 않는다 (영웅이 둘레를 돌면 누운 몸이 빙글 돌았다). 일어나면서 돌아본다.
static func look(e: Enemy, want: Vector2) -> Vector2:
	var had: Array = e.get_meta(EnemyMotion.FACE, [])
	var r := e.reaction
	if had.size() != 2 or cells(e).is_empty() or (r.sit_share() < 0.0 and r.down_progress() >= FallPoseData.get_default().rise_at):
		return want
	return had[0]


## 땅에 닿은 뒤 눌림 (발 기준).
static func squash(e: Enemy) -> Vector2:
	if cells(e).is_empty() or e.reaction.sit_share() >= 0.0:
		return Vector2.ONE
	var d := FallPoseData.get_default()
	var r := e.reaction
	var k := (r.down_progress() - r.lift_share()) * r.down_total / maxf(d.touch_time, 0.001)
	return d.touch_squash.lerp(Vector2.ONE, k * k) if k >= 0.0 and k < 1.0 else Vector2.ONE


## 선 그림의 칸: 머리 위 표지·체력 띠·누른 자리를 재는 키는 넘어져도 그대로 (죽는 동작의 칸은 더 크다).
static func standing(e: Enemy) -> Texture2D:
	return e.data.sprite_sheet.shared_sprite_frames().get_frame_texture(StringName("idle_%d" % maxi(e.sprite_dir, 0)), 0)
