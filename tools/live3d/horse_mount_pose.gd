extends RefCounted
## 기마 적 말 질주 (12-21 사용자 "완전 회전목마" → 안 '가'): CC0 말(Quaternius Horse.glb)의 진짜 동작을 원래 Meshy 말 몸에 옮긴다.
## 순수 계산 — 원본 말 뼈 자세(모델 공간) → 우리 메시 공간 변환 D (꼭짓점 v → D·v). 설정은 굽기 작업의 "live3d_horse".
##   몸통(= 기수 Hips, 말 몸통·기수 다리가 묶임): 원본 body 뼈(Torso2)가 질주 평균 자세에서 돈 만큼, 엉덩이 뼈 둘레로 + 위아래 출렁임.
##     앞뒤·옆 이동은 없다 (ClipSlicer가 뿌리 뼈 x·z를 쉬는 자리로 묶는다 — 다리·목만 움직이면 이음매가 벌어진다).
##   목·꼬리(chains): 원본 뼈가 평균 자세에서 돈 만큼을 우리 관절에서 (부모를 따라).
##   뒷다리: 마디마다 원본 마디 방향을 그대로 (절대 겨눔). 앞다리: 팔꿈치에서 두 마디 IK로 원본 발굽 길(어깨 기준)을 따라감
##     (원래 말은 앞다리를 접은 채 몸이 낮게 만들어져, 원본 방향대로 다 펴면 발굽이 땅을 뚫는다).
## 관절 좌표는 메시 좌표 [z, y] (m, 앞 = +Z), x는 다리마다 하나. 파이썬 미리보기와 같은 식 (README 외부 자산).

const Retarget := preload("res://tools/live3d/retarget_clip.gd")
const REF_SAMPLES := 24

var cfg: Dictionary
var k := 0.35
var anchor := Vector3.ZERO  ## 엉덩이 뼈의 메시 좌표 (몸통이 도는 중심)
var src: Skeleton3D
var src_path := ""
var src_xf := Transform3D.IDENTITY  ## 원본 뼈대 공간 → 원본 모델 공간
var ref := {}  ## 원본 뼈 이름 → 질주 평균 전역 회전 (모델 공간)
var ref_y := 0.0  ## 질주 평균 body 높이 (원본 모델 공간)


## horse_root: 원본 말 장면 (인스턴스). gallop: 평균 자세를 잡을 동작.
func setup(c: Dictionary, horse_root: Node, gallop: Animation, hips_anchor: Vector3) -> void:
	cfg = c
	k = float(c.get("scale", 0.35))
	anchor = hips_anchor
	src = horse_root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	src_path = String(horse_root.get_path_to(src))
	src_xf = Retarget._model_xf(horse_root, src)
	var sums := {}
	var y := 0.0
	for i in REF_SAMPLES:
		var pose := model_pose(gallop, gallop.length * i / REF_SAMPLES)
		for name in _ref_bones():
			var b: Basis = (pose[bone(name)] as Transform3D).basis.orthonormalized()
			var s: Basis = sums.get(name, Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO))
			sums[name] = Basis(s.x + b.x, s.y + b.y, s.z + b.z)
		y += (pose[bone(String(cfg.get("body", "Torso2")))] as Transform3D).origin.y
	for name in sums:
		ref[name] = (sums[name] as Basis).orthonormalized()
	ref_y = y / REF_SAMPLES


func bone(name: String) -> int:
	return src.find_bone(name)


func _ref_bones() -> Array:
	var out := [String(cfg.get("body", "Torso2"))]
	for ch: Dictionary in cfg["chains"]:
		out.append_array(ch["bones"])
	return out


## 시각 t의 원본 뼈 전역 자세 (모델 공간).
func model_pose(anim: Animation, t: float) -> Array:
	var out: Array = []
	for g: Transform3D in Retarget._global_pose(anim, src_path, src, t):
		out.append(src_xf * g)
	return out


## 다리 관절 (메시 공간).
static func leg_joints(leg: Dictionary) -> Array:
	var out: Array = []
	for zy: Array in leg["joints"]:
		out.append(Vector3(float(leg["x"]), float(zy[1]), float(zy[0])))
	return out


static func chain_joints(ch: Dictionary) -> Array:
	var out: Array = []
	for zy: Array in ch["joints"]:
		out.append(Vector3(0.0, float(zy[1]), float(zy[0])))
	return out


## T(at) · R · T(-from): from에 있던 것을 R로 돌려 at에 놓는다.
static func pivot(r: Basis, from: Vector3, at: Vector3) -> Transform3D:
	return Transform3D(r, at - r * from)


## 원본 자세 하나 → {"Hips": D, 사슬 뼈 이름: D, "<다리><마디>": D, "<다리>_hoof": 발굽 관절 위치}.
func frame(pose: Array) -> Dictionary:
	var d := {}
	var body := String(cfg.get("body", "Torso2"))
	var g: Transform3D = pose[bone(body)]
	var dr: Basis = g.basis.orthonormalized() * (ref[body] as Basis).inverse()
	d["Hips"] = pivot(dr, anchor, anchor + Vector3(0.0, (g.origin.y - ref_y) * k, 0.0))
	for ch: Dictionary in cfg["chains"]:
		var par: Transform3D = d["Hips"]
		var js := chain_joints(ch)
		var bones: Array = ch["bones"]
		for i in bones.size():
			var name := String(bones[i])
			var r: Basis = (pose[bone(name)] as Transform3D).basis.orthonormalized() * (ref[name] as Basis).inverse()
			r = scaled_turn(r, float(ch.get("gain", 1.0)))
			var m := pivot(r, js[i], par * (js[i] as Vector3))
			d[name] = m
			par = m
	for leg: Dictionary in cfg["legs"]:
		if leg.has("shoulder"):
			_front_leg(d, leg, pose)
		else:
			_hind_leg(d, leg, pose)
	return d


## 회전 r을 gain배로 (축 그대로, 각만). 목·머리가 몸통에 붙어 보이던 것 (Codex 12-21) → 사슬 "gain".
static func scaled_turn(r: Basis, gain: float) -> Basis:
	if is_equal_approx(gain, 1.0):
		return r
	var q := r.get_rotation_quaternion()
	if q.get_angle() < 0.0001:
		return r
	return Basis(q.get_axis().normalized(), q.get_angle() * gain)


## 원본 마디 끝 (다음 마디 뿌리, 마지막은 뼈 끝 tip = 원본 glTF *_end 노드의 뼈 공간 자리 — 뼈대가 아니라 따로 적는다).
## pose는 src_xf(축척 포함)를 이미 곱한 모델 공간 자세라 tip을 그대로 곱한다.
func _src_points(leg: Dictionary, pose: Array) -> Array:
	var names: Array = leg["src"]
	var out: Array = []
	for n in names:
		out.append((pose[bone(String(n))] as Transform3D).origin)
	var t: Array = leg["tip"]
	var g: Transform3D = pose[bone(String(names[-1]))]
	out.append(g * Vector3(float(t[0]), float(t[1]), float(t[2])))
	return out


func _hind_leg(d: Dictionary, leg: Dictionary, pose: Array) -> void:
	var js := leg_joints(leg)
	var sp := _src_points(leg, pose)
	var pts: Array = [(d["Hips"] as Transform3D) * (js[0] as Vector3)]
	for i in js.size() - 1:
		var dir: Vector3 = ((sp[i + 1] as Vector3) - (sp[i] as Vector3)).normalized()
		pts.append((pts[i] as Vector3) + dir * (js[i + 1] as Vector3).distance_to(js[i]))
	var n := js.size() - 1
	var floor_y := (js[n] as Vector3).y  # 발굽 관절이 쉬는 높이 = 땅 (Codex 12-21: 뒷발굽이 땅 아래로)
	if (pts[n] as Vector3).y < floor_y and n >= 2:  # 마지막 두 마디를 IK로 접어 땅 위에 (비절은 뒤로 굽는다)
		var tgt: Vector3 = pts[n]
		tgt.y = floor_y
		var two := ik2(pts[n - 2], tgt, (js[n - 1] as Vector3).distance_to(js[n - 2]),
			(js[n] as Vector3).distance_to(js[n - 1]), -1.0)
		pts[n - 1] = two[0]
		pts[n] = two[1]
	for i in n:
		var rest: Vector3 = (js[i + 1] as Vector3) - (js[i] as Vector3)
		var to: Vector3 = (pts[i + 1] as Vector3) - (pts[i] as Vector3)
		d["%s%d" % [leg["name"], i]] = pivot(Basis(Quaternion(rest.normalized(), to.normalized())), js[i], pts[i])
	d["%s_hoof" % leg["name"]] = pts[n]


## 두 마디 IK: root에서 길이 a·b로 tgt에 닿는 [가운데 관절, 끝] (몸 옆 평면, pole_z 쪽으로 굽음: 1 = 앞, -1 = 뒤).
static func ik2(root: Vector3, tgt: Vector3, a: float, b: float, pole_z: float) -> Array:
	var v := tgt - root
	var dist := clampf(v.length(), absf(a - b) + 0.0001, a + b - 0.0001)
	var u := v.normalized()
	var ca := (a * a + dist * dist - b * b) / (2.0 * a * dist)
	var sa := sqrt(maxf(0.0, 1.0 - ca * ca))
	var pole := Vector3.RIGHT.cross(u).normalized()
	if pole.z * pole_z < 0.0:
		pole = -pole
	return [root + (u * ca + pole * sa) * a, root + u * dist]


func _front_leg(d: Dictionary, leg: Dictionary, pose: Array) -> void:
	var js := leg_joints(leg)
	var sp := _src_points(leg, pose)
	var hips: Transform3D = d["Hips"]
	var sh: Array = leg["shoulder"]
	var st := hips * Vector3(float(leg["x"]), float(sh[1]), float(sh[0]))
	var et := hips * (js[0] as Vector3)
	var tgt := st + ((sp[2] as Vector3) - (sp[0] as Vector3)) * k
	tgt.y = maxf(tgt.y, (js[2] as Vector3).y)  # 발굽 관절이 쉬는 높이 아래로는 (땅)
	var two := ik2(et, tgt, (js[1] as Vector3).distance_to(js[0]), (js[2] as Vector3).distance_to(js[1]), 1.0)  # 무릎은 앞으로
	var pts := [et, two[0], two[1]]
	for i in 2:
		var rest: Vector3 = (js[i + 1] as Vector3) - (js[i] as Vector3)
		var to: Vector3 = (pts[i + 1] as Vector3) - (pts[i] as Vector3)
		d["%s%d" % [leg["name"], i]] = pivot(Basis(Quaternion(rest.normalized(), to.normalized())), js[i], pts[i])
	d["%s_hoof" % leg["name"]] = pts[2]


## 우리가 더하는 뼈 이름들 (스킨 묶음 순서): 다리 마디, 사슬 뼈. 이름 앞에 "Horse_".
static func part_names(c: Dictionary) -> Array:
	var out: Array = []
	for leg: Dictionary in c["legs"]:
		for i in (leg["joints"] as Array).size() - 1:
			out.append("%s%d" % [leg["name"], i])
	for ch: Dictionary in c["chains"]:
		for b in ch["bones"]:
			out.append(String(b))
	return out


## 그 뼈의 쉬는 자리 (메시 공간, 회전 없음): 다리 마디 뿌리·사슬 관절.
static func part_joint(c: Dictionary, part: String) -> Vector3:
	for leg: Dictionary in c["legs"]:
		for i in (leg["joints"] as Array).size() - 1:
			if part == "%s%d" % [leg["name"], i]:
				return leg_joints(leg)[i]
	for ch: Dictionary in c["chains"]:
		var i := (ch["bones"] as Array).find(part)
		if i >= 0:
			return chain_joints(ch)[i]
	return Vector3.ZERO
