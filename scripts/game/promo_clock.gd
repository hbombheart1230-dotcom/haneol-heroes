class_name PromoClock
extends RefCounted
## 홍보 영상 촬영 가지(promo/ad-19)에서만: 게임이 읽는 실제 시각을 한 곳으로 모은다. fake면 그린 프레임 수 × (1/fps) —
## 느린 클라우드 렌더(llvmpipe)에서도 컷인·소개 카드·깜박임이 영상 속에서 실제 속도로 보이게 (--fixed-fps와 짝).

static var fake := false
static var fps := 30


static func msec() -> int:
	return 1000 + int(Engine.get_process_frames() * 1000 / fps) if fake else Time.get_ticks_msec()


static func usec() -> int:
	return 1_000_000 + int(Engine.get_process_frames() * 1_000_000 / fps) if fake else Time.get_ticks_usec()
