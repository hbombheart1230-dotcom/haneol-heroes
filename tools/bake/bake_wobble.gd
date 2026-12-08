class_name BakeWobble
extends RefCounted
## 동작이 없는 모델(올챙이처럼 뼈대만 있고 걷기 클립이 없는 것)을 굽는 '통째 흔들기' (새 모델 다섯, 12-08).
## 작업의 동작에 "src"가 없으면 쉬는 자세 그대로 두고, "wobble"의 값으로 모델 전체를 칸마다 흔든다:
##   (0칸은 쉬는 자세 그대로; bob은 |sin|이라 한 바퀴에 두 번 뜬다)
##   "bob": 위아래 (m), "pitch": 머리 들고 숙이기 (도), "yaw": 좌우 꼬리 흔들기 (도), "roll": 옆 기울기 (도),
##   "lunge": 앞으로 내닫기 (m, 한 번 나갔다 돌아옴 — 공격), "cycles": 한 바퀴 안에 몇 번 흔드나 (기본 1).
## 방향(8쪽)은 굽기 도구가 바깥 pivot으로 돌리므로 여기서는 모델 자기 좌표만 바꾼다 (앞 = +Z).


## f번째 칸(전체 frames)의 흔든 변환. rest는 흔들기 전 모델 변환 (작업의 "offset" 포함).
static func transform(rest: Transform3D, cfg: Dictionary, f: int, frames: int) -> Transform3D:
	var k := float(f) / maxf(float(frames), 1.0)
	var ph := TAU * k * float(cfg.get("cycles", 1.0))
	var s := sin(ph)
	var lunge := float(cfg.get("lunge", 0.0)) * sin(PI * k)  # 0 → 1 → 0 (한 번)
	var basis := Basis.from_euler(Vector3(
		deg_to_rad(float(cfg.get("pitch", 0.0)) * s),
		deg_to_rad(float(cfg.get("yaw", 0.0)) * s),
		deg_to_rad(float(cfg.get("roll", 0.0)) * s)))
	var move := Vector3(0.0, float(cfg.get("bob", 0.0)) * absf(s), lunge)
	return Transform3D(basis * rest.basis, rest.origin + move)
