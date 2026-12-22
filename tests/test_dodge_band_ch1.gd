extends GdUnitTestSuite
## 피할 틈 1장 띠 (12-22 사용자 OK, 메인 (가) 뜻 — docs/design/dodge_band.md): 보통·광폭 전·반응 0.35초, 주인 영웅 기준.
## 첫 줄 = 가장 짧은 공격 ≥ 장 값 (1장 0). 평균(+.30~+.45)은 참고: 띠 밖이어도 가장 짧은 것이 지켜지면 통과하되,
## 띠 밖인 우두머리는 REASONS에 이유 한 줄이 있어야 한다. 계산은 DodgeCalc (봇 없이 데이터·실제 판정). 결과는 [dodge-band] 줄.

const MIN_CH1 := 0.0
const BAND := Vector2(0.30, 0.45)  # 평균 참고 띠
const R35 := 1  # DodgeCalc.REACTIONS 0.35
const CH1 := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]  # 와키·갈로한·갈다합·오이당
## 평균이 띠 밖인 우두머리의 이유 (무대 id → 한 줄).
const REASONS := {
	"hansan_1592": "부채바람 세 자락의 빠른 칼 맛 — 예고는 3연만 늘이고 깃발·갈고리 늘이기로 평균 채우기는 하지 않음 (12-22 메인 가)",
	"manchuria_395": "1장에서 가장 빠듯 (평균 .18, 메인 12-22 받아들임) — 말 위 빠른 수(돌진·도끼·부채)의 기마 맛 — 가장 짧던 도끼·부채만 늘이고 돌진·내려찍기·올가미는 그대로 (12-22 메인 가)",
	"chochungdo": "느린 거인 오이당 — 12-22 메인 '건드리지 않음', 가장 짧은 것은 넉넉함",
}
const PULLED_GAP := 26.0  # 끌린 영웅은 우두머리 몸에 닿아 멈춘다 (EnemyActions: 몸 둘레 합, Player.body_radius 26)


func _line(sid: String) -> Dictionary:
	var st := DodgeBuild.stage(sid)
	var hero := DodgeBuild.home_of(st.id)
	var b := DodgeBuild.boss(st, hero, 0)
	var dist := DodgeBuild.stand(hero, b)
	var spans := DodgeBuild.span_lists(b, DodgeBuild.FRENZY_LINE, 1.0, false, 0)
	var s := DodgeCalc.summary(DodgeCalc.rows_for(b, spans, hero, 0, dist), [], hero)
	print("[dodge-band] stage=%s boss=%s hero=%s beat=%.2f%s" % [sid, b.id, hero.id, DodgeCalc.beat(b, spans, dist, 0), DodgeCalc.fmt(s)])
	return s


func test_chapter1_min_then_mean_reason() -> void:
	for sid: String in CH1:
		var s := _line(sid)
		var mean: float = s["mean"][R35]
		var lo: float = s["min"][R35]
		assert_float(lo).override_failure_message("%s 가장 짧은 %.2f" % [sid, lo]).is_greater_equal(MIN_CH1)
		if mean < BAND.x or mean > BAND.y:
			print("[dodge-band-reason] stage=%s mean=%.2f %s" % [sid, mean, REASONS.get(sid, "")])
			assert_bool(REASONS.has(sid)).override_failure_message("%s 평균 %.2f 띠 밖인데 이유 없음" % [sid, mean]).is_true()


## 와키 부채바람 세 자락 타와 타 사이 실제 초 (판 그대로 맞추기 곱·결정타까지): 한 타를 피하고 다음 타를 알아챌 시간. 12-22 전과 같게 1→2 1.21초·2→3 1.36초.
func test_waki_triple_hit_to_hit_real_seconds() -> void:
	var st := DodgeBuild.stage("hansan_1592")
	var b := DodgeBuild.boss(st, DodgeBuild.home_of(st.id), 0)
	var links := DodgeCalc.chain(_combo(b))
	assert_int(links.size()).is_equal(3)
	for i in 2:
		var x: EnemyAttackData = links[i]
		var nx: EnemyAttackData = links[i + 1]
		var t := maxf(x.recovery, x.follow_gap) + nx.windup
		print("[dodge-hit-to-hit] 부채바람 세 자락 %d→%d 틈 %.2f + 예고 %.2f = %.2f초" % [i + 1, i + 2, maxf(x.recovery, x.follow_gap), nx.windup, t])
		assert_float(t).is_greater_equal(1.0)
		assert_float(t).is_equal_approx([1.21, 1.36][i], 0.03)  # 간격 그대로 (예고만 길어짐): 2→3은 큰 마지막 타 앞 숨 고르기 (메인 12-22)


## 갈고리에 끌린 직후 첫 부채바람 세 자락를 피할 수 있다 (예고 상수가 아니라 끌린 자리에서 피할 틈으로): 영웅마다 반응 0.35초 ≥ 0.
func test_first_slash_after_pull_is_dodgeable() -> void:
	var st := DodgeBuild.stage("hansan_1592")
	for hero: HeroData in DodgeBuild.heroes():
		var b := DodgeBuild.boss(st, hero, 0)
		var dist := b.body_radius + PULLED_GAP
		var r := DodgeCalc.row(b, _combo(b), hero, 0, dist, 0, false)
		print("[dodge-after-pull] hero=%s dist=%.0f windup=%.2f exit=%.2f m35=%.2f" % [hero.id, dist, r["windup"], r["exit"], r["m"][R35]])
		assert_float(r["m"][R35]).override_failure_message("%s 끌린 뒤 첫 타 %.2f" % [hero.id, r["m"][R35]]).is_greater_equal(0.0)


func _combo(b: EnemyData) -> EnemyAttackData:
	for p: EnemyAttackData in b.patterns:
		if p and p.move_name == "부채바람 세 자락":
			return p
	return null
