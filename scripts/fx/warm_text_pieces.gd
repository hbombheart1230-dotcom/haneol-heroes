class_name WarmTextPieces
extends RefCounted
## 글자 예열 목록을 조각으로 (FxWarmupLayer 시간 예산 길): 조각을 이으면 원래 글이고 순서도 그대로, 틀 사이 나누는 데만 쓴다.


## 글 목록을 per자 이하 조각으로 자른다 (조각을 이으면 원래 글, 순서도 그대로).
static func pieces(list: Array, per: int) -> Array:
	per = maxi(per, 1)
	var out: Array = []
	for t: Array in list:
		var s := String(t[1])
		while s != "":
			var piece := s.left(per)
			s = s.substr(piece.length())
			out.append([t[0], piece, t[2], t[3]])
	return out


## 숫자·쌍점뿐인 줄(피해 숫자·시계)을 앞으로 (싸움이 시작되자마자 쓰는 글자부터 데운다). 나머지 순서는 그대로.
static func digits_first(list: Array) -> Array:
	var head: Array = []
	var tail: Array = []
	for t: Array in list:
		var only := true
		for ch in String(t[1]):
			if not (ch >= "0" and ch <= "9") and ch != ":":
				only = false
				break
		(head if only else tail).append(t)
	return head + tail
