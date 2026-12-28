class_name BattleEventData
extends StageHazardData
## 전장 사건 하나 (사용자 12-08 "전장 효과·공격 같은 게 없다"): 판 전체에 걸쳐 정해진 박자로 오는 일 — 아군 포격, 적 일제 사격,
## 양날 장치(소용돌이·낙석). 박자(언제)·쉬는 틈은 StageHazardData·HazardClock 그대로, 여기엔 어디·누구를·예고만 더한다.
## 사건끼리는 한 번에 하나만 예고하고, 친 뒤 rest_after초는 다른 사건도 쉰다 (StageHazards.event_free).
## 우두머리 큰 한 방(BossHush.big_tell, 큰 박자 포함) 동안엔 새 예고를 시작하지 않는다.

## 누구 편인가: 예고 색이 따른다 (빨강은 적 예고 전용 — ENEMY만 빨강, ALLY·BOTH 먹. 아군 쪽빛은 .tres warn_color, 12-13).
enum Camp { ALLY, ENEMY, BOTH }
## 누구를 치는가.
enum Hits { ENEMIES, HERO, ALL }
## 어떤 모양으로 떨어지는가: 원(center·radius) / 줄(center를 지나는 length × half_width, 방향 angle) / 영역(rect 크기) / 타원(area_size가 두 지름, 긴 쪽이 방향 angle).
enum Shape { CIRCLE, LINE, AREA, ELLIPSE }
## 어디를 노리는가: 영웅 자리 / 적이 가장 많이 몰린 곳 / 화면 안 아무 곳.
enum Aim { HERO, CROWD, VIEW }

@export var side: Camp = Camp.ENEMY
@export var hits: Hits = Hits.ALL
@export var shape: Shape = Shape.CIRCLE
@export var aim: Aim = Aim.HERO

## 언제 오는가: CLOCK = 박자대로 되풀이 (예전 사건), 나머지 = 판마다 한 번 역사 장면 (12-16 안 가, SetPieceTrigger):
## 우두머리 등장 뒤 / 마지막 물결 시작 뒤 / 우두머리 첫 무력화. 장면은 우두머리 피해·밀림 0, 지휘관(중장) commander_scale배.
enum Trigger { CLOCK, BOSS_ENTER, LAST_WAVE, BOSS_BREAK }

@export_group("언제")
@export var trigger: Trigger = Trigger.CLOCK
## 조건이 선 뒤 이만큼(초) 지나서 (등장 소개·물결 첫 무리가 다 나온 뒤).
@export var trigger_delay: float = 1.0
## 장면 동안(예고 시작부터 이 초) 적은 새 예고를 시작하지 않고 다른 전장 사건도 쉰다 (SetPieceHush).
@export var hush_time: float = 2.5
## 장면이 지휘관(중장)에게 주는 피해·밀림 배율 (우두머리는 늘 0).
@export var commander_scale: float = 0.5
## 이 물결(0부터) 이상에서만 박자가 흐른다 (-1 = 물결 상관없음). 우두머리전 박자는 boss_period_mult.
@export var from_wave: int = 1
## 친 뒤 모든 전장 사건이 쉬는 틈(초): 사건이 겹쳐 쏟아지지 않게.
@export var rest_after: float = 4.0

@export_group("어디")
## 한 번에 떨어지는 자리 수, 자리끼리 흩는 거리(px) — 두 번째 자리부터 첫 자리 둘레에 흩는다.
@export var count: int = 1
@export var spread: float = 240.0
## 원 반지름 / 줄 반폭·길이 / 영역 크기 (px).
@export var radius: float = 120.0
@export var half_width: float = 60.0
@export var length: float = 900.0
@export var area_size: Vector2 = Vector2(420, 300)
## 영역의 모서리를 둥글게 깎는 반지름 (px, 0 = 네모). 그림(event_snowfall)도 같은 둘레를 쓴다 (12-26 눈사태).
@export var corner: float = 0.0
## 줄 방향(도, 0 = 가로) ± 흔들림(도).
@export var angle_deg: float = 0.0
@export var angle_jitter_deg: float = 0.0
## 화면을 쓰는 장면 (33): 있으면 자리 대신 화면 안 졸병 모두 (SetPieceSweepData). 자리는 그림만.
@export var sweep: SetPieceSweepData
## 우두머리 몸 둘레 이 거리(px) 안에는 자리를 두지 않는다 (0 = 상관없음): 명량 기함 뱃전처럼 큰 고정 우두머리 위에 뜨지 않게.
@export var boss_clear: float = 0.0
## 영웅을 노릴 때 영웅이 걷는 쪽으로 앞당기는 시간(초, 0 = 지금 자리). 예고가 길수록 그대로 서 있으면 맞는다.
@export var lead_time: float = 0.0

@export_group("맞을 때")
## 밀어내는 거리(px): 적은 넉백 세기, 영웅은 큰 한 방 밀림 (가운데에서 바깥으로, 음수면 가운데로 끌림).
@export var enemy_push: float = 160.0
## 맞은 적이 새 공격을 시작하지 않는 시간(초, 멈칫 — 나비 떼·먹 웅덩이, 12-16). 0이면 없음. 역사 장면은 적장 절반·우두머리 0.
@export var enemy_hold: float = 0.0
@export var hero_push: float = 0.0
@export var hero_push_time: float = 0.3
@export var shake: float = 0.35
@export var strike_vfx: SkillVfxData
## 떨어진 자리에서 솟는 불길 (StageFlareFx, 33). 있으면 strike_vfx 대신. 둥근 자리 사건, 또는 volley가 있는 줄 사건.
@export var flare: StageFlareData
## 떨어진 자리마다 땅이 받는 그 바닥이 튐 (GroundHitFx, 크게, 반지름 몫; 0 = 없음). 둥근 자리 사건만 (12-24 troops-29).
@export_range(0.0, 1.5) var ground_burst: float = 0.0
## 줄 사건 (화살 일제·화차·돌격): 줄을 따라 이만큼의 자리에서 바닥이 튄다 (0 = 없음). 화면 안 자리만.
@export_range(0, 8) var line_bursts: int = 0
@export var warn_sfx: StringName = &"gugak_buk"
@export var strike_sfx: StringName = &"e_heavy"
@export var strike_pitch: float = 0.8

@export_group("남는 자리")
## 친 뒤 그 자리가 linger_time초 남아 안에 선 것을 움직인다 (0 = 안 남음): 소용돌이 끌림·눈보라 밀림·먹물 미끄러짐.
## 움직임은 hits가 정한 쪽에만 (양날이면 적·영웅 모두). 몸으로 밀고 걸을 곳 밖으로는 안 나간다.
@export var linger_time: float = 0.0
## 가운데로 끄는 빠르기(px/s, 음수면 밀어냄).
@export var linger_pull: float = 0.0
## 한쪽으로 미는 바람(px/s, 방향 포함). 바람 방향은 사건 방향(angle_deg ± 흔들림)으로 돌린다.
@export var linger_wind: Vector2 = Vector2.ZERO
## 자기 움직임 쪽으로 더 미끄러지는 빠르기(px/s): 움직이면 가던 쪽으로 더 밀려 빨라지고 세우기 어렵다 (서 있으면 안 밀림).
@export var linger_slide: float = 0.0

@export_group("그림")
## 예고 색. 비면 편 기본색 (적 인주 빨강 / 그 밖 먹). 아군 사건은 .tres에 쪽빛을 둔다 — 금색은 무력화 성공 전용이라 쓰지 않는다 (12-13).
@export var warn_color: Color = Color(0, 0, 0, 0)
@export var fill_alpha: Vector2 = Vector2(0.1, 0.32)
@export var rim_width: float = 16.0
@export var flash_time: float = 0.25
## 테 진하기 (0~1, 0이면 테 없음). 아군 사건은 영웅을 해치지 않고 모습(show)이 자리를 보여 주니 테를 뺀다 (12-13).
@export var rim_alpha: float = 0.85
## 그 사건이 보이는 바닥 그림 (EventArt, 31). 있으면 먹 번짐·테 대신 이것만.
@export var art: EventArtData
## 정말 떨어지는 것 (EventDropFx, 33): 바위·대나무. 예고 끝에 와서 칠 때 닿는다.
@export var drop: EventDropData
## 줄 사건에서 정말 날아와 꽂히는 화살 (EventVolley, 36). flare도 있으면 꽂힌 자리마다 작은 불.
@export var volley: BossHitData
## 줄 사건에서 띠를 따라 정말 달려 지나가는 적 (EventRunFx, 36). 그림만.
@export var run: EventRunData
## 누가 하는지 보이는 모습 (배·기병·신기전, AllyShowData). 비면 먹 번짐·테만.
@export var show: AllyShowData
## 아군 장면 부르기 단추 (AllyCallButton, 12-17): 둥근 단추 그림 (붓 그림, Codex image_gen)·다 찼을 때 줄에 쓰는 이름.
@export var call_icon: Texture2D
## 둥근 단추 안에서 그림의 어디를 가운데에 놓고 (0~1), 얼마나 키우나 (1 = 그림 한 변이 단추 지름). 주인공이 가운데에 오고 열둘의 크기가 같아 보이게 (12-28).
@export var call_icon_center: Vector2 = Vector2(0.5, 0.5)
@export var call_icon_zoom: float = 1.0
@export var call_name: String = ""


func make() -> Node2D:
	return BattleEvent.new(self)


## 테 색 (33, 메인 12-27): 양날 사건은 속이 먹 (끌어들여 써먹는 전장의 것), 테가 붉다 (나도 맞는다). 적이 나를 노리고 쏘는 것은 적이 함께 맞아도 속까지 붉다.
func rim_color() -> Color:
	return TelegraphStyleData.default().seal_dull if side == Camp.BOTH and hits_hero() else tell_color()


## 편에 맞춘 예고 색.
func tell_color() -> Color:
	if warn_color.a > 0.0:
		return warn_color
	match side:
		Camp.ENEMY:
			return TelegraphStyleData.default().seal_dull
	return Color(0.09, 0.09, 0.11)


func hits_enemies() -> bool:
	return hits != Hits.HERO


func hits_hero() -> bool:
	return hits != Hits.ENEMIES


## 판마다 한 번 오는 역사 장면인가 (박자 없음).
func is_set_piece() -> bool:
	return trigger != Trigger.CLOCK
