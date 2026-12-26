class_name YiArcStroke
extends YiBowStroke
## 순신 칼바람의 휜 획 (32, 한 붓 규칙): 울돌목 휜 획(YiBowStroke)과 같은 파도 붓 — 흰 물마루 앞날 + 쪽빛 붓결 — 을
## 임의의 두 끝·휨·부채 위에 입힌다. 셰이더로 만든 단색 파랑 면 대신 29의 파도 붓. 영웅을 따라다니지 않고 노드째 옮기면 그림도 같이 간다.
## 길 = pts (노드 기준 좌표), 앞날 쪽 = dir. 그림만, 판정 없음.

var pts := PackedVector2Array()
## 0보다 크면 한쪽이 무거운 그림(파도격 물결: 가는 꼬리 → 큰 물마루)을 접어 입힌다: 길의 fold 자리에 물마루, 양 끝은 가는 꼬리 (초승달).
var fold := 0.0
var fold_art := Vector2(0.06, 0.88)  ## 접을 때 쓰는 그림의 꼬리 ~ 물마루 자리


## 두 끝 from→to를 잇는 휜 날: out 쪽으로 가운데가 bend만큼 불룩 (BladeCutFx.play와 같은 길). w = 획 굵기.
static func cut(ctx: SkillContext, tex: Texture2D, p_sw: SwingStripData, from: Vector2, to: Vector2, bend: float, out: Vector2,
		w: float, p_ink: Color = Color.WHITE, age := 0.0) -> YiArcStroke:
	var pts_w := PackedVector2Array()
	for i in 17:
		var s := i / 16.0
		var u := 2.0 * s - 1.0
		pts_w.append(from.lerp(to, s) + out * bend * (0.5 - 0.8 * u * u))
	return _make(ctx, tex, p_sw, pts_w, out, w, p_ink, age)


## 부채를 도는 날 (막타): origin에서 aim 쪽 반지름 radius·각 deg, side 쪽으로 쓸고 간다. 안쪽에서 시작해 바깥으로 감긴다 (spiral).
static func sweep(ctx: SkillContext, tex: Texture2D, p_sw: SwingStripData, origin: Vector2, aim: Vector2, radius: float, deg: float,
		side: float, w: float, spiral := 0.0, p_ink: Color = Color.WHITE, age := 0.0) -> YiArcStroke:
	var pts_w := PackedVector2Array()
	var half := deg_to_rad(deg) * 0.5
	for i in 25:
		var s := i / 24.0
		var rim := radius * (1.0 - spiral * pow(1.0 - minf(s / 0.62, 1.0), 1.6))
		pts_w.append(origin + Vector2.from_angle(aim.angle() + signf(side) * lerpf(-half, half, s)) * rim)
	return _make(ctx, tex, p_sw, pts_w, aim, w, p_ink, age)


static func _make(ctx: SkillContext, tex: Texture2D, p_sw: SwingStripData, world_pts: PackedVector2Array, front: Vector2, w: float,
		p_ink: Color, age: float) -> YiArcStroke:
	if tex == null or p_sw == null or ctx == null or ctx.world == null or not ctx.world.is_inside_tree() or world_pts.size() < 2:
		return null
	var decals := Feedback.instance.decals if Feedback.instance else null
	if decals == null or not is_instance_valid(decals) or not decals.is_inside_tree():
		return null
	var n := YiArcStroke.new()
	n.tex = tex
	n.sw = p_sw
	n.dir = front.normalized()
	n.width = w
	n.ink = p_ink
	n.bow = 1.0
	n._seed = int(absf(world_pts[0].x) * 7.0 + absf(world_pts[0].y) * 13.0)
	for p in world_pts:
		n.pts.append(p - world_pts[0])
	n.material = _tint_of(decals.material)
	n.z_as_relative = decals.z_as_relative
	n.z_index = decals.z_index
	decals.get_parent().add_child(n)
	decals.get_parent().move_child(n, decals.get_index() + 1)
	n.global_position = world_pts[0]
	n._t = age
	return n


func art_x(p: float, k: float) -> float:
	if fold <= 0.0:
		return super.art_x(p, k)
	return lerpf(fold_art.x, fold_art.y, p / fold if p < fold else (1.0 - p) / (1.0 - fold))


func point(p: float) -> Vector2:
	var f := clampf(p, 0.0, 1.0) * float(pts.size() - 1)
	var i := mini(int(f), pts.size() - 2)
	return pts[i].lerp(pts[i + 1], f - float(i))


## 붓 길이가 짧은 시간만 보이는 잔 칼용: draw·dry를 줄인 사본 (같은 값은 한 번만 만든다).
static var _timed: Dictionary = {}

static func timed(base: SwingStripData, draw_s: float, dry_s: float) -> SwingStripData:
	if base == null:
		return null
	var key := "%d:%d:%d" % [base.get_instance_id(), roundi(draw_s * 1000.0), roundi(dry_s * 1000.0)]
	if not _timed.has(key):
		var d := base.duplicate() as SwingStripData
		d.draw = draw_s
		d.hold = draw_s * 0.15
		d.dry = dry_s
		d.ink_peak = 0.0
		_timed[key] = d
	return _timed[key]
