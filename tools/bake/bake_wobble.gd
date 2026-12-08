class_name BakeWobble
extends RefCounted
## 모델 전체를 칸마다 움직여 굽는 '통째 흔들기' (새 모델 다섯, 12-08).
## ① 동작이 없는 모델(올챙이): 작업의 동작에 "src"가 없으면 쉬는 자세 그대로 두고 흔든다.
## ② 동작 클립의 한 자세를 눕히고 굴리기 (늑대 넘어짐·날아감·죽음, 크레딧 없이): "src" 동작 칸 위에 얹는다.
## "wobble" 값 (각도는 도, 거리는 m, 앞 = +Z):
##   되풀이 (0칸 = 쉬는 자세; bob은 |sin|이라 한 바퀴에 두 번 뜬다):
##     "bob" 위아래, "pitch" 머리 들고 숙이기, "yaw" 좌우 흔들기, "roll" 옆 기울기, "cycles" 한 바퀴 몇 번 (기본 1)
##   한 번:
##     "lunge" 앞으로 나갔다 돌아옴 (m)
##     "ramp": {"pitch","yaw","roll","up","fwd"} 첫 칸 0 → 끝 칸 그 값 (쓰러짐·죽음)
##     "arc":  {"pitch","yaw","roll","up","fwd"} 0 → 가운데 칸 그 값 → 0 (날아오름)
##     "hold": {"pitch","yaw","roll","up","fwd"} 앞 1/4에 그 값까지 → 그대로 → 끝 1/4에 0 (넘어져 누웠다 일어남, 검토 12-08)
## 방향(8쪽)은 굽기 도구가 바깥 pivot으로 돌리므로 여기서는 모델 자기 좌표만 바꾼다.

const AXES := ["pitch", "yaw", "roll", "up", "fwd"]


## f번째 칸(전체 frames)의 흔든 변환. rest는 흔들기 전 모델 변환 (작업의 "offset" 포함).
static func transform(rest: Transform3D, cfg: Dictionary, f: int, frames: int) -> Transform3D:
	var k := float(f) / maxf(float(frames), 1.0)
	var ph := TAU * k * float(cfg.get("cycles", 1.0))
	var s := sin(ph)
	var once := {}  # 한 번 움직이는 몫 (ramp·arc) 축별 합
	var kr := float(f) / maxf(float(frames - 1), 1.0)  # 0 → 1 (끝 칸이 끝 값)
	for ax: String in AXES:
		once[ax] = float((cfg.get("ramp", {}) as Dictionary).get(ax, 0.0)) * kr \
			+ float((cfg.get("arc", {}) as Dictionary).get(ax, 0.0)) * sin(PI * kr) \
			+ float((cfg.get("hold", {}) as Dictionary).get(ax, 0.0)) * hold_curve(kr)
	var lunge := float(cfg.get("lunge", 0.0)) * sin(PI * k)  # 0 → 1 → 0 (한 번)
	var basis := Basis.from_euler(Vector3(
		deg_to_rad(float(cfg.get("pitch", 0.0)) * s + once["pitch"]),
		deg_to_rad(float(cfg.get("yaw", 0.0)) * s + once["yaw"]),
		deg_to_rad(float(cfg.get("roll", 0.0)) * s + once["roll"])))
	var move := Vector3(0.0, float(cfg.get("bob", 0.0)) * absf(s) + once["up"], lunge + once["fwd"])
	return Transform3D(basis * rest.basis, rest.origin + move)


## 0 → 1 (앞 1/4) → 1 → 0 (끝 1/4). 넘어짐 칸은 쓰러진 정도(down_progress)로 고르므로 누운 칸이 길어야 한다.
static func hold_curve(k: float) -> float:
	return clampf(minf(k, 1.0 - k) * 4.0, 0.0, 1.0)
