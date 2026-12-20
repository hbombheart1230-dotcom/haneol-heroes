class_name Live3DAttachData
extends Resource
## 3D 모델 뼈에 붙이는 그림 한 장 (12-20 소다 '불타는 배 거인': 등에 부서진 배 조각). Live3DAttach가 SubViewport 안에서
## 뼈(BoneAttachment3D)에 판(Sprite3D)으로 붙여 몸이 돌고 움직일 때 같이 간다 (2D로 겹치면 몸이 돌 때 어긋난다).
## 그림은 손그림 한 장 (기본 도형 아님). 3D 조명을 받아 몸과 같은 수묵 후처리를 탄다.

## 붙일 뼈 이름 (모델 뼈대에 없으면 붙이지 않는다).
@export var bone: String = "Spine02"
@export var texture: Texture2D
## 판 높이 (m, 3D 세계). 너비는 그림 비율대로.
@export var height: float = 1.5
## 뼈 기준 자리 (m)와 돌림 (도). 판은 기본으로 모델 앞(+Z)을 본다.
@export var offset: Vector3 = Vector3.ZERO
@export var rotation_degrees: Vector3 = Vector3.ZERO
## 세로축만 카메라를 보게 (어느 쪽으로 돌아도 납작한 옆면이 되지 않게). 끄면 뼈를 따라 돈다.
@export var face_camera_y: bool = true
## 그림 좌우 뒤집기 (한 그림을 왼쪽·오른쪽 어깨에 같이 쓸 때).
@export var flip_h: bool = false
## 몸 위에 그리기 (깊이 무시): 갑옷 위에 돋은 조각이 몸 안에 묻혀 안 보이지 않게 (12-20 모용희 어깨·팔).
@export var on_top: bool = false
## 3D 조명을 받나 (끄면 그림 색 그대로).
@export var shaded: bool = true
## 거인 변신 뒤에만 (12-20 모용희 얼음 거인): 처음엔 숨기고, 변신이 커지는 동안(GiantForm) 바닥에서부터 돋아난다.
@export var reveal_on_giant: bool = false
## 돋아나는 차례 (0~1, 커지는 구간 안에서 이 판이 시작하는 때). 판마다 어긋나게 두면 그어지듯 차례로 돋는다.
@export var reveal_at: float = 0.0
