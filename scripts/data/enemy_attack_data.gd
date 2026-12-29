class_name EnemyAttackData
extends Resource
## 적의 예고 공격 수치.
##   SLAM  : 예고 원(플레이어 위치 고정) → 내려찍기
##   SHOOT : 조준선(플레이어 방향 고정) → 화살 발사 (원거리)
##   SHOCKWAVE : 자기 주변 원 → 충격파
##   CONE  : 플레이어 방향 부채꼴 → 베기
##   CHARGE: 플레이어 방향 직사각형 → 그 끝까지 돌진
##   PULL  : 플레이어 방향 직사각형 → 맞으면 적 쪽으로 끌어당김 (개구리 혀)
##   THRUST: 플레이어 방향 좁고 긴 직사각형 → 제자리 찌르기 (창, 타격감 2차 E3)

enum Kind { SLAM, SHOOT, SHOCKWAVE, CONE, CHARGE, PULL, THRUST }

@export var kind: Kind = Kind.SLAM
## 예고·공격 중 보여 줄 스프라이트 동작 (시트에 없으면 "attack"). 보스 패턴마다 다르게.
@export var anim: StringName = &"attack"
## 치는 순간에 보일 칸 (구운 그림만, -1 = 시트의 맞닿는 칸). 무기·앞발이 앞으로 나온 칸이 여섯 방향 넘게 같은 근접 졸병만 적는다.
## 시트 값은 탄이 나가는 자리·3D 몸이 함께 써서 두었다. 그림만 — 예고·판정 시간 그대로.
@export var strike_cell: int = -1
## 가장 크게 젖힌 칸 (구운 그림만, -1 = 칸을 고르게 나눔): 예고 동안 여기까지 빨리 가서 머물다, 치기 바로 앞에 strike_cell로 빠르게 넘어간다 (GruntSwing).
@export var peak_cell: int = -1
## 실시간 3D 적이면 이 동작 (data/live3d/<적>.tres의 clips 키). 비거나 없으면 anim. 그림만 (판정·시간은 anim·시트 그대로).
@export var live_anim: StringName = &""

## 플레이어가 이 거리(px) 안에 오면 공격을 시작한다.
@export var trigger_range: float = 130.0
## 예고 시간(초). 이 동안 바닥에 붉은 원이 차오른다.
@export var windup: float = 0.6
## 타격 원 반지름(px). 부채꼴(CONE)은 길이로 쓴다.
@export var radius: float = 80.0
## 충격파(SHOCKWAVE) 고리: 0보다 크면 제 둘레 이 반지름(px) 안은 안전 (속 빈 고리 예고, TelegraphRing). 0 = 꽉 찬 원 (예전 그대로).
@export var ring_inner: float = 0.0
## 부채꼴 각도(도).
@export var angle_degrees: float = 100.0
## 돌진(CHARGE) 직사각형 길이·폭(px).
@export var length: float = 420.0
@export var width: float = 100.0
## 줄 시작을 몸 뒤로 얼마나(px) 물리나. 음수 = 폭의 반 (지금까지). 폭이 길이보다 넓은 '가로로 쓰는 띠'(12-24)는 몸 뒤가 맞지 않게 작게.
@export var band_back: float = -1.0
## 비스듬한 띠 (29, 찌르기 꼴): 0이 아니면 띠가 몸 앞 band_ahead(px) 자리를 비스듬히 가로지른다. 0에 가까우면 가로, 90이면 겨눈 줄과 나란히 —
## (죽림공 낫 2연: 음수라 몸 옆에서 앞으로 나간다). length = 띠 길이, width = 폭.
@export var band_tilt_deg: float = 0.0
@export var band_ahead: float = 110.0
@export var band_enters: bool = false  ## 비스듬한 띠라도 다시 다가들 때(BossReentry) 고를 수 있다 (죽림공 낫 2연: 멀리 앞까지 베며 붙는다)
## 비스듬한 띠를 나란한 줄 몇으로 가르나 (33 묵포공 발톱 셋)와 줄 사이 틈(px). 틈은 맞지 않는다 — 예고·판정·그림이 모두 strips()를 쓴다. width = 바깥 줄 끝에서 끝까지.
@export var band_lines: int = 1
@export var line_gap: float = 0.0
## 물러나며 베기 (33): 영웅이 띠 안쪽 끝보다 가까이 붙어 있으면 예고 동안 이만큼(px)까지 뒤로 물러서며 친다. 예고는 처음부터 물러설 자리에서 뜬다
## (뒤가 막혀 못 물러나도 맞는 자리는 예고 그대로). 붙어 서면 늘 안 맞는 자리가 없게. 0 = 제자리.
@export var band_give: float = 0.0
@export var give_in: float = 24.0  ## 띠 안쪽 끝에서 영웅까지 이만큼(px)은 안에 들게
## 따라 겨눔 (AttackTrackData, 12-24): 겨눔이 끝 lock초까지 영웅을 따라간다. 비면 예고 첫 틱에 굳는다.
@export var track: AttackTrackData
## 동시 예고 수 제한을 받지 않음 (보스).
@export var bypass_cap: bool = false
@export var damage: int = 20
## 타격 후 다음 공격까지(초).
@export var cooldown: float = 2.5
## 타격 후 경직(초). 이 동안 움직이지 않는다.
@export var recovery: float = 0.3
## 늦게 치기 (초): 예고가 다 찬 뒤 이만큼 숨을 고르고 친다 (EnemyAttack.late_hold, 이어치기 다음 타·사격은 없음).
## 지금은 보스 틀 우두머리만 읽는다 (BossFrameRead.late — 큰 수 속임, 12-09 적장 위협). 0 = 바로.
@export var late_hold: float = 0.0
## 보스 틀 우두머리만 (BossFrame.hit_damage): 0보다 크면 피해 = 영웅 최대 체력 × 이 값 (데이터 피해보다 약해지지 않음).
## 큰 쓸기 몰아치기 다음 타·욕심 벌 털기처럼 '작은 수/큰 수' 문턱과 따로 정한 몫 (12-10 적장 이빨). 0 = 끔.
@export var frame_hp_frac: float = 0.0
## 보스 틀 기세 (BossMomentum.big): 켜면 피해 문턱·frame_hp_frac와 무관하게 '큰 수' — 아슬하게 피하면 기세 한 칸 (12-13 와키 3연 베기 셋째).
@export var momentum_big: bool = false
## 고르기(BossPatternPicker.fresh): 이 공격을 쓴 뒤 이만큼(초) 지나야 다시 고른다. 0 = 제한 없음 (12-13 와키 군기 꽂기).
@export var reuse_after: float = 0.0
## 난이도 단계별 reuse_after (보통·어려움·지옥). 비면 reuse_after 그대로 (BossLevels, 12-28 오시와케 칼 되풀이).
@export var reuse_by_level: PackedFloat32Array = PackedFloat32Array()
## 고르는 목록에 이 난이도 단계까지만 든다 (0 = 보통만, -1 = 늘). 이어치기로 붙은 것은 그대로 (BossLevels).
@export var pick_max_level: int = -1
## 고르기·필살 시작에서 보는 종류 (Kind 번호, BossPatternPicker.kind_of). -1 = kind 그대로. 부채꼴을 띠·앞발 자리로 바꾼 칼질(12-24)은 3:
## 이어치기 끝이 내려치기면 필살 첫 수와 같은 종류로 세어 필살·절정이 계속 밀리던 것 (오이당, test_frenzy_climax_once).
@export var pick_kind: int = -1
## 무리 큰 수 (K3, 중장·정예 설계 12-13): 켜면(또는 뽑기 기술이면) 같은 무리 안 다른 큰 수가 예고 중일 때 시작하지 않는다 (BossStaging).
@export var group_big: bool = false

@export_group("고르기 조건 (보스)")
## 0보다 크면 영웅이 이 거리(px)보다 멀 때만 고른다 (원거리 대응: 뒷걸음질만으로 이기지 못하게, 근접 영웅 판은 그대로).
@export var min_range: float = 0.0
## 타격 순간 예고 자리(target_point)에 이 적을 세운다 (깃발 꽂기). 같은 적이 spawn_cap 이상 있으면 세우지 않는다.
@export var spawn_on_strike: EnemyData
@export var spawn_cap: int = 2

@export_group("이어치기 (보스 조합)")
## 있으면 이 공격 뒤 바로 이어 쓰는 공격 (쓸기 → 돌진). 이어치기는 거리와 상관없이 나간다.
## 이 공격의 cooldown 대신 follow_gap초 뒤 이어치기 예고가 시작된다 (recovery가 더 길면 그 뒤).
@export var follow_up: EnemyAttackData
@export var follow_gap: float = 0.3
## 같은 공격을 일부러 잇는 이어치기 (격노 3연 돌진, 3연사): 다시 겨눈다. 시험의 "이어치기 종류 다름" 규칙에서 뺀다.
@export var chain_repeat: bool = false
## 이어치기를 이 난이도 단계(0 보통·1 어려움·2 지옥)부터만 (0 = 늘). 아래 단계에선 BossLevels가 사본에서 이어치기를 떼고
## 회복을 solo_recovery 이상으로 (규칙 build/plan/boss_difficulty_tools_12-04.md: 이어치기는 어려움 수단, 보통은 두 공격 사이 틈 — 노량 시마즈 12-05).
@export var follow_min_level: int = 0
@export var solo_recovery: float = 1.0
## 켜면 이 고리를 지난 사슬이 끝나면 묶음 처음(patterns[0], 없으면 처음 공격)으로 돌아간다. 패턴이 하나뿐인 사슬은
## 끝 고리에 머물러 그 고리만 되풀이하기 때문 (1장 3연발 대장: 첫 묶음 뒤 셋째 발 0.55초만). 뒤에 고리가 덧붙어도(StageKnobs) 사슬 끝에서 돈다.
@export var chain_restart: bool = false
## 켜면 예고 자리가 영웅이 아니라 제 발밑 (노량 무쇠 무사 '소용돌이 밟기', EnemyActions.on_windup이 예고 시작 때 옮긴다).
@export var strike_at_self: bool = false
## 1보다 작으면 예고 자리를 제 자리→영웅 사이 이 비율 자리로 (신라 궁수 장 나무 방패: 0.45 = 둘 사이). on_windup이 옮긴다.
@export var aim_frac: float = 1.0
## 1보다 작으면 이 공격이 칠 때 제 오라(aura) 안 아군의 남은 기절을 이 배율로 (요동 뿔나팔수 '깨우기', 피해 없음).
@export var wake_stun_mult: float = 1.0
## 0보다 크면 칠 때 제 자리에서 영웅 쪽 이만큼(px)에 먹비 장막(RainCurtain: 반경 curtain_radius, curtain_life초)을 친다 (묵포도도 비 개구리).
@export var curtain_px: float = 0.0
@export var curtain_radius: float = 140.0
@export var curtain_life: float = 4.0
## 켜면 예고 자리를 영웅 뒤 벽 쪽(MidCues.WALL_DIR × wall_land_px)으로 (초충도2 창 개구리 뛰어들기).
@export var land_behind: bool = false
## 켜면 이 공격이 맞았을 때는 이어치기를 하지 않는다 (피하거나 빗나갔을 때만 둘째 타가 피한 자리를 다시 겨눔 — 어려움 읽는 수 '이어 치기',
## BossLevels가 AttackLevelData.follow_by_level로 켬. 원본 .tres에는 쓰지 않는다).
@export var follow_if_evaded: bool = false
## 공정한 이어치기 타 (12-24): 보통에서 내닫기 읽기(BossFrameRead)가 예고를 줄이지 않는다 — 첫 타에 내닫아도 둘째부터 걸어서 나간다 (0.45초로 줄던 것).
## 사슬의 끝이면 적힌 회복이 그대로 빈틈이다 (틈·빠르기 배율을 안 받음). 광폭 몰아치기는 예전대로 줄인다.
@export var fair_link: bool = false
## 광폭 뒤 예고 바닥 (초, 난이도별 보통·어려움·지옥, 12-28): 광폭 빠르기(BossSpeedData.windup_mult)와 내닫기 읽기가 이 밑으로는 못 줄인다.
## 본디 예고보다 늘이지는 않는다. 빈 칸·0이면 틀 바닥(read_min_windup·chain_min_tell)만. 어느 대장이든 쓸 수 있다.
@export var frenzy_tell_by_level: PackedFloat32Array = PackedFloat32Array()


## 내닫기 읽기(BossFrameRead)가 줄이는 예고의 바닥 (초, 난이도별, 12-28 오시와케 칼 이어치기 어려움 0.65). 본디 예고보다 늘이지 않는다. 빈 칸·0이면 틀 바닥만.
@export var read_tell_by_level: PackedFloat32Array = PackedFloat32Array()


func read_tell(level: int) -> float:
	return read_tell_by_level[level] if level >= 0 and level < read_tell_by_level.size() else 0.0


## 이 난이도의 광폭 뒤 예고 바닥 (정하지 않았으면 0).
func frenzy_tell(level: int) -> float:
	return frenzy_tell_by_level[level] if level >= 0 and level < frenzy_tell_by_level.size() else 0.0


## 켜면 바닥 예고를 어느 난이도든 처음부터 보인다 (TellShowData.keeps_floor): 짧아서 늘 보이던 이어치기의 예고를 늘려도 표시가 사라지지 않게 (12-28).
@export var floor_shown: bool = false
## 광폭 뒤 예고 바닥이 붙들기 전의 예고 (초, 사본의 표시): 짧아서 바닥 예고가 늘 보이던 타는 늘어난 뒤에도 보인다.
const TELL_RAW := &"tell_raw"


## 이 사본의 예고를 광폭 뒤 바닥까지 되돌린다 (본디 예고 from보다 늘이지 않음).
func hold_tell(from: float, level: int) -> void:
	var held := maxf(windup, minf(from, frenzy_tell(level)))
	if held > windup:
		set_meta(TELL_RAW, windup)
		windup = held


## 배율을 안 받는 빈틈인가 (공정한 사슬의 끝).
func keeps_opening() -> bool:
	return fair_link and follow_up == null


## 켜면 이 공격이 맞았을 때만 이어치기를 한다 (피하거나 빗나가면 사슬 끝 — 와키 갈고리 당기기 → 갈고리 끝 베기, 12-14).
## 빗나간 뒤 때릴 틈은 miss_recovery로 따로 둔다.
@export var follow_if_hit: bool = false
## 우두머리 카운터 신호 (BossCounter): 켜면 예고 시작 때 금빛 창이 열려 그 안에 맞은 반격이 무력화를 크게 깎는다.
@export var counter_cue: bool = false
## 받아치기 자세 (HitCounter, 12-13 공용): 이 공격 예고(자세) 중 영웅에게 맞으면 곧장 이 반격으로 넘어간다 (반격 자기 예고로 다시 시작).
## 안 맞으면 아무 일 없음. 비면 끔. 반격은 이어치기처럼 같은 공격 연속 문 밖 (AttackSwap.counter).
@export var on_hit_counter: EnemyAttackData

@export_group("소리·이펙트 (타격감 2차 E1)")
## 예고 시작·타격(발사) 순간 소리 (SoundBank 종류). 비우면 EnemyAIData.attack_sfx의 종류별 기본값.
@export var windup_sfx: StringName = &""
@export var strike_sfx: StringName = &""
## 쇠사슬·밧줄로 묶거나 낚는 공격: 걸릴 때·풀릴 때 쇠사슬 소리 (SoundSlots.BIND·UNBIND). 덩굴·혀·낫·갈고리 창은 끔 = 예전 둔탁한 소리.
@export var bind_sound: bool = false
## 내려찍기(SLAM)를 하늘에서 떨어지는 쇳덩이 추로 보인다 (SlamWeight, 시험판 12 "보스 무게추"). 비면 예전처럼 원 + 낙관.
@export var drop_weight: SlamWeightData
## 발사 순간 무기 끝에서 터지는 이펙트 (조총 불꽃·연기). 비우면 없음.
@export var fire_vfx: SkillVfxData
## 쏜 자리에 남는 흰 화약 연기 (조총, 비우면 없음). 일제 사격이면 횡대 앞에 연기 줄이 핀다.
@export var smoke_vfx: SkillVfxData
## 지휘관 공격 이펙트 (겉모습만): 예고 꾸밈·휘두름 자취·맞닿음 터짐. 비우면 적의 군대 벌(EnemyData.attack_fx)의 같은 꼴 칸.
@export var windup_vfx: SkillVfxData
@export var strike_vfx: SkillVfxData
@export var impact_vfx: SkillVfxData
## 공용 기술 서랍 번호 (예 &"칼1", MoveVfxTable): 있으면 제 칸이 빈 칸에 그 기술 그림 (군대 색으로 물들임), 군대 벌 꼴 칸보다 먼저.
## 겉모습만 (판정·예고는 그대로). 서랍 뜻은 노트 shared_move_library_12-13.md 표 1.
@export var move_tag: StringName = &""
## 대장 기술 이름 (예고 시작에 대장 머리 위 붓글씨, BossMoveName). 비우면 안 띄움. 화면 글은 한국어 (영어판은 Loc).
@export var move_name: String = ""
## 부채꼴 원소 획이 쓸리는 쪽 (와키 부채 12-22: 휘두르는 손과 같은 쪽): 1 = 적의 왼쪽 → 오른쪽, -1 = 오른쪽 → 왼쪽, 0 = 번갈아.
## 맞은 영웅이 날아가는 쪽도 이쪽 (HeroBlow, 12-23) — 3D 동작에서 칼 든 손이 가는 쪽으로 정한다 (tools/live3d/sweep_side_probe.gd).
@export_range(-1, 1) var sweep_side: int = 0
## 이름 크기 등급: 필살은 크게, 간판 기술은 작게 (판마다 처음 몇 번만 크게, MoveNameStyle).
enum MoveRank { NONE, SIGNATURE, PILSAL }
@export var move_rank: MoveRank = MoveRank.NONE
## 탄 겉모습 (비우면 화살 그림). 조총 = data/enemies/look/musket_ball.tres.
@export var shot_look: ShotLookData

@export_group("사격 (SHOOT)")
@export var projectile_speed: float = 520.0
## 예고 획 길이이자 최소로 나는 거리. projectile_to_edge면 그 뒤에도 화면 안인 동안 계속 난다.
@export var projectile_range: float = 650.0
@export var projectile_to_edge: bool = true
## 화살 판정 반지름(px).
@export var projectile_radius: float = 14.0
## 데이터로 정한 여러 발 (우두머리 원거리 견제, build/plan/boss_ranged_12-03.md — 한산 조총 부채 일제 사격): 1보다 크면 늘 이만큼
## 부채꼴로 (가운데가 겨눈 쪽, 이웃 탄 사이 shot_spread도). 성질 부채 화살(FAN_SHOT)보다 먼저 (SmartMoves.shot_dirs).
@export var shot_count: int = 1
@export var shot_spread: float = 12.0

@export_group("군대별 동작")
## 사격 예고 중에도 뒤로 물러나며 쏜다 (비려 기마 궁수, 파르티아식). 물러나는 속도 배율 (0 = 멈춰서 쏨).
@export var kite_while_aiming: float = 0.0
## 쏜 뒤 경직(RECOVER) 동안에도 물러난다 (우두머리 원거리 견제: 쏘고 선 과녁이 되지 않게). 물러나는 속도 배율 (0 = 제자리).
@export var kite_after_shot: float = 0.0
## 일제 사격: 같은 박자(EnemyAIData.volley_interval)에만 조준을 시작해 여럿이 함께 쏜다 (왜군 철포).
@export var volley: bool = false
## 돌진이 빗나가면 이만큼(px) 더 미끄러지고, 경직이 miss_recovery초로 길어진다 (여진 기병).
@export var miss_overshoot: float = 0.0
@export var miss_recovery: float = 0.0
## 돌진 움직임 (우두머리마다 다르게, 사용자 시험판 11 "돌진도 보스마다 특색을 주자, 다 너무 비슷해" — boss_identity_options.md §2):
## 돌진에 걸리는 시간(초, 길수록 미끄러지듯), 맞든 빗나가든 끝에서 더 미끄러지는 거리(px, 벽·장애물 앞에서 멈춤),
## 이어치기 다음 돌진이 앞 돌진 방향에서 영웅 쪽으로 꺾을 수 있는 최대 각도(도, 0 = 제한 없이 다시 겨눔).
@export var charge_time: float = 0.15
@export var slide_px: float = 0.0
@export var chain_turn_max_deg: float = 0.0
@export_group("묶기 (BossBinds, 우두머리 고유)")
## 만주 밀어내기: 밀친 영웅(push_distance)이 벽·장애물에 막혀 덜 밀렸으면 이 초 동안 묶인다 (0 = 끔).
@export var wall_slam_root: float = 0.0
## 경복궁 막아 두기: 돌진이 끝나면 지나간 길 양옆에 이 적(목책)을 한쪽 path_wall_count개씩 세운다 (길 폭 바깥 path_wall_side px),
## path_wall_life초 뒤 사라짐, 그 벽 전체 수 path_wall_cap까지. 예고 동안 그 자리에 path_wall_tell 색 그림자 (먹).
@export var path_walls: EnemyData
@export var path_wall_count: int = 3
@export var path_wall_side: float = 60.0
@export var path_wall_life: float = 3.0
@export var path_wall_cap: int = 8
@export var path_wall_tell: Color = Color(0.06, 0.05, 0.07, 0.5)
## 가리개 (어려움+, boss_difficulty_tools "영웅 읽기"): 돌진이 끝날 때 영웅이 path_wall_screen_min px보다 멀리 있으면 (원거리 영웅)
## 우두머리–영웅 사이(영웅 쪽 path_wall_screen_at 비율)에 가로로 이 수만큼 더 세운다 (똑똑함 단계 difficulty_level마다 — 뽑기와 같은 칸: 보통·어려움·지옥, 끝 값이 그 위).
## 간격 path_wall_screen_gap px (사이로 지나갈 틈은 남김). 전체 수 path_wall_cap 안. 비면 없음.
@export var path_wall_screen_by_level: PackedInt32Array = PackedInt32Array()
@export var path_wall_screen_min: float = 300.0
@export var path_wall_screen_at: float = 0.6
@export var path_wall_screen_gap: float = 95.0
## 초충도 늪: 장판(patch)을 예고 자리 대신 적 입 앞(영웅 쪽)에 깐다 (혀로 끌어온 자리).
@export var patch_at_mouth: bool = false
@export_group("솟기·뛰기 (EnemyLeap)")
## 켜면 (내려치기 SLAM) 예고 동안 몸이 사라지고 먹 그림자가 영웅을 leap_follow_speed(px/초)로 따라가다, 끝 leap_lock초는 멈춘 뒤
## 그 자리에 나타나며 내려친다. 숨은 동안은 맞지 않는다. JUMP = 뛰어오름, BURROW = 땅에 숨음 (그림자 모양만 다름).
## 초충도 개구리 땅굴 솟기·사마귀 굴착·한산 정예 뱃전 뛰어들기가 함께 쓴다 (boss_identity_options.md).
enum LeapStyle { JUMP, BURROW }
@export var leap: bool = false
@export var leap_style: LeapStyle = LeapStyle.JUMP
@export var leap_lock: float = 0.35
@export var leap_follow_speed: float = 380.0
## 그림자 색 (먹, 빨강은 예고 고리에만).
@export var leap_shadow_color: Color = Color(0.05, 0.04, 0.06, 0.55)
## 0보다 크면 그림자가 영웅 대신 영웅 등 뒤 이 거리(px) 자리로 간다 (영웅이 보는 쪽 반대, 매 프레임 다시). 사라질 때·나타날 때
## smoke_vfx를 터뜨린다. 명량 검은 자객 그림자 걸음: 반지름 0(떨어지는 것 없음) 이 동작 + 이어치기 찌르기 (등 뒤 알림이 그 예고를 알림).
@export var leap_behind_px: float = 0.0
## 뛰기(JUMP) 착지 때 이 그림도 터뜨린다 (공용 먼지에 더해, 오이당 진흙 튐 12-14). 비면 공용 먼지만.
@export var leap_land_vfx: SkillVfxData
## 0보다 크면 뛰기 그림자가 높이 떠 있을 때 이 몫 크기에서 내려앉을수록 제 크기로 커진다 (오이당 '크게 뛰는 수' 예고 12-14). 0 = 늘 같은 크기.
@export var leap_shadow_grow: float = 0.0
## PULL: 맞은 플레이어를 적 쪽으로 끌어오는 거리(px)와 시간(초).
@export var pull_distance: float = 0.0
@export var pull_time: float = 0.25
## 맞으면 한동안 거는 디버프 (대장 디버프 기술 12-23, BossDebuff): 있으면 위의 한 번 끌기·밀기·묶기 대신. 비면 없음.
@export var debuff: BossDebuffData
## 맞은 영웅을 이 적에게서 바깥으로 미는 거리(px, 0이면 없음). 시간은 pull_time. 종류와 상관없이 (충격파 밀쳐내기).
@export var push_distance: float = 0.0
## 맞은 영웅을 날리나·띄우나 (HeroKnockData.Knock 번호): 규칙대로(우두머리 큰 한 방, 종류별) / 없음 / 날아감 / 뜸 / 화면 끝 / 내려찍힘(눌려 눕기) / 밀려남(찔려 뒤로).
@export_enum("규칙대로", "없음", "날아감", "뜸", "화면 끝", "내려찍힘", "밀려남") var hero_knock: int = 0
## 큰 한 방이 아닐 때 맞은 영웅의 작은 몸짓 (HeroBlow.Style 번호, 그림만): 규칙대로(종류별) / 쓸기 / 찌르기 / 내려찍기 / 솟구침. 띠 모양이지만 내려베는 칼처럼 종류와 동작이 다를 때.
@export_enum("규칙대로", "쓸기", "찌르기", "내려찍기", "솟구침") var hurt_style: int = 0
## 타격 순간 예고 자리(target_point)에 남는 느리게 장판 (끈끈이 침, GroundPatch). 비면 없음.
@export var patch: GroundPatchData
## 0보다 크면 장판을 한 자리 대신 줄(돌진·찌르기) 길이를 따라 이만큼 나눠 깐다 (시마즈 돌진 뒤 불판자 자국, 12-14). 상한은 patch.cap.
@export var patch_trail: int = 0

@export_group("묶기·여러 자리·세우기 (우두머리 뽑기 기술)")
## 맞은 영웅을 이만큼(초) 묶는다: 걷기만 멈추고 내닫기로 풀린다 (CcGuard 버팀: 버팀 중엔 누구의 묶기도 안 걸림). 0이면 없음.
@export var root_time: float = 0.0
## 묶고 끄는 줄이 쇠가 아니면 그 모습 (37, ChainSnareFx): 밧줄·덩굴. 비면 전장의 쇠사슬 (EliteBrushData.chain). 그림만.
@export var bind_look: ChainLinksData
## 예고와 같은 시각에 다른 자리에서도 터지는 표시 (화약 단지·불배, BossMark). 비면 없음.
@export var marks: BossMarkData
## 적장 꾸러미(CommanderKit)가 큰·작은 공격으로 바꾸지 않는다: 예고·피해를 자료 그대로 (4군 궁수 화살 비 — 안 그러면 최대 체력의 40·55·80%).
@export var kit_keep: bool = false
## 적장 꾸러미(CommanderKit)에서 이 공격의 몫. 빠른 공격 = 이것을 짧은 예고의 작은 공격으로 (자동으로 고르지 않음).
## 제 예고 = 피해는 작은 공격 몫 그대로, 예고·회복은 자료 그대로 (긴 돌진이 0.5초로 줄어 못 읽던 것, 사발로 12-28).
@export_enum("고르는 대로", "빠른 공격", "제 예고") var kit_role: int = 0
## 적장 꾸러미가 '피한 자리 다시'를 안 붙이고 회복도 자료 그대로 둔다: 멀리서 따라붙는 뛰어들기는 피하면 때릴 틈이 온다 (돌격 무사 12-28).
@export var kit_no_read: bool = false
## 적장이 제 돌진이나 피한 자리 이어치기를 친 뒤 이만큼(초)은 이 공격의 예고를 시작하지 않는다 (0 = 끔, CommanderTurn.own_rest): 대마도 낭인 발도 (12-28).
@export var rest_after_rush: float = 0.0
## true면 줄 공격(돌진·찌르기)이어도 우두머리의 빠질 길 막기(BossFeelData.lane_flanks)를 안 깐다 — 좁은 띠 그대로 (12-22 부채 몫 줄이기로 바꾼 띠).
@export var no_lane_flanks: bool = false
## spawn_on_strike를 몇 개 세우나 (방패벽), 그 사이 빈틈(px): 예고 자리에서 보스→영웅 방향에 가로로 나란히.
@export var spawn_count: int = 1
@export var spawn_gap: float = 0.0
## 0보다 크면 줄 대신 예고 자리 둘레 반지름 spawn_gap의 호(도)에 놓는다: 영웅 뒤(보스 반대쪽)가 가운데, 보스 쪽이 빈틈 (기마 에워싸기).
@export var spawn_arc: float = 0.0
## 세울 자리를 예고 자리에서 이 적(세우는 우두머리) 쪽으로 당기는 거리(px): 영웅 발밑에 꽂혀 영웅 그림에 가리지 않게 (와키 군기 12-15). 0 = 예고 자리 그대로.
@export var spawn_toward_px: float = 0.0
## 처음 한 번 뜨는 안내 신호 (FirstTimeTip): 세우기 기술이 진짜 벽일 때만 (올챙이 떼·기마 에워싸기는 비움).
@export var tip_event: StringName = &""

@export_group("우두머리 뽑기 (BossDrawPool)")
## 처음 쓸 때 외치는 이름 (인장 글, 화면 글은 한국어만). 비면 뽑기 기술이 아니다.
@export var draw_name: String = ""
## 금지 짝·제어 수를 가르는 꼴: control, root, pull, push, wall, multi, field.
@export var draw_tags: PackedStringArray = PackedStringArray()

## SHOOT: 이 탄이 맞으면 영웅을 이 배율로 hit_slow_time초 느리게 (1이면 없음, 버팀 CcGuard 따름. 중간 우두머리 성질 '발 묶는 화살').
@export var hit_slow: float = 1.0
@export var hit_slow_time: float = 0.0
## SHOOT: 빗나간 탄이 쏠 때 영웅이 있던 자리에 꽂혀 남는다 (StuckBlade). 이어치기의 marks(Place.STUCK)가 그 자리들에서 터진다.
## 명량 쌍칼 무사 '꽂힌 칼 터뜨리기' — 피한 뒤 제자리 반격에 맞서는 적 (myeongnyang_mid_moves.md).
@export var stick_on_miss: bool = false

## 대장 결정타 (BossCommit, 12-14): 예고 뒤 공격을 빠르고 멀리 + 사슬 끝 둘째 타. 비면 지금 그대로.
@export var commit: StrikeCommitData

## 어려움·지옥판 (간판 기술 키우기, BossLevels가 우두머리 데이터 사본에 입힌다). 비면 모든 난이도 같음.
@export var level_up: AttackLevelData

## 포탄 포물선 그림 (내려치기 예고 끝에 쏜 자리에서 원 가운데로 포탄이 날아옴, ShotLobData·ShotTrailLayer). 비면 없음. 그림만.
@export var lob: ShotLobData

## 친 뒤 빈틈 (거인 발 구르기, 12-17 조사 §6 — GiantOpening): time초 받는 피해 × mult. 비면 없음.
@export var opening: StompOpeningData


## 줄 시작을 몸 뒤로 물리는 px.
func back_px() -> float:
	return width * 0.5 if band_back < 0.0 else band_back


## 가로로 쓰는 띠인가 (찌르기 꼴, 폭 > 길이).
func swept() -> bool:
	return kind == Kind.THRUST and (width > length or band_tilt_deg != 0.0)


## 비스듬한 띠에서 칼이 가는 쪽 (단위 벡터).
func tilt_dir(aim: Vector2) -> Vector2:
	var t := deg_to_rad(band_tilt_deg)
	return HeroBlow.blade_dir(aim, sweep_side if sweep_side != 0 else 1) * cos(t) - aim.normalized() * sin(t)


## 띠의 긴 쪽 (그림용): [시작, 끝, 폭]. 보통 줄은 몸 → 끝, 가로 띠는 칼이 가는 쪽으로.
func long_axis(origin: Vector2, aim: Vector2) -> Array:
	if not swept():
		return [origin, origin + aim * length, width]
	if band_tilt_deg != 0.0:
		var c := origin + aim * band_ahead
		var reach := tilt_dir(aim) * length * 0.5
		return [c - reach, c + reach, width]
	var mid := origin + aim * (length - back_px()) * 0.5
	var half := HeroBlow.blade_dir(aim, sweep_side if sweep_side != 0 else 1) * width * 0.5
	return [mid - half, mid + half, length + back_px()]


## 영웅이 dist만큼 떨어져 있을 때 물러설 거리 (px).
func give_ground(dist: float) -> float:
	if band_give <= 0.0 or band_tilt_deg == 0.0:
		return 0.0
	return clampf(band_ahead - width * 0.5 / cos(deg_to_rad(band_tilt_deg)) + give_in - dist, 0.0, band_give)


## 나란한 줄 하나의 폭.
func line_px() -> float:
	return (width - line_gap * (band_lines - 1)) / maxi(band_lines, 1)


## 맞는 줄들 (예고·그림용): [시작, 끝, 폭]의 목록. 안 가른 띠는 long_axis 하나.
func strips(origin: Vector2, aim: Vector2) -> Array:
	var ax := long_axis(origin, aim)
	if band_lines <= 1 or band_tilt_deg == 0.0:
		return [ax]
	var out := []
	var n := tilt_dir(aim).orthogonal()
	for i in band_lines:
		var off := n * (line_px() + line_gap) * (i - (band_lines - 1) * 0.5)
		out.append([ax[0] + off, ax[1] + off, line_px()])
	return out


## 띠 가운데 줄에서 옆으로 side px인 자리가 맞는 줄 안인가 (틈이면 아님).
func on_line(side: float) -> bool:
	if absf(side) > width * 0.5:
		return false
	return band_lines <= 1 or fposmod(side + width * 0.5, line_px() + line_gap) <= line_px()
