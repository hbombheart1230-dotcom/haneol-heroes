class_name BossIntroData
extends Resource
## 우두머리·중간 우두머리 등장 소개 (EnemyData.intro, 사용자 12-08 "적장·중간장 나올 때 원화 넣고 소개 대사 한 번 딱"):
## 처음 나올 때 BossIntroCard가 원화·이름·칭호·한 줄 대사를 찍는다. 이름은 EnemyData.display_name.
## 원화는 시트를 구운 같은 3D 모델의 상반신 (tools/art/portrait_render.gd → tools/art/portrait_frame.py 한지·먹 틀).

@export var art: Texture2D
## 이름 위 작은 글 (예: "한산 바다 왜 수군 대장").
@export var title: String = ""
## 한 줄 대사 (목소리 없이 글만). 중간 우두머리 무리는 먼저 대사가 있는 하나의 것을 쓴다.
@export var line: String = ""
