class_name HeroBound
extends RefCounted
## 영웅이 지금 제 뜻대로 못 움직이나 (읽기만): 묶임 · 끌림 · 대장 디버프에 걸림 · 삼켜짐 · 날아가거나 쓰러짐.
## "꼼짝 못 하게 묶어 때리기 금지"를 묻는 한 곳 (FoePairs 협공, 메인 12-27).
## 큰 한 방에 밀리는 것은 뺀다: 내닫기로 끊을 수 있다 (CcGuard.pushing).


static func now(p: Player) -> bool:
	if p == null:
		return false
	var g := p.cc_guard
	return g.rooted() or (g.pulling() and not g.pushing()) or p.knock.active() or p.hinder.locked() or BossDebuff.held(p)
