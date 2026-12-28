class_name PilsalAnswerData
extends Resource
## 우두머리마다 제 필살 답 (12-17 사용자 결정: 화면에 보이는 것을 하면 필살이 접히고 그로기, 못 하면 '무조건 맞는다').
## BossFrameData.pilsal_answer에 건다. 필살이 걸리면 (BossBigBeat._arm) 우두머리가 time초 기를 모으는 동안 답 물체를 세우고,
## 다 깨면 필살 접힘 + 그로기, 시간이 지나면 남은 물체가 걷히고 마지막 칼은 피할 수 없다 (BossPilsalAnswer).

enum Kind { NONE, SEALS, FAR, REFLECT, HOOK, BANNERS, COUNTER, LOB, VINE, LURE, LASSO = 20, STILL = 21, TRAP = 22 }
## BREAK 우두머리에게 먹히는 답 → 금빛 '기세를 꺾었다' + 그로기 · BLOCK 영웅만 살리는 답 (숨기) → 먹빛 '막아냈다', 필살 접힘, 그로기 없음 (12-17 '나').

## SEALS 몸 둘레 약점 도장 (모용희 얼음 燕) · FAR 멀리 있는 것 (시마즈 북 신호수)
## · HOOK 사슬 끊기 (구루시마, PilsalHookAnswer): 영웅 곁 갑판에 갈고리가 박혀 사슬(target)이 팽팽 — 쳐서 끊으면 기꺾, 못 끊으면 반드시 맞음
## · BANNERS 군기 (와키, BossFlag): 세울 것 없음 — 이미 꽂힌 군기가 답 물체 (필살을 모으는 동안 다 꺾으면 기꺾)
## · REFLECT 되받아치기 (오시와케 신호 불화살, 12-17): 기 모으는 동안 큰 탄을 영웅에게 쏘고, 내달아 몸으로 받아 (ArrowDeflect) 우두머리를 맞히면 답.
## · VINE 덩굴 그리기 (묵포공, PilsalVineAnswer 12-23): 바닥의 흐린 덩굴 밑그림을 따라 걸으면 먹이 차오름, 끝까지 채우면 덩굴이 대장을 휘감음 (내닫기로 건너뛴 데는 안 참).
## · TRAP 제 덫에 걸리게 (이만주, PilsalTrapAnswer 12-23): 벌어진 덫 곁에서 꾀다가 뛰어들 때 내달아 빠지면 대장이 제 덫을 밟음.
## · LOB 떨어지는 것 되돌리기 (오이당 침, PilsalLobAnswer 12-22): 빈 자리에 떨어지는 침 밑에서 때맞춰 우두머리 쪽으로 내달으면 입으로 되날아감.
@export var kind: Kind = Kind.NONE
## 세울 답 물체 (서 있기만 하는 적 자료). REFLECT는 비워도 된다.
@export var target: EnemyData
## REFLECT: 쏘는 탄 (EnemyAttackData의 탄 칸: projectile_speed·range·radius·damage·shot_look). count발까지, 첫 발 shot_first초, 그 뒤 shot_every초마다.
@export var shot: EnemyAttackData
@export var shot_first: float = 0.7
@export var shot_every: float = 1.7
## 탄 그림 크기 배 (느리고 크게 — 읽히게).
@export var shot_scale: float = 2.2
## REFLECT: 되받아 우두머리를 맞혀야 하는 수 (난이도 0 보통·1 어려움·2 지옥, 비었으면 하나).
@export var reflect_by_level: PackedInt32Array = PackedInt32Array()
## REFLECT: 대장에게서 이만큼 물러난 자리에서만 되받는다 (px, 내닫기를 시작한 자리로 잰다). 안쪽이면 탄이 높이 떠서 지나간다. 0 = 어디서든.
@export var reflect_min_px: float = 0.0
## HOOK: 창 열고 hook_at초에 영웅 옆으로 갈고리를 던진다 · 날아가는 시간 · 영웅에게서 옆으로 떨어질 거리(px, 걸어가 쳐야 하게) ·
## 사슬 칠 자리 (갈고리 → 우두머리 쪽 비율).
@export var hook_at: float = 1.0
@export var hook_flight: float = 0.55
@export var land_px: float = 260.0
## 갈고리 떨어지는 쪽: 우두머리→영웅 방향(영웅 뒤)에서 돌린 각(도). 0 = 바로 뒤, 90 = 바로 옆.
## 세로 화면은 옆 260px이면 화면 밖 → 구루시마 30 (옆 130·뒤 225, 화면 안이고 평타는 안 닿음, 12-17 v3).
@export var land_angle: float = 90.0
@export var chain_frac: float = 0.25
## HOOK 사슬 끊는 데 '붙어서 치는 시간' (초, PilsalChainGauge). 0 = target 체력대로 · 한 대가 깎을 수 있는 몫 상한.
@export var break_seconds: float = 0.0
@export_range(0.05, 1.0) var hit_cap: float = 0.34
## HOOK: 칠 자리가 사슬을 따라 영웅에게 가장 가까운 데로 미끄러진다 — 대장에게서 이만큼(px) 떨어진 데까지 (0 = 한 자리). 붙어 패는 손에는 안 닿게.
@export var chain_slide_px: float = 0.0
@export_group("알고 하는 답 (12-22 사용자 '그냥 뚜까패다보면 얻어걸림')")
## 영웅이 답 물체에서 이만큼(px) 안에 서서 친 것만 센다 — 치는 시간(break_seconds, PilsalChainGauge)과 타 수(hits_by_hero·hits_by_level, PilsalTargetRules) 둘 다.
## 밖에서 닿은 것은 '팅'. 0 = 어디서든.
@export var near_px: float = 0.0
## '일부러 가서 치면 확실히' (사용자 12-23 "소다 화약통 겁나 안터져"):
## 답 물체가 영웅에게서 이만큼(px) 안이면 평타 겨눔이 다른 적보다 먼저 고른다 (0 = 예전 그대로: RangedAim.CHAIN_NEAR 안에서 점수 절반).
## 대장 몸 둘레에 서는 답 물체(도장)에는 쓰지 않는다 — 대장을 패던 손이 저절로 푼다 (12-22 모용희 63%).
@export var aim_first_px: float = 0.0
## 먼저 겨눔은 영웅이 그 거리 안에 이만큼(초) 머문 뒤부터 (0 = 바로). 지나가며 내닫는 손은 안 걸리고 일부러 간 손은 그대로
## (12-24 재기: 바로 걸면 돌며 내닫는 손이 0/24 → 3/24로 저절로 풀었다).
@export var aim_first_dwell: float = 0.0
## near_px 밖에서 맞혀도 세는 영웅과 그 몫 (세종 0.5 = 제 평타 거리에서 절반). 없는 영웅은 '팅'.
@export var far_share: Dictionary[StringName, float] = {}
## 답 창이 열릴 때 답 물체에서 이만큼(px) 안의 졸병을 한 번 밀어낸다 (0 = 안 밂).
@export var clear_px: float = 0.0
## 답 물체와 대장 가운데 사이 (px): 대장에게 붙어 패는 손이 닿지 않게. SEALS·FAR 자리 (PilsalFarSpot). 0 = 예전 자리.
@export var min_boss_px: float = 0.0
## HOOK: 갈고리 자리와 대장 몸 사이 (px). 0 = 예전 (PilsalPushPlan.HOOK_GAP).
@export var hook_gap: float = 0.0
## 답 물체를 하나씩: 깨면 대장 반대편에 다음 것이 솟는다 (count개까지, PilsalSequence).
@export var one_by_one: bool = false
## 답 창 동안 대장이 제자리에 선다 (영웅을 따라 걷지 않음 — 따라오면 멀리 둔 답 물체·둘레 돌기가 뜻이 없어진다).
@export var stand_still: bool = false
## 답이 풀리는 순간 (PilsalPayoff): 부서진 것 → 대장으로 달리는 획 색 (a 0 = 없음) · 대장이 밀려나는 거리(px).
@export var payoff_color: Color = Color(0, 0, 0, 0)
@export var payoff_push: float = 0.0
## 기꺾인 대장이 영웅 쪽으로 무너져 온다 (PilsalSlumpIn, 12-23): 몸 끝과 영웅 사이가 이 값(px)을 넘으면 그 안으로, slump_time초에. 0 = 제자리.
@export var slump_gap: float = 110.0
@export var slump_time: float = 0.4
## 무너져 오는 길의 졸병을 옆으로 미는 세기 (0 = 안 밂).
@export var slump_shove: float = 320.0
## 미끄러지지 않고 비틀거리며 온다 (메인 12-23): 두 걸음 — 첫 걸음이 길의 slump_step_share를 시간의 slump_step_time 몫에, slump_pause 몫 멈칫, 나머지.
## 몸은 걸음마다 좌우로 slump_lean_deg도 기울다가 마지막에 앞으로 slump_dip(라디안) 숙이며 무너진다 (SlumpStagger, 3D 몸만). 걸음마다 발밑 흙 튐.
@export var slump_step_share: float = 0.6
@export var slump_step_time: float = 0.45
@export var slump_pause: float = 0.15
@export var slump_lean_deg: float = 8.0
@export var slump_dip: float = 0.35
@export_group("올가미 감기 (LASSO, PilsalLassoAnswer)")
## 갈로한 (12-22 사용자 '추천'): 창 열고 lasso_at초에 올가미가 날아 lasso_flight초에 영웅에게 걸림 → 밧줄에 걸린 채 대장에게서 wrap_min_px 넘게 떨어져
## 어느 쪽으로든 wrap_deg도 돌면 다리에 감겨 넘어짐. 되돌아가면 돌아간 만큼만 풀린다. 붙어 있으면(안쪽) 감기지도 풀리지도 않는다.
@export var lasso_at: float = 0.25
@export var lasso_flight: float = 0.4
@export var wrap_deg: float = 240.0
@export var wrap_deg_by_mode: PackedFloat32Array = PackedFloat32Array()  ## 고른 난이도마다 (비면 wrap_deg)
@export var wrap_min_px: float = 200.0
## 돌 자리: 시작할 때 이 반지름 둘레가 전장 안에 들도록 대장이 물러선다 (끝에 붙어 있을 때).
@export var wrap_room_px: float = 235.0
## 걸어 둔 채 던지는 돌 (PilsalLassoThrows, 33). 비면 서 있기만.
@export var lasso_throw: LassoThrowData
@export_group("숨죽이기 (STILL, PilsalStillAnswer)")
## 갈다합 (12-22 사용자 '추천'): 창 열고 still_from초부터 손을 떼고 still_sec초 이어서 가만히 있으면 겨냥을 놓치고 활시위가 끊어짐.
## 움직이거나 치거나 내닫거나 기술을 쓰면 처음부터. 밀려난 것·저절로 나가는 공격은 어긴 것이 아니다 (저절로 나가는 공격은 아예 멈춘다).
@export var still_from: float = 0.5
@export var still_sec: float = 1.5
## 12-23 '고함에 무너지는 눈': 이어서 가만히 있은 초가 이 값들을 지날 때마다 갈수록 크게 고함 (들키면 처음부터) · 다 채운 뒤 눈이 대장에게
## 떨어지는 시간 (그 뒤 기꺾, 그동안은 움직여도 됨) · 화면 위 눈 더미의 획 (비면 그림 없음).
@export var still_shouts: PackedFloat32Array = PackedFloat32Array()
@export var still_fall: float = 0.0
@export var still_snow: SnowSlideData
@export_group("")
@export var count: int = 3
## SEALS: 몸 그림 반지름 × ring_mult + ring_px 둘레. FAR: 전장 가운데 둘레 far_px (첫째는 우두머리 반대쪽, BossFlagFar.points).
@export var ring_mult: float = 1.15
@export var ring_px: float = 46.0
@export var far_px: float = 330.0
## FAR: 전장 가운데 대신 영웅에서 재어 우두머리 반대쪽 (소다 화약통 12-18 영상: 우두머리가 가운데라 통이 그 등 뒤에 묻힘).
@export var far_from_hero: bool = false
## FAR: 답 물체가 영웅에서 이만큼은 떨어지게 (화면 안 넣기 뒤, 0 = 끔). 서 있기만 해도 기본 공격에 베이지 않게.
@export var hero_gap: float = 200.0
## FAR: 전장 가운데 둘레 대신 영웅·우두머리에게서 spread_gap 넘게 떨어진 자리에 서로 가장 멀리 (이만주 나팔수, 12-22).
@export var far_spread: bool = false
@export var spread_gap: float = 185.0
## 답 창 (초) — 우두머리가 기를 모으며 서 있는 동안.
@export var time: float = 4.0
## 난이도 단계별 답 창 (0 보통·1 어려움·2 지옥). 비었거나 모자라면 time (12-17 와키: 20·16·13).
@export var time_by_level: PackedFloat32Array = PackedFloat32Array()
## 답 창이 이만큼(초) 남았을 때부터 마지막 타의 범위 예고를 띄운다.
@export var range_lead: float = 1.5
## 켜면 time_by_level을 고른 난이도로 읽는다 (끄면 똑똑함 단계 = 지도 걸음 + 난이도 덤: 2장 보통도 1이 된다).
@export var time_by_mode: bool = false
## 큰 필살 답 창 동안 대장 원소가 답 가는 길을 늦춤 (12-22 설계 docs/design/boss_pilsal_hindrance.md). 비우면 없음 (지금 그대로).
@export var hindrance: PilsalHindranceData


## 두 번째 큰 필살부터의 답 창 (초, 0 = 처음과 같음): 첫 만남엔 안내 글을 읽을 시간을 준다 (묵포공, 12-22 메인). 그 난이도의 처음 창보다 길어지지는 않는다.
@export var time_again: float = 0.0


func time_for(level: int, nth: int = 1) -> float:
	var t := time_by_level[clampi(level, 0, time_by_level.size() - 1)] if time_by_level.size() > 0 else time
	return minf(time_again, t) if nth > 1 and time_again > 0.0 else t


var _modes := {}


## 이 난이도(0 보통·1 어려움·2 지옥)의 답: hard_set·hell_set을 입힌 사본 (한 번 만들어 둔다). 바꿀 것이 없으면 자신.
func at_mode(mode: int) -> PilsalAnswerData:
	var over := hell_set if mode >= 2 else (hard_set if mode == 1 else {})
	if over.is_empty():
		return self
	if not _modes.has(mode):
		var o := duplicate() as PilsalAnswerData
		o.hard_set = {}
		o.hell_set = {}
		for k: StringName in over:
			o.set(k, over[k])
		_modes[mode] = o
	return _modes[mode]


func wrap_deg_at(mode: int) -> float:
	return wrap_deg_by_mode[clampi(mode, 0, wrap_deg_by_mode.size() - 1)] if wrap_deg_by_mode.size() > 0 else wrap_deg


func vine_length(mode: int) -> float:
	return vine_len_by_mode[clampi(mode, 0, vine_len_by_mode.size() - 1)] if vine_len_by_mode.size() > 0 else 1300.0


## 반격 창 (초) — 난이도 단계별, 비었으면 0.3.
func counter_window(level: int) -> float:
	var w := counter_window_by_level
	return w[clampi(level, 0, w.size() - 1)] if w.size() > 0 else 0.3
## 서두름 구간 (초).
func hasty(level: int) -> float:
	var h := hasty_by_level
	return h[clampi(level, 0, h.size() - 1)] if h.size() > 0 else hasty_sec


## 되받아야 하는 불화살 수.
func reflect_need(level: int) -> int:
	var r := reflect_by_level
	return r[clampi(level, 0, r.size() - 1)] if r.size() > 0 else 1


## 큰 필살의 답을 못 하면 범위 밖으로 내달아도 맞는다 (죽림공, 사용자 12-23 "못 피하면 100퍼 맞게"). 작은 필살은 그대로 내닫기로 피한다.
@export var no_escape: bool = false
## no_escape: 답 창이 끝났을 때 뜨는 글 (내달려라 대신).
@export var missed_text: String = ""
## 답을 하다 어긋난 순간의 까닭 (PilsalWhy: 올가미 붙어 돎 · 덩굴 내달음 · 불화살 너무 가까움 · 침 너무 이름).
@export var why_text: String = ""
## 어긋남이 두 가지인 답의 다른 까닭 (불화살: 물러났는데 서 있기만 함).
@export var why_text_2: String = ""
## COUNTER: 반격 창이 열린 순간의 글.
@export var open_text: String = ""
## 큰·작은 필살 (12-17 사용자 "응"): 큰 필살 = 답 물체가 있는 것, 작은 필살 = 같은 동작에 범위 예고 + '삼·이·일'만 (내닫기로 나가면 피했다).
## 큰 것: 첫 필살 (big_first) + 광폭(BossFrenzy) 뒤 첫 필살 (난이도 단계 ≥ big_frenzy_level, 0 보통·1 어려움·2 지옥, 3이면 없음).
@export var big_first: bool = true
@export var big_frenzy_level: int = 0
## 12-23 사용자 "필살 늘려": 처음 이 수만큼의 필살이 큰 것 (big_first일 때, 광폭 전 줄 둘) — 그 뒤 되풀이는 작은 것, 광폭 첫 것은 위 규칙으로 또 큰 것.
@export var big_count: int = 2
## 광폭 안의 필살은 되풀이까지 모두 큰 것 (소다 12-23: 큰 것이 광폭의 화약통뿐이라 광폭이 길어지면 27초마다 또).
@export var big_frenzy_every: bool = false
## 작은 필살의 모으기 (초, 마지막 칼 예고 앞).
@export var small_time: float = 1.6
## 답 창 동안 우두머리가 평소처럼 싸운다 (12-17 메인: 와키 20초 창에 대장이 안 쳐 시뮬 20초 멈춤·긴장 빠짐).
## 창 끝 fight_tail초 전에 필살 첫 칸으로 바꿔 기를 모은다 (BossBigBeat FIGHT). 짧은 창(작은 필살)은 그대로.
@export var fight_while_open: bool = false
@export var fight_tail: float = 1.6
## 창 동안 공격 사이 쉼 배수 (12-18 메인: Codex '와키가 싸우는 게 군기 답을 가림' → 덜 자주, 긴장은 남김).
@export var fight_gap_mult: float = 1.0
## 남은 답 물체 수 글 (위 띠, %d = 남은 수, 빈 글 = 안 씀). 안내 글과 한 줄로 (12-18 Codex '남은 군기 수').
@export var count_text: String = ""
@export_group("답 물체 규칙 (PilsalTargetRules)")
## 난이도 단계별로 답 물체를 깨는 데 드는 타 수 (0 보통·1 어려움·2 지옥, 0 = 체력대로). 소다 화약통 지옥 2 (12-17 메인 '두 번').
@export var hits_by_level: PackedInt32Array = PackedInt32Array()
## 영웅마다 드는 타 수 (있으면 난이도별보다 먼저): 평타 박자가 달라 붙어 치는 시간을 맞추는 배율 칸 (이만주 나팔수 12-22).
@export var hits_by_hero: Dictionary[StringName, int] = {}
## near_px 답: 이만큼(초) 안 맞으면 숨을 돌려 처음부터 (가장 느린 광개토 평타 0.58초의 두 배쯤, 화력이 바뀌면 다시).
@export var breath: float = 1.1
## 답 물체가 나팔을 불어 대장을 부름: 붓 소리 줄기 + 부는 몸짓 (PilsalHornView, 이만주).
@export var horn_calls: bool = false
@export_group("푼 뒤 한 장면 (PilsalFinishRush)")
## 답 물체 자리마다 이 그림(오른쪽이 앞)이 우두머리에게 달려든 뒤 기꺾. 비면 바로 기꺾.
@export var finish_art: Texture2D
@export var finish_px: float = 300.0
@export var finish_time: float = 0.75
## 이만큼(비율)은 영웅 쪽으로 달려들다가 홱 돌아선다 · 돌아서기 전 영웅까지 거리의 몇 할까지 오나.
@export var finish_turn: float = 0.32
@export var finish_lunge: float = 0.3
@export var finish_text: String = ""
## 0보다 크면 (소다 화약통, PilsalFireRun): 답 물체가 터진 자리에서 불이 바닥을 타고 이 초 동안 대장에게 달려가 그가 지닌 화약통까지 터뜨린 뒤 기꺾.
@export var fire_run_time: float = 0.0
## 있으면 (모용희 도장, PilsalIceSink): 답 물체가 깨질 때마다 대장 발밑 얼음에 금이 가고, 다 깨면 허리까지 빠진다 (그림만, 맞춤 값은 이 자료).
@export var ice_sink: PilsalIceSinkData
@export_group("답 물체 규칙 (PilsalTargetRules)")
## 이 난이도 단계부터 답 물체 둘레에 불이 번진다 (3 = 없음, 소다 어려움 1): fire_px까지 fire_grow초에 커지고,
## 그 안의 영웅은 fire_tick초마다 fire_damage — 늦게 갈수록 아프다. 물체가 터지면 꺼진다.
@export var fire_from_level: int = 3
@export var fire_px: float = 150.0
@export var fire_grow: float = 4.0
@export var fire_damage: int = 6
@export var fire_tick: float = 0.5
## 깨질 때 터짐 그림 (Codex image_gen, 빈 칸 = 없음) · 크기(px) · 시간(초).
@export var blast_art: Texture2D
@export var blast_px: float = 300.0
@export var blast_time: float = 0.55
## 답 물체 z (0 = 평소 층). 소다 화약통 6: 먹 연기 층(FxLayer 5) 위, 맞음 섬광 아래.
@export var target_z: int = 0
## 답 창 동안 답 물체마다 와키 군기와 같은 표식 (한지빛 고리 + 가까운 것 위 화살 + 화면 밖 가장자리 화살, BossFlagGuide). 제 그림이 표식을 그리는 것(소다 화약통)은 끔.
@export var mark_targets: bool = false
## 답 물체가 제 몸으로 서 있는 물건일 때 (모용희 도장): 발밑 고리와 화살 밑 먹 방울 없이 작은 화살만 (물건을 가리지 않게, 12-24).
@export var mark_small: bool = false
@export_group("반격 (COUNTER, PilsalCounterAnswer)")
## 시마즈 돌진 반격 (12-20 메인): 마지막 칼(일직선 돌진)이 닿기 직전 창 안에 반격 기술을 내면 받아침 → 기꺾 + 그로기.
## 창(초, 칠 때 앞) 난이도 단계별 (0 보통·1 어려움·2 지옥) + 손 지연 여유 (창 앞에 덧붙임).
## 12-20 사용자 "반격을 하게 판이 안깔려 랜덤" → 0.35·0.3·0.25에서 넓힘, 창은 박자 띠가 다 찬 때부터.
@export var counter_window_by_level: PackedFloat32Array = PackedFloat32Array([0.5, 0.45, 0.4])
@export var counter_grace: float = 0.05
## 12-23 '참았다 한 번' (패다가 저절로 받아쳐지던 것): 진짜 돌진의 창이 열리기 전 이 초 동안 손으로 치거나 기술을 쓰면 서두른 것 — 그 돌진엔 창이 없다.
## 저절로 나가는 평타·걷기·내닫기는 괜찮다. 0 = 없음 (예전 그대로).
@export var hasty_sec: float = 0.0
## 난이도마다 다르게 (비었으면 hasty_sec).
@export var hasty_by_level: PackedFloat32Array = PackedFloat32Array()
@export var hasty_text: String = "서둘렀다 — 내달려라"
## 피하기만 했을 때 "피했다" 아래 뒤따르는 한마디 (비면 없음)와 한 판에 나오는 횟수 (사용자 12-25: 기꺾은 반격뿐인 줄 몰랐다).
@export var dodged_text: String = ""
@export var dodged_times: int = 2
## 박자 띠 (PilsalCounterFill): 창 앞에 띠가 적어도 이만큼 (초) 차오른다 (가짜 다리 뒤 짧은 진짜 다리).
@export var fill_min: float = 0.3  # astra 2차: 0.2는 가짜 뒤 진짜 차오름이 안 읽힘
## 가짜 다리 띠가 멎는 몫 (같은 빠르기로 오르다 멎음 = 다 안 참 = 반격하지 마라).
@export var fill_feint_stop: float = 0.55
@export var fill_bend_stop: float = 0.45
## 이 단계부터 페인트 한 번 (가짜 돌진: feint_px를 feint_time초에 내딛다 멈춤, feint_gap초 뒤 새 길로 진짜 돌진). 3 = 없음.
@export var feint_from_level: int = 1
@export var feint_px: float = 70.0
@export var feint_time: float = 0.15
@export var feint_gap: float = 0.8  # 0.7 → 0.8 (12-20 박자 띠: 띠 0.3 + 어려움 창 0.45+0.05)
## 페인트에 반격하면 위 띠 글 (진짜 돌진엔 반격 창 없음 — 내닫기로 빠지라는 알림, 12-20 메인).
@export var fooled_text: String = "속았다 — 피하라"
## 이 단계부터 진짜 돌진이 한 번 꺾인다: 영웅까지 거리의 bend_frac를 bend_time초에 달린 뒤 bend_pause초 멈춰 다시 겨눔 (새 길). 3 = 없음.
@export var bend_from_level: int = 2
@export var bend_frac: float = 0.55
@export var bend_time: float = 0.22
## bend_pause 0.45 → 0.75 (12-20 박자 띠): 꺾임 뒤 진짜 다리에 띠 0.3초 + 지옥 창 0.4+0.05가 들어가게 (돌진 빠르기 그대로).
@export var bend_pause: float = 0.75
## 받아침 그림 (Codex image_gen, 시마즈만) · 크기(px) · 시간(초) · 막힌 몸이 영웅 쪽으로 밀리는 거리(px).
@export var block_art: Texture2D
@export var block_px: float = 260.0
@export var block_time: float = 0.6
@export var block_nudge: float = 50.0
@export_group("떨어지는 것 되돌리기 (LOB, PilsalLobAnswer)")
## 날아가는 시간(초) · 높이(px) · 영웅에게서 떨어질 자리까지(px, 대장을 치던 자리에선 안 밟히게) · 받는 반지름(px) · 닿기 앞 받는 시간(초) ·
## 내닫는 방향이 우두머리 쪽인 정도(cos, 0.35 = 70도 안).
@export var lob_flight: float = 2.4
## 입 자리 (우두머리 발에서, px): 침이 여기서 나와 여기로 들어간다.
@export var lob_mouth: Vector2 = Vector2(0, -430)
@export var lob_height: float = 380.0
@export var lob_px: float = 220.0
## 떨어지는 자리: 우두머리 발에서 앞(화면 아래)으로 이만큼 (px, 거인 몸에 안 가리게).
@export var lob_front: float = 280.0
@export var lob_radius: float = 90.0
@export var lob_early: float = 0.5
@export var lob_dot: float = 0.35
## 떨어질 자리에 먼저 이만큼(초) 가 있어야 되받는다 — 내닫다 스친 것은 안 셈 (12-22 재니 떠도는 사임당이 10% 저절로 풂).
@export var lob_ready: float = 0.2
## 닿은 뒤에도 받아 주는 손 지연(초) · 떨어질 자리 각도 후보 (우두머리 앞 = 0도, 발마다 좌우 번갈아).
@export var lob_late: float = 0.06
@export var lob_degs: PackedFloat32Array = PackedFloat32Array([25.0, -25.0, 50.0, -50.0, 5.0])
## 놓친 자리에 서 있으면 맞는 피해.
@export var lob_damage: int = 4
## 되날아가는 시간 · 삼킨 뒤 기꺾까지 부푸는 시간(초).
@export var lob_return: float = 0.5
@export var lob_gulp: float = 0.55
## 침 그림 (Codex image_gen, 오른쪽이 앞)과 폭(px).
@export var lob_art: Texture2D
@export var lob_art_px: float = 230.0
@export_group("덩굴 그리기 (VINE, PilsalVineAnswer)")
## 덩굴 길이(px) 고른 난이도별 (0 보통·1 어려움·2 지옥) · 선에서 이만큼(px) 벗어나도 채워짐 · 다 채운 것으로 치는 몫 (나머지는 저절로 이어짐).
@export var vine_len_by_mode: PackedFloat32Array = PackedFloat32Array([1300.0])
@export var vine_width: float = 58.0
@export_range(0.5, 1.0) var vine_enough: float = 0.94
## 대장 몸 가운데에서 이만큼(px)은 비켜 자란다 (붙어 패는 손이 밟지 않게).
@export var vine_boss_gap: float = 150.0
## 다 채운 뒤: 살아나 꿈틀대는 시간 · 대장을 휘감는 시간(초).
@export var vine_wake: float = 0.35
@export var vine_bind: float = 0.75
## 약한 방해 (도토리): 첫 때 · 사이 · 떨어지는 시간(초) · 반지름(px). 피해는 lob_damage.
@export var acorn_first: float = 1.0
@export var acorn_every: float = 1.4
@export var acorn_time: float = 0.95
@export var acorn_px: float = 62.0
@export_group("제 덫 (TRAP, PilsalTrapAnswer)")
@export var trap: HuntTrapData
@export_group("대숲에 낫 박기 (LURE, PilsalLureAnswer)")
## 대장에게서 대숲까지 · 겨눔 줄을 막는 반 너비 · 대숲 뒤 숨는 깊이(px) · 숨어 있어야 하는 시간(초) · 처음 영웅 쪽에서 비켜 세우는 각(도).
@export var lure_gap: float = 235.0
@export var lure_px: float = 58.0
@export var lure_behind: float = 135.0
@export var lure_stand: float = 0.6
@export var lure_off_deg: float = 95.0
## 창의 이만큼(비율)에 대숲을 끼고 이만큼(도) 돌아 선다 — 숨은 채 기다리기만 하지 않게 (0도 = 안 돎) · 도는 시간(초).
@export var lure_shift_at: float = 0.55
@export var lure_shift_deg: float = 75.0
@export var lure_shift_time: float = 0.35
## 돌아서는 난이도 (0 보통부터·1 어려움부터) · 돌기 전에 몸짓으로 알리는 시간(초) (12-24).
@export var lure_shift_from: int = 1
@export var lure_shift_warn: float = 0.6
## 달려드는 시간 · 대숲 앞 멈추는 거리(px) · 박혀 버둥대는 시간(초).
@export var lure_dash: float = 0.3
@export var lure_bite_px: float = 70.0
@export var lure_stuck: float = 0.75
## 0보다 크면: 박힌 뒤 이 초 안에 대숲을 손으로 한 번 쳐야 (lure_cut_px 안) 대나무가 lure_fall_time초에 쓰러져 덮치고 기꺾 (사용자 12-23 '당위성').
## 안 치면 낫을 빼고 이어 싸운다 (기꺾도 벌도 없음). 0 = 박히면 곧 기꺾.
## (답 창 + 덤 0.6 + lure_dash + 이것 + lure_fall_time은 BossBigBeat가 못 시작한 필살을 접는 답 창 + max_wait(4초)보다 짧아야 한다.)
@export var lure_cut_time: float = 0.0
@export var lure_cut_px: float = 230.0
@export var lure_fall_time: float = 0.65
@export var cut_text: String = ""
## 선·물린 대숲 그림 (Codex image_gen)과 폭(px).
@export var lure_stand_art: Texture2D
@export var lure_snag: Texture2D
@export var lure_art_px: float = 165.0
@export_group("어려움·지옥에서 달라지는 것 (33, 메인 12-28)")
## 그 난이도에서만 바꿔 읽는 칸 {칸 이름: 값} (at_mode). 비면 보통과 같다. 보통은 바꾸는 칸이 없다.
@export var hard_set: Dictionary = {}
@export var hell_set: Dictionary = {}
## STILL: 창이 열리고 gaze_at초에 헤매던 눈길이 gaze_time초에 걸쳐 영웅을 한 번 스쳐 지나간다 (0 = 없음). 그림과 소리만 — 셈은 그대로.
@export var gaze_at: float = 0.35
@export var gaze_time: float = 0.0
## LOB: 이 차례(0부터)의 침이 날아오다 slip_px만큼 옆으로 밀린다 (-1 = 없음). 떨어지기 slip_stop초 전에 멈춘다.
@export var slip_nth: int = -1
@export var slip_px: float = 150.0
@export var slip_time: float = 0.7
@export var slip_stop: float = 1.2
## SEALS 하나씩: 둘째부터 금 가고 빛 죽은 가짜가 함께 솟는다 (PilsalFakeSeal). 영웅에게서 진짜보다 이만큼(px) 더 먼 데만.
@export var fake_seal: bool = false
@export var fake_farther: float = 60.0
## REFLECT: 이 차례들(0부터) 가운데 하나는 불이 꺼져 온다 — 되받아도 안 세고 맞아도 안 다친다.
@export var dud_shots: PackedInt32Array = PackedInt32Array()
@export_group("")
## 푸는 법 한마디 (언제 뜨는지는 HintRule).
@export var hint: String = ""
## 이 답으로 기꺾이 열리면 "막아라!" 외침과 졸병 부르기를 이 초만큼 늦춘다: 무너지는 장면(깃대·얼음·대나무·덩굴·불)을 먼저 보고 북적임 (메인 12-23).
## 부르는 수·기꺾 길이는 그대로. 0 = 바로 (예전). 값 = 기꺾이 열린 뒤 남은 장면: 와키 1.2 (깃대 0.32 날아와 떪) · 모용희 0.9 (꺼짐·물 튐 0.81) ·
## 소다 0.9 (터짐 0.75) · 죽림공 0.8 (밀림 0.28 + 줄기 떪) · 묵포공 0.4 (덩굴은 기꺾 앞에 감기고 0.35에 걷힘).
@export var call_delay: float = 0.0
## 답 창을 센 수(HINTS)의 위 끝: 되풀이 창의 길이 (time_for)만 읽는다. 글이 뜨는 횟수가 아니다 (HintRule).
@export var hint_times: int = 2
@export var hint_px: int = 60  ## 안내 글 크기 (짧은 글은 크게)
