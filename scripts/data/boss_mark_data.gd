class_name BossMarkData
extends Resource
## 우두머리 공격 예고와 같은 시각에 다른 자리에서도 터지는 표시 (BossMark, EnemyAttackData.marks): 화약 단지(둘레 여러 원)·
## 불배 흘려보내기(영웅을 지나는 긴 띠). 피해는 그 공격의 damage (난이도 배율이 이미 들어간 값), 대시로 피하면 회피.

enum Shape { CIRCLE, BAND }
## 표시를 놓는 법: AROUND = 예고 자리 둘레 고리에 count개 (첫 각도는 씨앗), ACROSS = 예고 자리를 지나 보스→영웅에 가로인 띠,
## PATH = 영웅이 방금 친 줄 기술의 줄을 따라 띠 하나 (HeroLine, 노량 그림자 닌자 — 줄이 없으면 아무 표시도 없다).
## 길이 = 줄 길이 + 앞뒤 path_pad, 폭 band_width.
## STUCK = 그 적이 꽂아 둔 칼 자리마다 (StuckBlade, 명량 쌍칼 무사 — 꽂힌 게 없으면 아무 표시도 없다).
## FLANKS = 줄 공격(돌진·찌르기) 양옆에 줄과 나란한 띠 둘 (빠질 길 막기, 사용자 결정 2026-12-01): 남은 길은 줄을 따라 앞뒤·몸 뚫기.
## AHEAD = 영웅이 선 자리(예고 자리)에 하나 + 가던 쪽 앞 spread px에 하나 (MarkAhead, 38 구루시마 화포 두 발).
enum Place { AROUND, ACROSS, FLANKS, STUCK, PATH, AHEAD }

@export var shape: Shape = Shape.CIRCLE
@export var place: Place = Place.AROUND
## 몇 개, 예고 자리에서 얼마나 떨어져서(px, AROUND).
@export var count: int = 2
@export var spread: float = 170.0
## 원 반지름(px).
@export var radius: float = 80.0
## AHEAD: 앞 발을 함께 쏘는 몫 (0~1, 나머지는 선 자리 한 발만).
@export var ahead_share: float = 1.0
## 띠 길이·폭(px, BAND).
@export var band_length: float = 1400.0
@export var band_width: float = 120.0
## 터질 때 이펙트 (비면 없음).
@export var vfx: SkillVfxData
## 터질 때 붓 그림을 몸 위 층(지휘관 이펙트 층, EnemyAttackFx.layer)에 — 원 표시는 반지름에 맞춤. 명량 갑판처럼
## 바닥 층이 덮이는 무대에서도 보이게 (구루시마 기술 세트 12-13). 비면 없음.
@export var top_vfx: SkillVfxData
## 터질 때 맞는 순간 부품 (BossHitFx, 30): 있으면 top_vfx·띠 획 대신. 띠는 띠를 따라 여러 자리에.
@export var hit: BossHitData
## 영웅급 단계(EnemyFxSet.grade)에서 top_vfx 대신 쓸 그림 (비면 벌의 hero_mark). 구루시마 화포(포탄 터짐) ≠ 물때 포격(물기둥), 12-14.
@export var hero_top_vfx: SkillVfxData
## true면 top_vfx를 몸 아래 바닥 층에 (EnemyFxSet.art_under_bodies와 같은 층, 영웅을 덮지 않음). false = 몸 위 (지금 그대로).
@export var top_floor := false
## true면 띠(BAND)가 터질 때 그 적의 띠 그림을 띠를 따라 폭에 맞춰 긋는다 (BandMarkFx, 12-22 메인 '맞는데 효과가 없음') — top_vfx 한 장 대신.
@export var band_fx := false
## band_fx에서 띠를 채워 흩날릴 조각 그림 (BandScatterFx, 12-22 죽림공 잎). 비면 띠 획 (BandMarkFx).
@export var scatter_tex: Texture2D
@export var scatter_count: int = 22
@export var scatter_size: Vector2 = Vector2(64, 32)
## 가장자리에서 띄울 px (0 = 조각 길이의 반; 그림에 빈 둘레가 있으면 줄인다), 처음 도는 각 범위(rad).
@export var scatter_edge: float = 0.0
@export var scatter_turn: float = 0.4
## 표시가 터진 자리에 깔 장판 (비면 없음) — 초충도 침 세 덩이: 떨어진 자리마다 끈끈이 (우두머리 원거리 견제).
@export var patch: GroundPatchData
## 있으면 이 자리로 진짜 도토리가 떨어져 튀고 구르다 멈춘다 (AcornFall, 12-23) — 띄우는 그림 대신. 판정·예고는 그대로.
@export var fall: AcornFallData
## 켜면 이 자리에 쇠덫이 벌어져 있다가 칠 때 맞물린다 (TrapSnapFx, 12-23 이만주 사냥 덫) — 띄우는 그림 대신. 주 공격 자리에도 하나.
@export var jaws: bool = false
## 있으면 칠 때부터 통나무 하나가 띠를 처음부터 끝까지 구르고, 몸을 지나는 때에 맞는다 (LogRollMark, 37). 예고 시간·띠·피해는 그대로.
@export var roll: LogRollData
@export_group("빠질 길 막기 (FLANKS)")
## 줄 길이(공격 length)의 flank_from~flank_to 구간에만 (0 = 우두머리, 1 = 줄 끝). 앞쪽을 비워 두면 우두머리 옆으로 비껴 들어가는 길이 남는다.
@export var flank_from: float = 0.3
@export var flank_to: float = 1.0
## 줄 가장자리와 띠 사이 틈(px). 띠 폭은 band_width.
@export var flank_gap: float = 0.0
## 주 공격이 친 뒤 이만큼(초) 늦게 터진다 (0 = 같이). 빠질 길 막기는 0.15: 주 공격을 내닫기 무적으로 넘긴 뒤 옆 띠에 내려앉으면 맞는다.
@export var strike_delay: float = 0.0
## PATH: 줄 앞뒤로 더 늘이는 길이(px).
@export var path_pad: float = 80.0
@export_group("남는 물살 (TideLinger, 명량 3국면)")
## 0보다 크면 띠(BAND)가 터진 뒤 이만큼(초) 물살로 남는다. 영웅에게는 더 피해가 없다 (붓 물결 그림, 붉지 않음).
@export var linger: float = 0.0
## 남은 물살에 표시를 놓은 우두머리가 들어오면 이만큼(초) 휘청 (한 번, 그 뒤 물살은 사라짐). "물살이 돌아섰다".
@export var owner_reel: float = 0.0
## 남은 물살 그림 색 (물빛, 붉은색 금지 — 붉은 인주는 예고 전용).
@export var linger_color: Color = Color(0.42, 0.62, 0.72, 0.42)
@export_group("그림 폭 접기 (BossFold, 묵포도도)")
## 0보다 크면 띠(BAND)가 칠 때 띠 안 영웅을 띠 가운데 선 쪽으로 이만큼(px)까지 끌어온다 (제어: 버팀 CcGuard 규칙 그대로, 내닫기 중이면 회피).
@export var pull_to_line: float = 0.0
## 켜면 띠 자리에 진짜 종이 폭이 펼쳐져 있다가 칠 때 접힌 선으로 접힌다 (FoldPaper, 12-23) — 띄우는 그림(top_vfx·hero_top_vfx) 대신. 판정·예고는 그대로.
@export var fold_paper: bool = false
## 끌려가는 시간(초).
@export var fold_time: float = 0.2
## ACROSS 띠의 가운데(접힌 선)를 예고 자리(영웅)에서 보스 쪽으로 이만큼(px) 옮긴다 (0이면 영웅 자리). 접기는 영웅이 띠 바깥쪽에 걸리게 해 선으로 끌려오게.
@export var across_offset: float = 0.0
