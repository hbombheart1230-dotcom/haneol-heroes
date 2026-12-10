class_name TipData
extends Resource
## 처음 한 번 뜨는 안내 한 줄(두 줄까지). 판 안에서 처음 그 일이 올 때 위쪽 띠로 보이고, 본 것은 저장해 다시 안 뜬다.
## 글은 한국어 합쇼체, 외래어 없음, 붉은색 안 씀 (적 위험 전용).

## 저장 이름 (GameSettings.tips_seen). 한 번 정하면 바꾸지 않는다.
@export var id: StringName = &""
## 이 일이 일어났다고 알리면 뜬다 (FirstTimeTip.notify(event)).
@export var event: StringName = &""
@export_multiline var text: String = ""
## 띠가 떠 있는 시간(초).
@export var seconds: float = 4.5
## 이 일이 먼저 일어나면 이미 안 것으로 쳐서 안 띄운다 (예: 걸음 기운을 이미 써 봤다).
@export var cancel_event: StringName = &""
