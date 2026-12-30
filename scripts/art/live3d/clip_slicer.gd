class_name ClipSlicer
extends RefCounted
## 동작 자르기 (순수 계산): 원본 동작의 [start, end] 구간을 길이 out_len(초)로 늘이거나 줄여 새 동작으로 만든다.
## 구운 시트와 같은 길이가 되므로 1배속 재생 = 지금 피해 시점 그대로. 뿌리 뼈 수평 이동은 rest로 고정 (굽기와 같다).
## Godot에 동작 일부를 잘라 내는 기본 기능이 없어 직접 만든다 (트랙 보간 함수만 쓴다).

## 결과 키 간격 (초). 원본(30fps)보다 촘촘해 늘여도 매끄럽다.
const STEP := 1.0 / 60.0


## win = (start, end) 초. loop면 반복 동작 (끝 → 처음이 이어진다).
## times(칸마다 원본 시각, 굽기 작업의 "times")가 있으면 고르게 나눈 결과 시각에 그 원본 시각을 놓고 사이를 잇는다
## (준비에 칸을 많이, 베는 순간에 적게 = 준비는 천천히, 베기는 빠르게. 구운 칸과 같은 박자).
## lift = [[원본 초, 뿌리 뼈 단위 높이], …]: 뿌리 뼈를 그만큼 올리고 내린다 (clip "lift_by").
static func slice(src: Animation, win: Vector2, out_len: float, loop: bool, root_track: NodePath = NodePath(""),
		root_rest: Vector3 = Vector3.ZERO, times: Array = [], beats: Array = [], lift: Array = []) -> Animation:
	var a := Animation.new()
	a.length = maxf(out_len, STEP)
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var n := maxi(ceili(a.length / STEP), 1)
	var last := n - 1 if loop else n  # 반복이면 끝 키 = 처음 키라 빼고, 아니면 끝까지
	for t in src.get_track_count():
		var type := src.track_get_type(t)
		if type not in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
			continue
		var path := src.track_get_path(t)
		var i := a.add_track(type)
		a.track_set_path(i, path)
		a.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
		for k in last + 1:
			var ot := minf(k * STEP, a.length)
			var st := source_time(ot, win, a.length) if times.size() < 2 else timed_source(ot, times, a.length)
			if beats.size() >= 2:
				st = beat_source(ot, beats)
			match type:
				Animation.TYPE_POSITION_3D:
					var p := src.position_track_interpolate(t, st)
					if path == root_track:
						p = Vector3(root_rest.x, p.y + (beat_source(st, lift) if lift.size() >= 2 else 0.0), root_rest.z)
					a.position_track_insert_key(i, ot, p)
				Animation.TYPE_ROTATION_3D:
					a.rotation_track_insert_key(i, ot, src.rotation_track_interpolate(t, st))
				Animation.TYPE_SCALE_3D:
					a.scale_track_insert_key(i, ot, src.scale_track_interpolate(t, st))
	return a


## 동작 전체를 뿌리뼈 둘레로 deg도 돌린다 (+ = 왼쪽, clip "yaw"): 옆으로 겨누는 활 동작에서 활이 과녁을 보게 (12-29).
static func turn(a: Animation, root_track: NodePath, deg: float) -> void:
	var i := a.find_track(root_track, Animation.TYPE_ROTATION_3D)
	var q := Quaternion(Vector3.UP, deg_to_rad(deg))
	for k in a.track_get_key_count(i) if i >= 0 else 0:
		a.track_set_key_value(i, k, q * (a.track_get_key_value(i, k) as Quaternion))


## 머리만 deg도 돌린다 (bones에 고루 나눠): 몸을 튼 궁수가 얼굴은 과녁을 보게 (turn 뒤에 부른다).
static func face(a: Animation, sk: Skeleton3D, root_track: NodePath, bones: Array[StringName], deg: float) -> void:
	var at := String(root_track).get_slice(":", 0)
	for name in bones:
		var b := sk.find_bone(name)
		var i := a.find_track(NodePath("%s:%s" % [at, name]), Animation.TYPE_ROTATION_3D)
		if b < 0 or i < 0:
			continue
		var q := Quaternion(Vector3.UP, deg_to_rad(deg / bones.size()))
		for k in a.track_get_key_count(i):
			var up := Quaternion.IDENTITY  # 부모 뼈의 몸 기준 방향
			var p := sk.get_bone_parent(b)
			while p >= 0:
				var j := a.find_track(NodePath("%s:%s" % [at, sk.get_bone_name(p)]), Animation.TYPE_ROTATION_3D)
				up = (a.rotation_track_interpolate(j, a.track_get_key_time(i, k)) if j >= 0
					else sk.get_bone_rest(p).basis.get_rotation_quaternion()) * up
				p = sk.get_bone_parent(p)
			a.track_set_key_value(i, k, (up.inverse() * q * up * (a.track_get_key_value(i, k) as Quaternion)).normalized())


## 결과 시각 → 원본 시각 (구간 안에서 비례).
static func source_time(out_t: float, win: Vector2, out_len: float) -> float:
	return win.x + (win.y - win.x) * clampf(out_t / maxf(out_len, 0.0001), 0.0, 1.0)


## 칸 시각표로: 구운 칸 i가 보이기 시작하는 시각 i × out_len / 칸 수에 times[i] (맞닿는 칸이 구운 그림과 같은 순간),
## 사이는 직선, 마지막 칸 뒤는 붙잡는다.
static func timed_source(out_t: float, times: Array, out_len: float) -> float:
	var u := minf(clampf(out_t / maxf(out_len, 0.0001), 0.0, 1.0) * times.size(), times.size() - 1)
	var i := mini(int(u), times.size() - 2)
	return lerpf(float(times[i]), float(times[i + 1]), u - i)


## 박자표로 (12-24 "빨리감기 느낌"): beats = [[결과 초, 원본 초], …], 점 사이는 곧게, 처음 앞·마지막 뒤는 붙잡는다.
## 원본의 좋은 조각만 제 빠르기 가까이 쓰고, 맞는 자세를 붙잡고(원본 초가 거의 안 감), 나머지는 건너뛴다 (판정·간격은 그대로).
static func beat_source(out_t: float, beats: Array) -> float:
	for i in range(1, beats.size()):
		var a: Array = beats[i - 1]
		var b: Array = beats[i]
		if out_t < float(b[0]):
			return lerpf(float(a[1]), float(b[1]), clampf((out_t - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001), 0.0, 1.0))
	return float((beats[-1] as Array)[1])


## 굽기 구간 (BakeTip.window와 같은 규칙): 없거나 이상하면 전체.
static func window(clip: Dictionary, length: float) -> Vector2:
	var s := clampf(float(clip.get("start", 0.0)), 0.0, length)
	var e := clampf(float(clip.get("end", length)), 0.0, length)
	return Vector2(0.0, length) if e <= s else Vector2(s, e)
