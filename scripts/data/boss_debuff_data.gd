class_name BossDebuffData
extends Resource
## 대장 디버프 기술 (12-23 사용자 "좋아! 굿", EnemyAttackData.debuff): 이 공격이 영웅에게 한동안 거는 방해. 실행은 BossDebuff.
## 대장을 더하는 법과 규칙: docs/design/boss_debuffs.md.
## 배열 순번 = 고른 난이도 (0 보통 · 1 어려움 · 2 지옥, 짧으면 마지막 값, 비면 0 = 공격 값 그대로).

## TETHER 계속 끌기 (BossTether): 줄에 걸려 대장 쪽으로 끌린다. 걷기·공격은 되고, 내닫기 한 번이면 끊기며 대장이 비틀거린다.
## SWALLOW 삼킴 (BossSwallow): 뱃속에 들어가 손을 못 쓴다 (안 다침). 두드릴수록 빨리 뱉고, 뱉은 뒤에도 잠깐 안 다침.
## WET 미끄러운 바닥 (SlipField): 친 띠가 젖어 남는다. 느려지지 않고 서려 해도 밀려 나감. 내닫기로 건너거나 나오면 끝. 맞지 않아도 깔린다.
## BLIND 앞이 좁아짐 (Whiteout): 화면 가장자리부터 하얘지고 영웅 둘레만 또렷하다. 바람을 등지면 넓어진다. 맞지 않아도 온다.
## GRASS 독풀 (VenomGrass): 풀 포기가 번져 설 자리가 준다. 서 있으면 조금씩 닳고, 평타·기술로 베면 사라진다. 맞지 않아도 돋는다.
## FLING 튕겨 날림 (BossFling): 대장 반대쪽으로 멀리 날아간다. 날아가는 동안 내달으면 바로 서고 대장이 비틀거린다 (break_reel).
## DRAG 끌고 달림 (BossDragRun): 줄에 걸린 채 달리는 대장에게 끌려간다. 걷기·공격은 되고, 대장 반대로 내달으면 끊기며 대장이 비틀거린다.
## CAGE 방패 우리 (BossCage): 둘레에 방패가 박힌다. 늘 비어 있는 틈으로 나가거나 방패 하나를 쳐서 넘어뜨린다. 나가면 대장이 비틀거린다.
## FUSE 몸에 붙는 심지 (BossFuse): 손발은 그대로. 내닫을 때마다 한 겹 풀려 fuse_loops번이면 떨어지고 대장이 비틀거린다. 다 타면 터져 다친다.
## GRAB 붙잡아 던짐 (BossGrab): 들어 올려 넓은 쪽으로 던진다. 안 다치고, 내닫기 한 번이면 빠져나온다. fling_px·fling_tilt·fling_lift·break_reel도 씀.
## STICKY 끈끈한 꿀 (HoneyPool): 둥글게 번진 자리에서 걸음만 느려진다. 내닫기로 건넌다. 맞지 않아도 깔린다.
enum Kind { TETHER, SWALLOW, WET, BLIND, GRASS, FLING, DRAG, CAGE, FUSE, GRAB, STICKY }

@export var kind: Kind = Kind.TETHER
## 다른 대장과 같이 싸울 때는 쓰지 않는다 (적장 사냥의 대장 둘 칸: 모용희 눈보라 — 화면을 가리는 수는 둘의 예고를 못 읽게 한다, 메인 12-24).
@export var alone_only: bool = false
## 걸려 있는 시간 · WET은 바닥이 남는 시간 (초).
@export var seconds: PackedFloat32Array = PackedFloat32Array([0.9, 1.3, 1.5])
## 공격 띠 길이·폭 (px, 예고·판정·바닥이 함께). 비면 공격 자료 그대로.
@export var length: PackedFloat32Array = PackedFloat32Array()
@export var width: PackedFloat32Array = PackedFloat32Array()
## 지옥에서만 겹치는 정해진 수 하나 (이어치기 대신 들어감). 비면 원래 이어치기. 예고는 이 공격 자료의 windup 그대로 (0.9초 이상).
@export var hell_follow: EnemyAttackData
## 겹치는 수의 바닥 예고는 어려움·지옥에서도 늘 보인다 (메인 12-24 "예고가 안 보이면 디버프가 아니라 억울함", Whiteout.keeps_tell와 같은 까닭).
@export var follow_shown: bool = false
## 풀리기 이만큼(초) 앞서 이어지는 수의 예고를 연다 (0 = 다 풀린 뒤). 지옥 칸만 쓴다.
@export var overlap: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
## 걸린 순간 위 띠 글 (언제 뜨는지는 HintRule) · 크기.
## 제 그림(쇠사슬·혀) 굵기 배율의 바탕 (33, FxWeightData.debuff — 등급 무게를 곱함). 0 = 그대로.
@export var art_k: float = 0.0
@export var word: String = ""
## 걸린 뒤 이만큼(초) 늦게 뜬다 (오이당: 혀가 입까지 가는 것을 글이 덮지 않게). 두드림은 걸린 순간부터 받는다.
@export var word_delay: float = 0.0
@export var word_lead: float = 0.0  ## 0보다 크면 치기 이만큼 앞(초), 예고 때 글을 미리 띄운다: 걸린 뒤가 짧아 읽을 틈이 없는 것 (오이당 튕기기)
@export var word_px: int = 84
@export var word_y: float = 0.2  ## 화면 높이의 몫
@export var win_word: String = ""  ## 제 손으로 풀어낸 순간 그 자리에 갈아 끼우는 글 (12-28 처음 보는 눈 둘 "해냈다는 표시가 없다"). 비면 있던 글만 걷는다
@export_group("계속 끌기 (TETHER)")
## 끌려가는 거리(px, 가만히 있을 때) · 걸린 동안 걷기 배율 (반대로 걸으면 그만큼 덜 끌림) · 끊었을 때 대장이 비틀거리는 시간(초).
@export var pull_px: PackedFloat32Array = PackedFloat32Array([200.0, 340.0, 440.0])
@export var walk_mult: float = 0.5
@export var break_reel: float = 1.2
@export_group("끌고 달림 (DRAG, pull_px = 대장이 달리는 거리 · walk_mult · break_reel도 씀)")
## 줄 길이 · 여기서 더 늘어날 수 있는 길이 (px) · 다 늘어났을 때 대장 빠르기 배.
@export var rope_px: float = 215.0
@export var stretch_px: float = 60.0
@export var strain_slow: float = 0.55
## 늘어난 px마다 더 당기는 빠르기 (1/초) · 대장이 다 빨라지는 시간(초) · 끌리는 몸 기울기(도, 그림만).
@export var reel_in: float = 2.5
@export var ride_rise: float = 0.25
@export var drag_tilt: float = 30.0
## 내닫는 쪽과 대장 반대쪽의 내적이 이 이상이면 끊긴다 (0 = 반대쪽 반원).
@export var break_dot: float = 0.2
@export_group("방패 우리 (CAGE, break_reel도 씀)")
## 우리 반지름 (px) · 방패 수 · 늘 비어 있는 틈 (도) · 방패 하나가 버티는 횟수 · 평타가 방패에 닿는 거리 (px).
@export var cage_px: float = 150.0
@export var shields: PackedFloat32Array = PackedFloat32Array([6.0, 7.0, 7.0])
@export var gap_deg: PackedFloat32Array = PackedFloat32Array([110.0, 85.0, 75.0])
@export var shield_hits: PackedFloat32Array = PackedFloat32Array([2.0, 3.0, 3.0])
@export var shield_reach: float = 210.0
## 예고의 이 몫 안에 · 이 빠르기(px/초)까지로 뒤로 물러나 min_range를 벌린다.
@export var back_part: float = 0.5
@export var back_speed: float = 620.0
@export_group("몸에 붙는 심지 (FUSE, break_reel도 씀)")
## 감긴 겹 수 = 떨쳐 낼 내닫기 수 · 다 탔을 때 다치는 최대 체력 몫.
@export var fuse_loops: int = 2
@export var blast_frac: PackedFloat32Array = PackedFloat32Array([0.1, 0.14, 0.16])
@export_group("붙잡아 던짐 (GRAB)")
## 들고 있는 시간(초, seconds에 든다) · 대장 발에서 손까지 (px) · 들린 높이 (px, 그림만).
@export var grab_time: float = 0.5
@export var grab_hand: Vector2 = Vector2(-108.0, 6.0)
@export var grab_lift: float = 72.0
## 매달려 버둥거리는 각 (도, 그림만).
@export var grab_wriggle: float = 13.0
@export_group("끈끈한 꿀 (STICKY)")
## 다 번진 지름 (px) · 밟은 동안 걷기 배율.
@export var pool_px: PackedFloat32Array = PackedFloat32Array([420.0, 540.0, 580.0])
@export var stick_walk: PackedFloat32Array = PackedFloat32Array([0.55, 0.42, 0.42])
@export_group("삼킴 (SWALLOW)")
## 입까지 끌려 들어가는 시간 · 한 번 두드리면 줄어드는 시간 · 아무리 두드려도 뱃속에 있는 가장 짧은 시간(초).
@export var gulp: float = 0.25
@export var tap_cut: float = 0.1
@export var least: float = 0.4
## 뱉어 날아가는 거리(px)·시간(초) · 뱉은 뒤 안 다치는 시간(초).
@export var spit_px: float = 260.0
@export var spit_time: float = 0.3
@export var spit_safe: float = 0.5
## 떨어진 뒤 미끄러짐 (px, 초) · 날아가는 동안 몸 기울기(도)와 뜨는 높이(px, 그림만).
@export var spit_slide: Vector2 = Vector2(30.0, 0.12)
@export var spit_tilt: float = 20.0
@export var spit_lift: float = 46.0
## 손을 못 쓰게 붙드는 것을 매 틱 이만큼(초)씩 이어 간다: 붙들던 대장이 사라지면 이 뒤에 저절로 풀린다.
@export var lock_keep: float = 0.06
## 대장 발에서 입까지 (px, 그림만 — 영웅은 대장 발밑에 붙들려 있다 거기서 뱉어진다).
@export var mouth: Vector2 = Vector2(0, -60)
## 뱉은 뒤 대장 빈틈 (초, 이어지는 수가 없을 때만).
@export var open_after: float = 1.2
## 이 난이도부터 떨어질 자리에 이 장판을 깐다 (3 = 없음).
@export var spit_patch: GroundPatchData
@export var spit_patch_from: int = 1
@export_group("미끄러운 바닥 (WET)")
## 걷던 빠르기가 다 죽는 데 걸리는 시간(초): 미끄러지는 거리 = 걷기 × 이 값 ÷ 2 (0.32 = 약 60px, 0.53 = 약 100px).
@export var slip: PackedFloat32Array = PackedFloat32Array([0.32, 0.53, 0.53])
## 넓은 바닥이 덮이는 때 (초): 물마루가 띠 끝까지 가는 시간 · 옆으로(얼음은 둥글게) 다 번지는 시간.
@export var sweep_time: float = 0.34
@export var spread_time: float = 0.4
## 넓은 바닥 (WetDeck 물 · IceSheet 얼음): 친 띠에서 양옆으로 이 폭까지 번진다 (px, 0 = 친 띠만). 색은 palette.
@export var spread_width: float = 0.0
## 띠가 아니라 내려찍은 자리(SLAM)에서 둥글게 번진다: 언 바닥 (IceSheet). spread_width = 다 번진 지름.
@export var round_floor: bool = false
@export var palette: FlowPaletteData
## 젖지 않고 남는 자리 수(3까지)와 반지름 (px).
@export var dry_spots: int = 0
@export var dry_radius: float = 90.0

@export_group("튕겨 날림 (FLING)")
## 날아가는 거리 (px, seconds초 동안) · 몸 기울기(도)와 뜨는 높이(px, 그림만).
@export var fling_px: PackedFloat32Array = PackedFloat32Array([420.0, 560.0, 640.0])
@export var fling_tilt: float = 34.0
## 날아가는 빠르기의 꺾임: 1 = 고르게 느려짐. 클수록 맞는 첫 칸에 멀리 떨어지고 끝이 길다. 거리·시간은 그대로.
@export var fling_snap: float = 1.0
## 배가 들이받은 자리에서 몸이 물러나는 초 (처음, 끝) · 닿은 곳에서 바깥으로 터지는 붓 획 수 (0 = 없음).
@export var recoil: Vector2 = Vector2(0.05, 0.5)
@export var burst_strokes: int = 0
@export var fling_lift: float = 84.0
## 맞자마자 떠서 눕는 정도 (그림만, HeroHinder.air_rise: 1 = 날아가는 가운데에서 가장 눕는다, 0.35 = 0.1초에).
@export var fling_rise: float = 1.0
## 예고의 몸 (BossFlingView, 그림만): 누름마다 (걸리는 몫, 깊이 0~1) · 누름 사이에 되오르는 몫 · 치기 직전 꽉 눌린 채 멈추는 시간(초).
@export var press: PackedVector2Array = PackedVector2Array([Vector2(0.44, 0.55), Vector2(0.33, 0.78), Vector2(0.23, 1.0)])
@export var press_up: float = 0.68
@export var press_hold: float = 0.15
## 다 눌렸을 때 · 다 늘어났을 때의 가로·세로 바뀌는 몫 · 들이받으며 나가는 거리(px) · 출렁임이 가라앉는 때(초) · 발밑 먼지가 남는 시간(초).
@export var press_shape: Vector2 = Vector2(0.2, 0.3)
@export var spring_shape: Vector2 = Vector2(0.1, 0.17)
@export var bump_px: float = 74.0
## 배가 영웅에게 닿을 때까지 들이받는 가장 먼 거리(px) · 배 가운데 높이 (몸 그림 가운데 높이의 몫) · 배 부푼 정도 (꽉 눌렸을 때, 치는 순간) · 닿은 곳 김이 남는 초.
@export var bump_max: float = 330.0
@export var belly_high: float = 0.8
@export var belly: Vector2 = Vector2(1.3, 1.9)
@export var steam_time: float = 0.42
@export var spring_time: float = 0.8
@export var dust_time: float = 0.55
@export_group("독풀 (GRASS)")
## 비워 두는 길 수 (첫째는 늘 대장 쪽) · hurt_every초마다 닳는 최대 체력 몫. 번지는 지름은 spread_width.
@export var lanes: PackedFloat32Array = PackedFloat32Array([2.0, 1.0, 1.0])
@export var hurt_frac: PackedFloat32Array = PackedFloat32Array([0.02, 0.03, 0.03])
@export var hurt_every: float = 0.5
## 포기 사이 · 포기 하나가 차지하는 반지름 · 비워 둔 길의 반 폭 (px).
@export var grass_gap: float = 84.0
@export var grass_foot: float = 46.0
@export var lane_half: float = 54.0
## 싹이 돋아 다 자랄 때까지 (초, 안 다침) · 번지는 빠르기 (px/초).
@export var sprout: float = 0.5
@export var spread_speed: float = 900.0
## 베기: 평타 앞 거리(px)와 반 각(도) · 몸 둘레(px) · 기술 둘레(px).
@export var mow_px: float = 170.0
@export var mow_half_deg: float = 74.5
@export var mow_around: float = 62.0
@export var mow_skill: float = 230.0
@export_group("앞이 좁아짐 (BLIND)")
## 영웅 둘레 또렷한 반지름 (px) · 바람을 등졌을 때 더 넓어지는 몫 (px). 색은 palette.
@export var clear_px: PackedFloat32Array = PackedFloat32Array([150.0, 125.0, 115.0])
@export var back_px: float = 170.0
## 다 덮이는 시간(초) · 바람을 등졌다고 보는 문턱 (바라보는 쪽과 바람의 내적) · 또렷한 반지름이 따라가는 빠르기 (1/초).
@export var rise_time: float = 0.45
@export var back_dot: float = 0.35
@export var clear_ease: float = 5.0
@export var open_ease: float = 0.0  ## 넓어질 때의 빠르기 (풀어낸 순간 확 걷히게). 0 = clear_ease. 다 걷힌 넓이는 그대로
## 눈보라에만 (33): 바람 가는 쪽으로 걷힌 바닥 길 (px: 등지지 않았을 때의 길이, 등졌을 때). 0 = 길 없음. 몸에 쌓이는 눈(SnowCling)도 이것이 있을 때만.
@export var lane_px: Vector2 = Vector2.ZERO
## 0보다 크면 바람 대신 내닫기로 헤친다 (화약 연기): 내달은 뒤 dash_clear_time초 동안 이만큼 넓어진다 (px).
@export var dash_clear_px: float = 0.0
@export var dash_clear_time: float = 0.9
## 화약 터짐: 이 그림이 대장에게서 겨눈 쪽 burst_px 앞에 burst_r 크기로 터지고, 연기가 거기서 화면 끝까지 퍼진다 (없으면 화면 가장자리부터).
@export var burst: FlowBurstData
@export var burst_px: float = 80.0
@export var burst_r: float = 150.0
## 연기를 그리는 해상도 몫 (1 = 온 해상도, 0.5 = 반: 작은 화면에 그려 늘린다, 폰에서 무거울 때).
@export_range(0.25, 1.0) var smoke_res: float = 1.0


static func at(a: PackedFloat32Array, mode: int) -> float:
	return a[clampi(mode, 0, a.size() - 1)] if a.size() > 0 else 0.0
