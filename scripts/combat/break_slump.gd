class_name BreakSlump
extends RefCounted
## 무력화 동안 3D 대장 몸 (12-15 연구 안 A): 그로기 = 주저앉음 → 버팀(숨) → 일어남, 휘청 = 얕게 꺾였다 섬.
## BossBreak.open이 FROM·SECS를 남기고, EnemySprite3D.sync가 매 프레임 time()으로 "groggy" 동작 시각을 고른다.

const DATA := preload("res://data/combat/break_slump.tres")
const FROM := &"break_from"
const SECS := &"break_secs"
const KEY := "groggy"


## 무력화가 열렸다: 시작 시각·길이를 남기고, 휘청이면 머리 위 글.
static func opened(e: Enemy, secs: float, groggy: bool, d: BreakSlumpData = DATA) -> void:
	e.set_meta(FROM, EnemyAttack.now_sec())
	e.set_meta(SECS, maxf(secs, 0.01))
	if groggy:
		BossRelease.play(e, BossFallData.get_default().small)  # 기꺾: 원소 기운이 몸에서 흩어진다 (12-24)
	if groggy or GameTime.clock.is_valid() or d.plain_word == "":
		return
	if BossPilsalAnswer.answering(e):  # 답 창 동안: 푸는 법 글을 지우지 않는다 (같은 연출 자리, 12-23 재니 이만주·와키·모용희·오시와케에서 지움) — 휘청은 몸으로 보임
		return
	BigBeatCueView.stagger(e, d.plain_word, d.plain_word_time, d.plain_word_px)  # '기세를 꺾었다!' 자리, 한지빛 작게


## 휘청이 필살을 끊었다: '휘청!'·푸는 법 글 대신 까닭을 한지빛으로 (금빛은 제대로 푼 '기세를 꺾었다!' 전용). 모든 대장 공용.
static func cut(e: Enemy, d: BreakSlumpData = DATA) -> void:
	BigBeatCueView.stagger(e, d.cut_word, d.cut_word_time, d.cut_word_px)


## 지금 보일 "groggy" 동작 시각 (초). 무력화 중이 아니거나 동작이 없으면 -1.
static func time(e: Enemy, clip: Dictionary, d: BreakSlumpData = DATA) -> float:
	if clip.is_empty() or not BossBreak.broken(e) or not e.has_meta(FROM):
		return -1.0
	var secs := float(e.get_meta(SECS))
	var t := EnemyAttack.now_sec() - float(e.get_meta(FROM))
	var from := float(clip.get("from", 0.0))
	return pose_at(t, secs, from, lerpf(from, float(clip.get("hold", 0.8)), PilsalIceSink.pose(e)), e.has_meta(BossFrame.GROGGY), d)


## 순수 셈: 지난 t초, 전체 secs초, 쓰러짐 동작의 선 자세 시각 from → 주저앉은 시각 hold, 그로기인지.
static func pose_at(t: float, secs: float, from: float, hold: float, groggy: bool, d: BreakSlumpData = DATA) -> float:
	var depth := 1.0 if groggy else d.plain_depth
	var fall := minf(d.fall_time, secs * 0.4)
	var rise := minf(d.rise_time, secs * 0.4)
	var k := depth
	if t < fall:
		k = depth * ease(t / fall, 0.6)
	elif t > secs - rise:
		k = depth * clampf((secs - t) / rise, 0.0, 1.0)
	var at := lerpf(from, hold, k)
	if groggy and t >= fall and t <= secs - rise:
		at -= d.breathe * (0.5 + 0.5 * sin(TAU * d.breathe_hz * (t - fall)))  # 숨 몰아쉼
	return maxf(at, 0.0)
