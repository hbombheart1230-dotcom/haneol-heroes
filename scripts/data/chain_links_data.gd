class_name ChainLinksData
extends Resource
## 고리 이음 사슬 (12-17 사용자 '가': "쇠사슬이 너무 그냥 그림 덩어리") — 베를레 줄 위에 고리 그림 두 장(납작·옆면)을 번갈아.
## 시험 스위치 '사슬 그림' (고리 / 지금): enabled = 거짓이면 옛 한 장 그림.

@export var enabled: bool = true
@export var atlas: Texture2D
## 고리 여러 장 (12-17 사용자 "그림 5 6가지 안써?"): 아틀라스 4×2 칸 중 짝수 고리는 face_cells, 홀수 고리는 side_cells에서
## 고리 번호로 골라 (깜박이지 않음). 거짓이면 v6 두 장 (칸 0·1). 스위치 '사슬 그림' 셋째 값.
@export var many: bool = false
@export var face_cells: PackedInt32Array = PackedInt32Array([0, 2, 4, 5, 6, 7])
@export var side_cells: PackedInt32Array = PackedInt32Array([1, 3])
## 고리 한 개 그림 크기(px, 사슬 방향 길이)와 고리 사이 간격 (그림 크기에 곱함, 이웃 고리가 겹쳐 물리게 1보다 작게).
@export var link_px: float = 40.0
@export var pitch: float = 0.62
@export var max_links: int = 64
## 고리마다 조금씩 다르게 (12-17 Codex v5 '간격·각도가 균일해 절차적'): 회전 ±도, 크기 ±비율 (고리 번호로 정해짐, 깜박이지 않음).
@export var jitter_deg: float = 7.0
@export var jitter_size: float = 0.07
## 고리 여러 장일 때 (12-18 메인: 그림이 이미 8장이라 흔들기는 작게, Codex v7 '흔들리는 그림 같음').
@export var many_jitter_deg: float = 3.0
@export var many_jitter_size: float = 0.03
## 땅 그림자 진하기·내림 (Claude v5 셋 모두 '그림자가 약해 떠 보임').
@export var shadow_alpha: float = 0.72
@export var shadow_drop: float = 18.0
## 칠 자리 고리가 맞을 때 흔들림 (Codex v5 '여기를 친다'): 반경 안 고리를 회전·밀기, hit_t초에 잦아듦.
@export var hit_radius: float = 60.0
@export var hit_deg: float = 22.0
@export var hit_push: float = 9.0
@export var hit_t: float = 0.3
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
