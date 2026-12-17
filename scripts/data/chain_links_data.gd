class_name ChainLinksData
extends Resource
## 고리 이음 사슬 (12-17 사용자 '가': "쇠사슬이 너무 그냥 그림 덩어리") — 베를레 줄 위에 고리 그림 두 장(납작·옆면)을 번갈아.
## 시험 스위치 '사슬 그림' (고리 / 지금): enabled = 거짓이면 옛 한 장 그림.

@export var enabled: bool = true
@export var atlas: Texture2D
## 고리 한 개 그림 크기(px, 사슬 방향 길이)와 고리 사이 간격 (그림 크기에 곱함, 이웃 고리가 겹쳐 물리게 1보다 작게).
@export var link_px: float = 40.0
@export var pitch: float = 0.62
@export var max_links: int = 64
@export_group("줄")
@export var points: int = 14
@export var gravity: float = 900.0  # 화면 아래로 처짐 (px/s²)
@export var damping: float = 0.985
@export var iterations: int = 3
@export var slack_fly: float = 1.12  # 날아가는 동안 줄 길이 / 직선 거리 (출렁임)
@export var slack_bite: float = 1.03  # 박힌 뒤 가운데 처짐
@export var throw_wave: float = 6.0  # 던질 때 옆으로 미는 물결 (px/틀)
@export_group("박힘·끊김")
@export var bite_taut_t: float = 0.12  # 박히는 순간 팽팽 (줄 길이 0.99)
@export var bite_shake: float = 7.0  # 팽팽한 떨림 폭 (px)
@export var bite_shake_t: float = 0.4
@export var bite_shake_hz: float = 13.0
@export var recoil: float = 26.0  # 끊긴 우두머리 쪽 끝이 튕겨 가는 첫 밀기 (px/틀)
@export var reel_to: float = 0.15  # 끊긴 뒤 우두머리 쪽 줄이 감겨 남는 길이 비율
