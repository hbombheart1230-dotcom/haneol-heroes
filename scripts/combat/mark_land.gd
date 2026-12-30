class_name MarkLand
extends RefCounted
## 표시(BossMark)가 영웅을 맞히는 한 대 (BossMark에서 나눔, 파일 400줄 규칙): 회피·피해·이어치기 끊기·끌기.


static func hurt(m: BossMark) -> void:
	var p := m.player
	if m._must_hidden or p == null or not is_instance_valid(p) or p.is_dead() or m._evaded and not FlankWait.back(m):
		return
	if not m.contains(p.global_position):
		return
	p.bite.dash_out()
	if p.is_dashing():
		HitLog.evade_from(m.source, p, m.big)
		return
	p.hurt_beat.from_above = m.data.shape == BossMarkData.Shape.CIRCLE  # 떨어진 포탄·돌: 무릎이 꺾인다 (그림만)
	m.hit = p.apply_hit(m.damage, &"mark")
	p.hurt_beat.from_above = false
	if m.hit:
		end_chain(m)
		if is_instance_valid(m.jaws):
			m.jaws.held()  # 다리가 언다 (그림만)
	if m.hit and m.data.pull_to_line > 0.0:  # 그림 폭 접기 (맞았을 때만 — 막기·무적이면 끌지 않음, 제어 규칙) (묵포도도 다람쥐): 띠 안 영웅을 가운데 접힌 선으로
		BossFold.pull(m)


## 늦게 닫힌 표시에 맞았다: 피했을 때만 잇는 수면 여기서 끝 (이만주 둘레 덫 → 덮치기, 12-24).
static func end_chain(m: BossMark) -> void:
	var a := m.source.attack if is_instance_valid(m.source) else null
	if a and a.state == EnemyAttack.State.RECOVER and a.data and a.data.marks == m.data and a.data.follow_if_evaded:
		a._skip_follow = true
		a.last_hit = true
		a._cooldown = maxf(a._cooldown, a.data.cooldown)
