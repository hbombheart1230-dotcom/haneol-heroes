class_name ZoneGateData
extends Resource
## 구역 넘는 자리에 세우는 문 (ZoneGate, ZoneHopFeel.gate): 성한 그림으로 서 있다가 뛰어오르는 순간(ZoneHop 도움닫기 끝)
## 부서진 그림으로 바뀌고 조각이 튄다. 만주 목책 문 (시험판 6 사용자 "문 안 부수고 그냥 뛰어 넘어감", 0.4.4).
## 그림이 비면 아무것도 세우지 않는다 (그림 받기 전·다른 전장 = 예전 그대로).

## 성한 문 / 부서진 문 (발이 그림 아래 가운데). 부서진 그림이 비면 부술 때 사라진다.
@export var intact: Texture2D
@export var broken: Texture2D
## 화면 높이(px). 폭은 그림 비율대로.
@export var height: float = 220.0
## 넘는 자리(ZoneData.exits)에서 넘어갈 쪽으로 이만큼(px) 앞에 세운다 (영웅이 문을 향해 돌진해 부순다). 넘는 자리가 지도 끝에 붙은
## 가로 이음 전장(초충도)은 음수로 넘는 자리 안쪽에 세운다 (지도 밖에 서면 안 보임).
@export var ahead: float = 60.0
## 부술 때 조각·먼지 (비면 ZoneHopFxData.takeoff_vfx만).
@export var break_vfx: SkillVfxData
## 부술 때 잠깐 커졌다 돌아오는 배율과 시간(초).
@export var pop_scale: float = 1.12
@export var pop_time: float = 0.18
## 뛰는 자리에서 이 거리(px) 안의 문만 부순다 (다른 넘는 자리 문은 그대로).
@export var reach: float = 420.0
