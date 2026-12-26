class_name PilsalAnswerText
extends RefCounted
## 필살 답 창의 위 띠 글 (BossPilsalAnswer에서 나눔): 안내와 남은 답 물체 수.


## 위 띠 글: 안내(난이도와 처음인지에 따라, HintRule) + 남은 답 물체 수 (count_text). 답 창 내내 (12-17 검토: 1초 만에 사라지고 영웅을 가림).
static func top_text(e: Enemy, d: PilsalAnswerData, n: int, secs: float) -> void:
	var parts: PackedStringArray = []
	if e.has_meta(BossPilsalAnswer.HINT_NOW):
		parts.append(Loc.t(d.hint))
	if d.count_text != "" and n > 0:
		parts.append(Loc.t(d.count_text) % n)
	if secs > 0.0:
		PilsalTell.word(e, parts, secs if not parts.is_empty() else 0.0, d.hint_px)  # 첫 줄은 늘 금빛 '꺾어라!' (할 일 글이 다 나온 셋째 큰 것도)


## 답 물체 하나가 꺾였다 (BossFlag.on_broken 등, 다음 틀에): 남은 수 글을 새로 쓴다.
## 지연 호출용: 약한 참조로 받아 풀린 우두머리는 건너뜀 (BossFlag.on_broken).
static func recount_ref(ref: WeakRef) -> void:
	var e: Enemy = ref.get_ref() as Enemy if ref else null
	if e:
		recount(e)


static func recount(e: Enemy) -> void:
	if e == null or not is_instance_valid(e) or not BossPilsalAnswer.answering(e):
		return
	var d := BossPilsalAnswer.data_of(e)
	if d and d.count_text != "":
		top_text(e, d, BossPilsalAnswer.left(e), float(e.get_meta(BossPilsalAnswer.UNTIL, 0.0)) - EnemyAttack.now_sec())
