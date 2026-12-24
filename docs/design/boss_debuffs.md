# 대장 디버프 기술 — 공용 틀과 대장 하나 더하는 법

12-23 사용자 "좋아! 굿", 열두 대장 모두 출시 전에. 대장마다 기술 하나를 바꿔 방해를 하나씩. 보통은 약하고 짧게, 어려움은 길고 넓게, 지옥은 정해진 수 하나와 겹쳐서.

## 틀에 이미 있는 움직임
| 종류 | 무엇 | 빠져나오기 | 코드 |
|---|---|---|---|
| TETHER | 줄에 걸려 계속 끌림 | 내닫기 한 번 → 대장이 비틀 | `BossTether`, 그림 `BossChainView` |
| SWALLOW | 뱃속에 갇힘, 안 다침 | 두드릴수록 빨리 뱉음 | `BossSwallow`, 그림 `BossSwallowView` |
| WET | 친 띠가 미끄러운 바닥으로 남음 | 나오거나 내닫기로 건넘 | `SlipField` |
| WET + `spread_width` | 물이 띠에서 넓게 번짐, 마른 자리 `dry_spots`개 | 마른 자리로, 내닫기는 그대로 | `WetDeck` (구루시마) |
| WET + `round_floor` | 내려찍은 자리(SLAM)에서 얼음이 둥글게 번짐 | 얼음 밖으로 | `IceSheet` (이만주) |
| BLIND | 화면 가장자리부터 하얘져 앞이 좁아짐 (`clear_px`) | 바람을 등지면 `back_px`만큼 넓어짐 | `Whiteout` (모용희) |

바닥·눈보라(WET·BLIND)는 맞지 않아도 깔리고, 필살이 시작되거나 대장이 쓰러지면 곧 걷힌다. 광폭 새 기술(`data/enemies/frenzy_skill/`)의 공격에도 그대로 건다.
BLIND 동안에는 어려움·지옥의 예고 숨기기(`TellShowData`)를 풀어 모든 예고가 처음부터 보인다. 봇이 읽는 곳은 `BossDebuff.floor_of(대장)`.

느려지는 바닥·독 바닥은 새로 만들지 않는다: 있는 `patch`(GroundPatchData)를 쓴다.

## 대장 하나 더하는 법
1. 대장의 적 자료(`data/enemies/<대장>.tres`)에서 바꿀 공격 하나를 고른다. 보통에도 나오는 `patterns` 안의 것이어야 한다.
2. (광폭 끌기 `frenzy_pull`에도 걸 수 있지만 거기엔 `length`·`width`·`hell_follow`가 안 걸린다.) 그 파일에 `BossDebuffData`를 하위 자료로 만들고 `kind`를 고른다. 배열은 보통·어려움·지옥 순서.
3. 공격의 `debuff`에 건다. TETHER·SWALLOW는 공격 종류를 PULL(5)로, WET은 THRUST(6)로 둔다 (띠 예고가 저절로 맞음).
4. `windup`은 0.9초 이상, 난이도로 줄이지 않는다. 띠의 길이·폭을 난이도로 바꾸려면 공격이 아니라 디버프의 `length`·`width`에.
5. 보통의 `seconds`는 1초 안팎 (WET은 바닥이 남는 3초쯤). 빗나갔을 때 때릴 틈은 공격의 `miss_recovery`.
6. 걸린 뒤 이어질 수가 있으면 `follow_up` + `follow_if_hit = true`. 보통은 하나까지, 더 있으면 `follow_min_level = 1`.
7. 지옥에서 겹칠 수 하나는 `hell_follow` (예고 0.9초 이상), 풀리기 몇 초 앞에 열지는 `overlap`의 셋째 칸.
8. 이름을 바꿨으면 `data/i18n/en/enemies.po`, 그 대장의 원소 자료 `late_moves`, 이름을 보는 시험도 같이. `word`에 빠져나오는 법을 한마디로. 글과 화살촉이 언제 뜨는지는 `HintRule` 한 곳 (`data/feel/hint_rule.tres`: 보통 늘 · 어려움 글은 처음만, 화살촉은 0.5초(짧게 묶으면 그 40%) 뒤, 처음이면 바로 · 지옥 처음 한 번만).
9. 새 움직임이 꼭 필요하면 `start · tick(끝나면 true) · clear` 셋을 가진 실행 하나를 만들고 `BossDebuff.land`와 `Kind`에 한 줄. 규칙은 거기서 다시 만들지 않는다.
10. `tests/test_boss_debuff.gd`에 그 대장 자료를 더하고, 영상은 `tools/shots/boss_debuff_clip.gd <out> <전장> <영웅> <난이도> stand-walk-free-miss`.

## 틀이 대신 지키는 규칙 (대장마다 넣지 말 것)
- 영웅에게는 한 번에 하나만. 끝나면 제어 버팀 3초라 다른 적도 같은 대장도 이어서 못 건다.
- 필살이나 디버프 동안 대장은 다른 큰 수·디버프를 시작하지 않는다. 지옥만 `hell_follow` 하나.
- 디버프가 영웅을 붙든 동안 부하는 새로 덤비지도 쏘지도 않는다 (이미 시작한 예고는 그대로). 바닥은 영웅이 미끄러지는 동안만, 1.6초까지.
- 빠져나오면 이어질 수와 이미 예고 중인 지옥의 겹치는 수까지 끊긴다.
- 삼켜진 동안과 뱉은 뒤 0.5초는 안 다친다.
