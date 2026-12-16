class_name SimCamera
extends RefCounted
## 빠른 시뮬의 카메라 (자동 조작 전용, 12-16): 장면 카메라는 그리기 프레임마다 부드럽게 따라간다 (Camera2D 기본, 폰은 1/60초 프레임).
## 헤드리스 시뮬은 그리기 프레임이 드물어 한 프레임이 게임 0.3~0.5초 — 따라가기 몫(빠르기 × 프레임 시간)이 1을 넘어 화면이 넘쳐 출렁였다
## (±1000px: CameraView.rect를 쓰는 적 등장 자리·주머니·화면 판정이 틀렸다). 따라가기를 물리 틱(늘 게임 1/60초)에 맞춰 폰과 같게 한다.
## 게임 코드는 그대로 — 이 파일은 tools/sim (APK에 없음).


static func steady(scene: Node) -> void:
	var cam := scene.get_viewport().get_camera_2d() if scene and scene.is_inside_tree() else null
	if cam:
		cam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
