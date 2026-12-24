class_name LassoLegs
extends RefCounted
## 올가미가 붙는 자리 (12-24 사용자 "얼라인이 잘 안맞네"): 짐작한 네모가 아니라 3D 몸의 진짜 뼈 — 대장의 두 정강이·손, 영웅의 허리.
## 걷고 휘청하고 넘어져도 몸 그림의 변환을 그대로 따라간다. 뼈가 없으면 (구운 그림) 발 자리로 어림.

const BOSS := ["LeftFoot", "LeftLeg", "RightFoot", "RightLeg", "RightHand"]
const THICK := 0.34  ## 정강이·장화 굵기의 반 (몸 반지름에 대한 몫)
const FLAT := 0.32  ## 고리가 누운 정도 (앞뒤 / 옆)
const UP := Vector2(0.10, 0.80)  ## 겹이 쌓이는 높이: 발목 → 무릎 (첫 겹, 셋째 겹)

var boss: Enemy
var _b: Live3DBonePoints
var _h: Live3DBonePoints
var _hero_rig: Node
var _now := PackedVector2Array()  # 이 틀의 네 자리
var _down := 0.0  # 누운 몫
var _turn := 0.0  # 몸 기울기


func _init(e: Enemy) -> void:
	boss = e
	var rig := EnemySprite3D.rig_of(e)
	if rig:
		_b = Live3DBonePoints.new(rig, PackedStringArray(BOSS))


## 뼈 i의 세계 자리 (없으면 INF).
static func _at(pts: Live3DBonePoints, i: int, sprite: Node2D) -> Vector2:
	if pts == null or sprite == null or not is_instance_valid(pts.rig) or not pts.ready() or pts.ids[i] < 0:
		return Vector2.INF
	var vp := MetaRef.valid(pts.rig.get("viewport")) as SubViewport
	var local := pts.px(i) - (Vector2(vp.size) if vp else Vector2.ZERO) * 0.5 + (sprite.get("offset") as Vector2)
	if bool(sprite.get("flip_h")):
		local.x = -local.x
	return sprite.global_transform * local


func _girth() -> float:
	return boss.body_radius * EnemySprite.look(boss)


func _tall() -> float:
	return absf(boss.data.sprite_offset.y) * EnemySprite.look(boss)


## 대장의 네 자리 [왼 발목, 왼 무릎, 오른 발목, 오른 무릎].
func shins() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 4:
		var p := _at(_b, i, boss.sprite)
		if not p.is_finite():
			return _guess()
		out.append(p)
	return out


func _guess() -> PackedVector2Array:
	var foot := boss.global_position + PilsalLassoBody.foot_shift(boss, _tall())
	var turn := PilsalLassoBody.pose(boss).x
	var g := _girth()
	var out := PackedVector2Array()
	for x: float in [-0.35, 0.35]:
		out.append(foot + Vector2(x * g, -4.0).rotated(turn))
		out.append(foot + Vector2(x * g * 0.8, -4.0 - g).rotated(turn))
	return out


## 틀마다 한 번 (그리기 앞에).
func refresh() -> void:
	_now = shins()
	var b := PilsalLassoBody.of(boss)
	_down = 1.0 - b.standing(EnemyAttack.now_sec()) if b else 0.0
	_turn = PilsalLassoBody.pose(boss).x


## 두 다리 사이 땅 (끌리는 밧줄이 눕는 줄).
func feet() -> Vector2:
	return (_now[0] + _now[2]) * 0.5


## 순수: 두 정강이를 함께 두르는 고리 위의 점. angle 0 = 화면 오른쪽, 양수 = 몸 앞(보는 쪽). level 0~2 = 겹, open = 벌어진 배.
static func ring(s: PackedVector2Array, thick: float, angle: float, level: float, open: float = 1.0) -> Vector2:
	var t := lerpf(UP.x, UP.y, clampf(level / 2.0, 0.0, 1.2))
	var l := s[0].lerp(s[1], t)
	var r := s[2].lerp(s[3], t)
	var up := ((s[1] + s[3]) - (s[0] + s[2])).normalized()
	up = (up + Vector2.UP * 1.3).normalized() if up.length_squared() > 0.5 and up.y < 0.2 else Vector2.UP  # 옆으로 벌려 선 다리에 고리가 가파르게 눕지 않게
	var ax := -up.orthogonal()
	var gap := (r - l) * 0.5
	var wide := absf(gap.dot(ax)) + thick
	var deep := maxf(absf(gap.dot(up)) + thick * FLAT, wide * FLAT)
	return (l + r) * 0.5 + (ax * cos(angle) * wide - up * sin(angle) * deep) * open


## 순수: 넘어져 다리를 접은 몸의 고리 — 네 자리의 가운데를 몸이 누운 방향으로 나란히 두른다 (무릎이 접히면 정강이 방향은 쓸 수 없다).
static func lying(s: PackedVector2Array, wide: float, turn: float, angle: float, level: float, open: float = 1.0) -> Vector2:
	var up := Vector2.UP.rotated(turn)
	var ax := -up.orthogonal()
	var mid := (s[0] + s[1] + s[2] + s[3]) * 0.25 + up * (level - 1.0) * 17.0
	return mid + (ax * cos(angle) * wide - up * sin(angle) * wide * FLAT) * open


func leg(angle: float, level: float, open: float = 1.0) -> Vector2:
	var up_at := ring(_now, _girth() * THICK, angle, level, open)
	return up_at if _down <= 0.0 else up_at.lerp(lying(_now, _girth() * 0.66, _turn, angle, level, open), _down)


## 올가미를 쥔 손.
func hand() -> Vector2:
	var p := _at(_b, 4, boss.sprite)
	return p if p.is_finite() else boss.global_position + Vector2(0, -_tall() * 2.0)


## 영웅의 허리.
func waist(p: Player) -> Vector2:
	var v := p.get_node_or_null("PlayerView")
	var rig: Node = MetaRef.valid(v.get("rig")) if v and "rig" in v else null
	if rig != _hero_rig:
		_hero_rig = rig
		_h = Live3DBonePoints.new(rig, PackedStringArray(["Hips"])) if rig else null
	var at := _at(_h, 0, MetaRef.valid(v.get("_sprite")) as Node2D) if _h else Vector2.INF
	return at if at.is_finite() else p.global_position + Vector2(0, -62)
