class_name MusicState
extends RefCounted
## 시험 전제 도우미: 정적 음악 재생기(Feedback._music)와 겹쳐 바꾸기(_music_tween)는 판 장면이 풀려도 남는다.
## 앞 스위트가 틀어 둔 곡이 나오는 중이면 새 곡 전환이 0.6초 겹쳐 바꾸기로 늦어져, 곡을 바로 확인하는 시험이
## 혼자 돌릴 때만 통과한다 (test_vocal_off, 2026-12-01). 곡 확인 시험은 시작 때 이것으로 "재생 중인 곡 없음"을 세운다.


static func clear() -> void:
	if Feedback._music_tween != null and Feedback._music_tween.is_valid():
		Feedback._music_tween.kill()
	Feedback._music_tween = null
	var p := Feedback._music
	if p != null and is_instance_valid(p):
		p.stop()
		p.stream = null
