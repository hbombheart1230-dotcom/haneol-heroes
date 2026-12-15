class_name EnemyLookUnifyConfig
extends Resource
## 적 보기값 한 벌 후보들과 켠 번호 (data/feel/enemy_look_unify.tres, EnemyLookUnify가 읽는다).

## 후보 (12-15: 0 = 원화 쪽, 1 = 가운데).
@export var presets: Array[EnemyLookUnifyData] = []
## 켠 후보 번호 (-1 = 끔, 예전 그대로).
@export var active: int = -1
