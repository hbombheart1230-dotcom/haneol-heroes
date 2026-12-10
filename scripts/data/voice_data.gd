class_name VoiceData
extends Resource
## 기합 소리 (2026-12-02 사용자 OK, 대사 없음 — "으아!", "합!"): 쓰임마다 소리 묶음 이름(SoundBank kind)과 최소 간격.
## 영웅 HeroData.voice (내닫기·4타 마무리·기술·맞음·쓰러짐), 우두머리 EnemyData.voice (큰 공격 예고·광폭·쓰러짐).
## 음량은 효과음 설정(SFX 버스)을 따른다. 소리 출처: README 외부 자산 (CC0, OpenGameArt).

## 쓰임 → SoundBank kind (비면 그 쓰임은 소리 없음).
@export var lines: Dictionary = {}
## 쓰임 → 최소 간격(초). 없으면 default_gap. 맞음은 길게 (연타로 맞을 때 매번 '윽' 하지 않게).
@export var gaps: Dictionary = {}
@export var default_gap: float = 0.35
## 기합 사이 공통 간격 (쓰임이 달라도 이 안에서는 하나만: 내닫기 직후 4타 등 겹쳐 시끄럽지 않게).
@export var any_gap: float = 0.25

const META := &"voice_last"


## owner(영웅·적)가 use 기합을 낸다 (간격 안이면 안 냄). 냈으면 true.
func say(owner: Node, use: StringName, fb: Feedback = null) -> bool:
	var kind := StringName(lines.get(use, &""))
	if kind == &"" or owner == null or not is_instance_valid(owner):
		return false
	var f := fb if fb else Feedback.instance
	if f == null or not is_instance_valid(f):
		return false
	var now := Time.get_ticks_msec() / 1000.0
	var last: Dictionary = owner.get_meta(META, {})
	if now - float(last.get(use, -INF)) < float(gaps.get(use, default_gap)) or now - float(last.get(&"_any", -INF)) < any_gap:
		return false
	last[use] = now
	last[&"_any"] = now
	owner.set_meta(META, last)
	f.play(kind, 0.0)
	return true
