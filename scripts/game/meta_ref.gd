class_name MetaRef
extends RefCounted
## 노드 메타에 붙여 둔 다른 노드를 안전하게 꺼낸다 (시험판 13 PC 디버그 'Trying to cast a freed object', 폰 GLThread SIGSEGV 후보):
## 붙여 둔 노드가 먼저 풀렸는데 `get_meta(...) as 클래스`로 바꾸면 오류. Variant로 받아 is_instance_valid로 먼저 거르고,
## 풀린 것은 메타에서 지운다. 없으면 null (get_meta 기본값 없이 부르면 없을 때 오류를 찍으므로 has_meta 먼저).


## 저장해 둔 노드(멤버·속성: target·sprite·player 등)를 as 하거나 형 있는 변수에 담기 전에: 풀렸으면 null.
## 출시 엔진은 풀린 객체를 `as`로 바꾸면 SIGSEGV. 쓰기: `MetaRef.valid(e.target) as Player`.
static func valid(v: Variant) -> Object:  # 형 없음: 풀린 것을 받아야 한다
	if not is_instance_valid(v):
		return null
	return v as Object


static func live(o: Variant, key: StringName) -> Object:  # 형 없음: 풀린 것을 넘겨도 인자 형 검사에서 멈추지 않게
	if not is_instance_valid(o) or not o.has_meta(key):
		return null
	var v: Variant = o.get_meta(key)
	if not is_instance_valid(v):
		o.remove_meta(key)
		return null
	return v as Object
