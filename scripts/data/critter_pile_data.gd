class_name CritterPileData
extends Resource
## 사임당의 늘 있는 능력 '모아 터뜨리기' 값 (CritterPile). 패·갈래와 상관없이 풀벌레 기술(CritterSkill.pile)이 가진다 (패 v4, 메인 12-24).
## 풀벌레가 센 적 하나에 모이고, 매화를 내면 모인 만큼 큰 나비 한 방.

## 켜면 풀벌레가 흩어지지 않고 가장 센 적 하나(대장 > 중장 > 정예)에 몰려 붙는다. 졸병뿐이면 예전 그대로.
@export var focus: bool = true
## 센 적(중장 이상)에 붙은 벌레의 물기 배율. 1보다 작으면 그만큼 오래 물어(두 번 물어야 한 번으로 셈) 모두 문 피해는 같다:
## 매화를 안 써도 예전보다 세지지도 약해지지도 않고, 붙어 있는 시간이 길어 모인다.
@export var focus_bite_k: float = 0.5
## 매화가 터뜨리는 문턱 (붙은 벌레 수). 패가 없어도 남는 벌레가 넷이라 4.
@export var pile_need: int = 4
## 이만큼 모이면 제 세기 (그 아래는 모자란 만큼 더 약하게), 한 방 몫 상한 수, 한 입 피해 대비 배율 (한 방 = 수 × 한 입 × slam_k).
@export var pile_full: int = 8
@export var pile_cap: int = 12
@export var slam_k: float = 80.0
## 거듭 꽃잎(매화 타수)이 이 수 이상이면 큰 나비가 한 번 더 (둘째는 second_share 몫, 같은 적, second_delay초 뒤).
@export var second_beats: int = 6
@export var second_share: float = 0.5
@export var second_delay: float = 0.4
## 매화를 낸 뒤 큰 나비가 내리꽂기까지 (그 사이 벌레가 날아오른다). 적이 그사이 쓰러지면 피해도 없다.
@export var slam_delay: float = 0.42
## 한 방 상한 (그 판 적의 실제 최대 체력 몫, 첫·둘째 나비 합쳐): 대장 / 중장·정예.
@export var cap_boss: float = 0.12
@export var cap_mid: float = 0.30
## 터진 뒤 boost_time초 동안 그 적에 붙는 벌레의 물기 배율 (focus_bite_k 대신).
@export var boost_bite_k: float = 1.0
@export var boost_time: float = 4.0
## 쌓인 센 적이 휘청일 때 매화 창을 이 초만큼 열어 준다 (피하지 않아도).
@export var stagger_open: float = 0.8
