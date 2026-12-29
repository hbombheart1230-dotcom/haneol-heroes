class_name BasicAttackData
extends Resource
## 자동 기본 공격 수치 (근접 부채꼴 + 원거리 투사체).

@export_group("평타 종류")
## 영웅 역할 (사용자: "근접은 근접만 원거리는 세종만", 사임당은 중거리): 근접 평타를 쓰는지, 원거리 평타를 쓰는지.
## 근접만이면 사거리 밖 적에게는 자동으로 아무것도 안 한다 (다가가야 한다). 원거리만이면 붙은 적에게도 쏜다.
@export var use_melee: bool = true
@export var use_ranged: bool = true
@export_group("근접")
@export var melee_interval: float = 0.55
@export var melee_range: float = 110.0
@export var melee_arc_degrees: float = 140.0
@export var melee_damage: int = 12
## 붙은 적 (37, 사용자 "안쪽이 안 맞아"): 영웅 몸 + 적 몸 + close_gap(px) 안의 적은 타별 부채꼴이 좁아도 앞쪽 close_arc도 안이면 맞는다.
## 몸이 가까우면 부채꼴 끝이 몇십 px뿐이라 겹쳐 선 적도 가운데 점이 밖이면 빠졌다. 음수면 끔.
@export var close_gap: float = -1.0
@export var close_arc: float = 110.0
## 살짝 벌어진 앞쪽 적: 몸 사이가 이 거리(px) 안이고 near_arc 안이면 맞는다. close와 둘 중 하나면 된다. 0 = 없음.
@export var near_gap := 0.0
@export var near_arc := 0.0
## 겨눈 적은 내딛는 동안 옆으로 비껴도 맞는다: 몸 사이가 aimed_gap(px) 안이고 앞쪽 aimed_arc도 안. 음수면 끔.
@export var aimed_gap: float = -1.0
@export var aimed_arc: float = 180.0
## 근접 베기 그림 색 (CombatFeelData.crescent_art에 곱함).
@export var swing_color: Color = Color(0.55, 0.85, 1.0, 0.9)
## 근접 적중 시 적을 밀어내는 힘 (피격 반응).
@export var melee_knockback: float = 140.0
## 근접 적중 시 플레이어가 반대로 살짝 밀리는 거리(px). 칼이 닿은 반동 (Hollow Knight식).
@export var melee_recoil: float = 0.0
## 휘두르기 시작부터 피해까지(초): 칼이 닿는 프레임에 맞는다 (W2). 0이면 바로, 음수면 시트의
## 맞닿는 프레임 ÷ fps를 CombatFeelData.melee_delay_min~max로.
@export var melee_delay: float = 0.0
## 근접 우선 (A1): 근접 사거리 × engage_mult 안에 적이 있으면 원거리를 참고 붙기를 기다린다.
## 1이면 끔 (원거리 영웅). 그래도 engage_hold_max초 넘게 근접이 안 나가면 쏜다 (거리 두는 궁수 등).
@export var engage_mult: float = 1.0
@export var engage_hold_max: float = 0.5
## 평타 연계 (B4): chain_window초 안에 이어진 근접 chain_len번째가 강타 (0이면 끔).
## 강타: 피해·넉백 배율, 잡몹 넘어짐. 시트에 attack2·attack3가 있으면 그 동작으로.
@export var chain_len: int = 3
## 연계 첫 동작 번호 (1 = 1·2·3타). 2면 1타를 건너뛰고 2·3타만 돈다 (광개토 12-15 '3타': 기술이 3번째 탭).
## 타별 배열·그림·강타 번호(chain_len)는 실제 동작 번호 그대로 읽는다.
@export var chain_first_step: int = 1
@export var chain_window: float = 1.2
@export var heavy_damage_mult: float = 1.6
@export var heavy_knockback_mult: float = 2.0
## 0보다 크면 3타 강타는 넉백 대신 이만큼(px) 크게 날린다 (사임당 중거리 3타 원 붓질). 0이면 넉백·넘어짐.
@export var heavy_launch_px: float = 0.0
## 띄워서 패기 (AirJuggle, 12-16 광개토): 강타 아닌 타가 공중 잡몹을 다시 띄움, 강타가 공중 잡몹을 바닥으로 내리꽂음.
@export var air_relift: bool = false
@export var air_slam: bool = false
## 0보다 크면 3타 강타가 맞힌 순간 영웅 자리에 먹 웅덩이 (반경 heavy_pool_radius, 이 초 동안 느려짐 heavy_pool_slow배, 피해 없음).
## 사용자 2026-12-04 v3 사임당 '시간·영역 — 그려 두면 알아서 쓸린다'. 피해 숫자는 그대로.
@export var heavy_pool_time: float = 0.0
@export var heavy_pool_radius: float = 150.0
@export var heavy_pool_slow: float = 0.7
@export var heavy_pool_color: Color = Color(0.25, 0.2, 0.32, 1)
## 타별 넉백 배율 (1타부터, 3타 강타는 heavy_knockback_mult와 곱). 1·2타를 "툭 밀리고 멈춤"으로 (약 35px).
@export var step_knockback_mults: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0])
## 타별로 칼이 지나가는 쪽 (HitBlow: 1 = 치는 쪽에서 왼쪽 → 오른쪽, -1 = 반대, 0 = 곧게, 2 = 내려침). 맞은 적장의 몸이 그쪽으로 넘어간다.
## 3D 동작에서 칼 든 손이 가는 쪽을 잰 값 (tools/live3d/sweep_side_probe.gd, 12-23).
@export var step_blows: PackedInt32Array = PackedInt32Array()

@export_group("연타 흐름 (타별, 1타부터)")
## 손 평타(탭) 간격 배율: 이 타를 치기 전 최소 간격 = 평타 간격 × 값 (빠름·빠름·묵직). 비면 kit.tap_min_gap_mult.
@export var step_gap_mults: PackedFloat32Array = PackedFloat32Array([0.55, 0.6, 1.0])
## 앞 타가 맞닿은 뒤 이만큼(초) 지나면 다음 탭이 그 동작의 회복을 끊고 들어간다 (캔슬 구간).
@export var cancel_after: float = 0.06
## 손 평타를 휘두르는 동안 이동 속도 배율과 시간(초) (하데스 SwordSelfSlowFire: 12프레임 동안 35%). 움직이며 쳐도
## 휘두르는 동작이 보이고 발이 미끄러지지 않게 (M1). 대시는 언제든 휘두름을 끊고 나간다.
@export var swing_move_mult: float = 0.35
@export var swing_slow_time: float = 0.2
## 타별 모으기(초): 휘두르기 전 첫 칸에서 잠깐 멈춘다 (3타 앞).
@export var step_windup_pause: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.08])
## 타별 판정 모양: 부채꼴 각도·사거리 배율 (3타 = 좁고 길게).
@export var step_arc_mults: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 0.6])
@export var step_range_mults: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.2])
## 타별 궤적 방향 (1 = 그대로, -1 = 뒤집어 반대쪽에서 베기).
@export var step_trail_flip: PackedFloat32Array = PackedFloat32Array([1.0, -1.0, 1.0])
## 타별 전진(px, 손 평타만). 앞 적 몸 안으로는 들어가지 않고, 적 예고가 영웅을 덮고 있으면 생략.
@export var step_in_px: PackedFloat32Array = PackedFloat32Array([10.0, 14.0, 26.0])
@export var step_in_max: float = 30.0
@export var step_in_time: float = 0.1
## 끄면 전진 없음.
@export var step_in_enabled: bool = true
## 마무리(4타) 전진(px, 0 = 없음). 대상 쪽, 같은 제한 (사용자 2026-11-25 "근접 연타에 실제 전진").
@export var finisher_step_in_px: float = 0.0
## 대상이 없을 때 전진 배율 (바라보는 쪽으로 조금만).
@export var step_in_no_target_mult: float = 1.0
## 이동 막대가 치는 쪽과 이 내적보다 반대면 전진하지 않는다 (-2 = 끔).
@export var step_in_against_input: float = -2.0
## 타별 내딛는 그림 (px): 휘두를 때 영웅 그림이 치는 쪽으로 나갔다 돌아온다 (판정·위치는 그대로, 자동 평타에도).
@export var lunge_px: PackedFloat32Array = PackedFloat32Array([14.0, 18.0, 30.0])
## 나가는 시간·돌아오는 시간 (초).
@export var lunge_out: float = 0.07
@export var lunge_back: float = 0.2
## 원거리 연타 (세종): 타별 탄 수·퍼짐(도)·글자 크기 배율. 시트에 throw2·throw3가 있으면 그 동작.
@export var ranged_step_count: PackedFloat32Array = PackedFloat32Array([1.0, 2.0, 1.0])
@export var ranged_step_spread: float = 10.0
@export var ranged_step_scale: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.5])
## 무기 타격음 (B9): 근접이 맞을 때 겹치는 소리, 강타에 더 겹치는 소리 (사운드 뱅크 이름, 비면 없음).
@export var melee_hit_sfx: StringName = &""
@export var heavy_hit_sfx: StringName = &""

@export_group("원거리")
@export var ranged_interval: float = 0.8
@export var ranged_range: float = 480.0
## 손 평타(탭)가 사거리 안에 적이 없을 때 겨눌 먼 적까지(px, 0이면 끔 = 바라보는 쪽으로 헛쏨). 원거리 영웅이 물러나며
## 탭하면 걷던 쪽(적 반대)으로 쏘던 것 (시험판 5, 세종). 화면 안 적 쪽으로 쏜다 — 닿지 않아도 방향은 적 쪽.
@export var manual_aim_far: float = 0.0
## 화면 안 적만 겨눔 (AimView): 보이는 화면 + 이 여백(px) 밖 적은 평타가 고르지 않는다. -1 = 끔 (세종 12-16).
@export var aim_on_screen_margin: float = -1.0
## 끝까지 붙잡는 던지는 영웅(aim_keep 2)의 먼 평타 (세종 33, 사용자 12-28 "세로 끝까지", "안보여도 쳐 그냥 감으로"). 0 = 끔.
## 차례: ① ranged_range 안의 보이는 적 (앞쪽 먼저, 예전 그대로) → ② aim_reach_seen 안의 보이는 적 가운데 가까운 것 →
## ③ 화면 밖이라도 aim_reach 안의 가까운 적 (AimView.fights: 싸우러 오는 적만). 넷째 기술·동료·대장 창은 ranged_range를 그대로 쓴다.
@export var aim_reach: float = 0.0
@export var aim_reach_seen: float = 0.0
## 앞쪽 우선 겨누기 (시험판 6 세종 "뒤로 쏘기", 사용자 안 2): 거리에 각도 벌점을 곱해 가장 낮은 적을 겨눈다.
## 점수 = 거리 × (1 + 이 값 × (1 − cos θ) / 2), θ = 걷는 쪽(서 있으면 몸 방향)과 적 사이 각. 바로 뒤 적은 거리 × (1 + 이 값).
## 0이면 끔 = 예전처럼 가장 가까운 적 (다른 영웅 그대로). 사거리 판정은 실제 거리.
@export var aim_back_penalty: float = 0.0
## 겨눈 적 붙잡기 (AimKeep, 숫자는 data/feel/aim_keep.tres): 0 없음, 1 칼 닿는 곳에서만, 2 끝까지 (빈 곳엔 넷째 기술도 아낌).
@export_enum("없음", "칼 닿는 곳만", "끝까지") var aim_keep: int = 0
## 던지는 순간 몸을 탄 쪽으로 돌려 두는 시간(초, 0이면 끔 = 몸은 걷는 쪽). 사용자 안 1 (Hades처럼 쏘는 쪽을 본다).
@export var throw_face_time: float = 0.0
## 그동안 걷기 속도 배율 (1 = 그대로).
@export var throw_move_mult: float = 1.0
## 손을 떠나는 순간 겨눈 적이 throw_backstep_range 안이면 그 반대쪽으로 이만큼(px) 한 걸음 (반동 Player.apply_recoil, 0이면 끔).
## 세종 '물러서며 던지기' 비교 스위치 (손맛 연구 A 12-07, 범위 축: 거리를 손으로 지킴).
@export var throw_backstep: float = 0.0
@export var throw_backstep_range: float = 150.0
@export_group("적 보기 (모든 영웅, FaceTarget)")
## 근접 한 타마다 몸을 휘두르는 쪽(겨눈 적)으로 두는 시간 (초, 0이면 끔 = 몸은 걷는 쪽). 2026-12-02 사용자 "세종처럼 몹을 보게".
@export var strike_face_time: float = 0.0
## 기술을 쓴 뒤 몸을 겨눈 쪽(모으기)·가장 가까운 적 쪽으로 두는 시간 (초, 0이면 끔).
@export var skill_face_time: float = 0.0
## 기술 뒤 몸을 돌릴 적을 찾는 거리 (px).
@export var face_range: float = 420.0
## 그림이 돌아가는 빠르기 (도/초, 0이면 바로). 걷는 쪽과 치는 쪽이 다를 때 홱홱 돌지 않게. 내닫기 중엔 바로.
@export var face_turn_speed: float = 0.0
## 걷는 중에도 던지는 동작을 그린다 (끄면 예전처럼 서 있을 때만).
@export var throw_while_moving: bool = false
@export var ranged_damage: int = 10
@export var ranged_speed: float = 700.0
@export var ranged_lifetime: float = 0.8
## 참이면 ranged_lifetime 뒤에도 화면 안이면 화면 끝까지 난다 (시뮬·시험처럼 카메라가 없으면 예전 그대로).
@export var ranged_to_edge: bool = true
## 원거리 적중 시 넉백 (근접의 절반 정도).
@export var ranged_knockback: float = 0.0
## 원거리 탄 번짐 (세종, 사용자 시험판 12 "기본 공격에 스플레시"): 맞은 적 둘레 이 반경(px, 적 중심까지) 안 다른 적에게
## 탄 피해 × ranged_splash_mult. 0이면 없음. 성장은 반경으로 (강화 패 "번지는 글자"). 그림은 ranged_splash_vfx (붓 별빛).
@export var ranged_splash_radius: float = 0.0
@export var ranged_splash_mult: float = 0.5
@export var ranged_splash_vfx: SkillVfxData
## 0보다 크면 둘레 전부 대신 갈래 (SplashFork, 사용자 14.1 "쪼개져서 한 명씩 더 때린다던가"): 반경 안 가까운 적 이만큼에게
## 붓 획이 사슬처럼 차례로 (ranged_splash_fork_gap초씩) 튄다. 획 굵기·보이는 시간·색, 닿은 자리 별빛 반경, 글자 소리.
@export var ranged_splash_forks: int = 0
## 갈래가 있을 때 0보다 크면: 맞은 적 둘레 이 반경(px) 안은 전부 번짐 (14 방식), 그 밖 ranged_splash_radius 안 가까운 적에게 갈래
## (사용자 2026-12-04 v3 세종 '범위 — 멀리서 한꺼번에 쓸어냄'). 0이면 갈래만.
@export var ranged_splash_ring: float = 0.0
@export var ranged_splash_fork_gap: float = 0.07
@export var ranged_splash_fork_width: float = 9.0
@export var ranged_splash_fork_time: float = 0.2
@export var ranged_splash_fork_color: Color = Color(1, 0.88, 0.5, 0.95)
@export var ranged_splash_fork_mark: float = 34.0
## 강화 패로 늘어난 갈래(이 수를 넘는 것)만 또렷하게: 같은 획 밑에 먹 획을 more_width배로 깔고, 닿은 자리 별빛은 more_mark배 (메인 12-28 "패를 고른 보람"). 0이면 끔.
@export var ranged_splash_fork_base: int = 0
@export var ranged_splash_fork_more_width: float = 1.5
@export var ranged_splash_fork_more_mark: float = 1.4
@export var ranged_splash_fork_ink: Color = Color(0.08, 0.06, 0.05, 0.95)  # 글자 테두리와 같은 먹 (glyph_rim)
@export var ranged_splash_fork_sfx: StringName = &""
## 비어 있지 않으면 원거리 투사체를 이 글자들로 차례로 그린다 (세종 문자탄).
@export var ranged_glyphs: String = ""

@export_group("원거리 탄 그림")
## 영웅마다 다른 탄 그림 (오른쪽 = 날아가는 방향, assets/vfx/proj_*.png). 비면 먹 획.
@export var proj_art: Texture2D
## 탄 그림 길이·두께(px), 글자 탄 글자 크기(px).
@export var proj_size: Vector2 = Vector2(96, 36)
@export var glyph_px: int = 40
## 뒤 자취 자취 색과 길이(px).
@export var proj_trail_color: Color = Color(0.3, 0.55, 0.9, 0.6)
@export var proj_trail_len: float = 60.0
## 던지는 동작: 쏘기 시작 후 손을 떠나기까지(초)와 손 위치 (앞으로 x px, 위로 y px).
## 음수면 시트의 던지는 동작 맞닿는 프레임 ÷ fps를 CombatFeelData.release_delay_min~max로 (근접 melee_delay와 같은 방식).
@export var release_delay: float = 0.0
## 던질 때 재생할 동작 (시트 이름). 비우면 동작 없이 손에서 나간다.
@export var ranged_anim: StringName = &"attack"
## 던지는 동작을 보여 주는 시간(초). 동작 길이(프레임 수 ÷ fps)에 맞춘다.
@export var ranged_anim_time: float = 0.35
@export var release_offset: Vector2 = Vector2.ZERO
## 내려치기 직전 끌어당기기 (MeleePullData, 없으면 끔 — 광개토 3타).
@export var melee_pull: MeleePullData
