class_name JeongeumBurstData
extends Resource
## 정음진 완성의 끝 터짐 (12-25 메인): 시전 순간의 곧은 별 부챗살(vfx_cast STAR) 대신, 바깥으로 풀려 휘며 끝이 갈라지는 붓 획.
## 한 번에 확 퍼지고 짧게 사라진다. 수치는 모두 여기 (JeongeumBurstFx는 그리기만).

## 패를 다 채운 줄 수(SkillRows.flair_of)가 이만큼 이상일 때만 (0장·중간 모습은 그대로).
@export var min_flair: int = 3
## 획 수, 길이(px), 굵기(px), 날아가는 힘(길이 = 힘 × 수명 × 0.45), 수명(초), 시작 어긋남(0~이 값 초).
@export var strokes: int = 6
@export var length: float = 150.0
@export var width: float = 15.0
@export var speed: float = 700.0
@export var life: float = 0.4
@export var stagger: float = 0.04
## 시작 자리 = 가운데에서 반지름 × 이만큼, 그림이 판정 밖으로 나가지 않는 한계 (반지름 배율, 90~105%).
@export var start_k: float = 0.25
@export var clamp_out: float = 1.05
## 휘는 정도 (1/px, 음수 = 돌던 쪽에서 바깥으로 풀림).
@export var curl: float = -0.004
