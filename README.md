# 한얼: 영웅들 (HANEOL: HEROES)

> 역사가 전설이 된다.

한국 역사 속 위인들을 초월적인 판타지 영웅으로 재해석한 **핵앤슬래시 액션 RPG**.
수십 마리의 적을 대시와 상황 반응형 스킬로 쓸어버리는 능동적인 모바일 액션을 지향한다.

| 항목 | 내용 |
|---|---|
| 약칭 | HH |
| 장르 | 한국 역사 판타지 핵앤슬래시 액션 RPG |
| 플랫폼 | Android 우선 |
| 화면 | 세로 9:16 |
| 시점 | 2.5D 쿼터뷰 |
| 엔진 | Godot 4.7.2 + GDScript |
| 현재 단계 | P0-A 조작 프로토타입 |

세계관과 영웅 설정: [docs/scenario.md](docs/scenario.md)

## 영웅

| 영웅 | 칭호 | 역할 | 상태 |
|---|---|---|---|
| 순신 (이순신) | 푸른 해류의 검 | 근접 검사 (평타는 근접만, 빠르고 고른 연타) | P0 플레이어블 |
| 광개토 (광개토대왕) | 천둥의 정복자 | 중량급 돌진형 전사 (평타는 근접만, 느리고 길고 묵직) | 플레이어블 (임시 모델) |
| 세종 (세종대왕) | 천문의 지배자 | 원거리 마법형 (평타는 글자 원거리만, 붙은 적에게도 쏨) | 플레이어블 |
| 사임당 (신사임당) | 수묵의 술사 | 자연·소환·광역 마법형 (평타는 중거리 붓 털기 약 230px: 가로 털기 → 세로 털기 → 원으로 뿌리기) | 플레이어블 |

## 조작

버튼은 적지만, 액션의 깊이는 깊다.

| 입력 | 동작 | 상태 |
|---|---|---|
| 화면 아무 곳이나 터치·드래그 | 이동 (터치 시작점 기준, 고정 조이스틱 없음) | 구현 |
| 빠른 플릭 | 대시 — 무영보 (2회 충전, 대시 중 무적) | 구현 |
| 자동 | 기본 공격 (영웅 역할대로): 순신·광개토는 근접 사거리 안의 적만 베고 (밖이면 다가가야 한다), 세종은 글자를 쏘고, 사임당은 중거리 붓 털기. 이동 중에도 유지 | 구현 |
| 제자리 탭 연타 (한 손) | 탭마다 평타 한 타: 한 연타 동작에서 이어 자른 1·2·3타 (빠름·빠름·묵직, 3타 앞 짧은 모으기, 타마다 짧은 전진·다른 궤적, 3타는 좁고 길게 / 세종은 글자 하나·둘·큰 하나), 앞 타가 닿은 뒤 다음 탭이 끊고 들어감, 연타 사이엔 마지막 자세 유지. 넷째 탭 = 해룡참 마무리 (피해 ×0.6, 마무리 뒤 쿨타임 = 원래의 절반). 너무 빠른 탭은 0.2초 기억, 1.2초 안 치면 연계 끊김. 안 눌러도 자동 평타는 그대로 | 구현 |
| 대시 중·직후 손 떼기 (튕기며 떼면 대시+파도격) | 파도격: 대시 방향 관통 3연격 | 구현 |
| 제자리 꾹 누르기 → 이동 → 떼기 (한 손) | 해일검기: 충전 관통 물결, 이동하며 충전 | 구현 |
| 스킬 버튼 (선택, 오른쪽 위 토글로 켜기·끄기, 기본 끔) | 짧게 = 해룡참, 대시 중·직후 = 파도격, 길게 = 해일검기 | 구현 |
| 적 예고 공격을 대시로 피한 뒤 1초 안에 탭 / 대시 후 떼기 / 버튼 | 강화 반격: 넓은 범위 큰 피해·넉백·히트스톱 (최우선) | 구현 |

데스크톱에서는 마우스가 터치로 에뮬레이션된다.

## 개발 단계

| 단계 | 내용 | 상태 |
|---|---|---|
| P0-A | 조작 프로토타입: 터치 이동, 플릭 대시, 2회 충전, 터치 ID별 입력, Android APK | 구현 · Codex PASS WITH NOTES · 실기기 확인 |
| P0-B | 기본 전투: 적 30마리, 추적 AI, 자동 공격, 체력·피해, 게임오버·재시작 | 구현 · Codex PASS WITH NOTES · 실기기 확인 |
| P0-C | 상황별 스킬: 해룡참, 파도격, 해일검기, 스킬 입력 상태 머신, 이펙트 | 구현 · 검증 중 |
| P0-D | 실기기 검증: 조작·스킬·60초 생존·성능·플레이 평가 | 예정 |
| 2단계 | 전투 손맛: 적 3종·예고 공격, 대시 회피 → 1초 강화 반격, 보스 1종(3패턴), 히트스톱·효과음 | 구현 · Codex PASS (PR #5) |
| 아트 | 3D 모델을 쿼터뷰 스프라이트로 굽기 + 수묵 후처리, 한지 바닥 (임시 캐릭터) | 구현 · Codex PASS WITH NOTES (PR #7–#9) |
| 3단계 | 런 루프: 처치 경험치 → 레벨업 때 시간이 느려지고 주변에 먹 인장 3개, 대시로 낚아채 성장(3초 지나면 가장 가까운 것). 1:00·1:50 정예 처치 → 금빛 인장 큰 변형(소용돌이·물보라·세 갈래·사방 검기). 2:30 보스 처치 시 승리 | 구현 · 검증 중 |
| 4단계 (진행) | 두 번째 영웅 광개토대왕(가칭 기술: 뇌진격·벽력돌파·낙뢰·정복자의 일격, 기절·돌격 밀치기, 성장 14 + 큰 변형 4), 영웅 고르기 화면 (결과 화면 아래 띠로 바꾸기) | 구현 · 검증 중 |

P0 제외: 영웅 4인 전체, 스토리 캠페인, 수집, 장비, 성장, 서버, 광고·결제, 멀티플레이, 정식 그래픽. (성장은 사용자 결정으로 3단계에서 런 안 성장만 추가)

### 보류 항목 (나중에)
- 출시 전 3D 끄게 되면 3D 영웅 2D 시트 한 번에 다시 굽기 (12-16 사용자: 3D 영웅은 `data/live3d/<영웅>.tres`의 `sheets_frozen` — 3D 동작이 바뀌어도 시트는 그대로)
- 알려진 시험 순서 누수 (19.2d, 19.2.1에서): `test_gwanggaeto_third_pull::test_pulls_about_px_toward_the_swing`이 관련 lane 전체에서만 실패 (1.25px, 기대 20~26), 혼자는 통과. 와키자카 A의 BossPresence GameTime.stop(타격 멈춤 0.05배·예고 느림)이 GameTime의 static _stop_until_ms(실제 시간)에 남아 다음 스위트로 넘어감 — 그 시험 before()나 공용 훅에서 GameTime 멈춤 상태를 비울 것. 게임에선 보통 타격 멈춤이라 시험만의 문제
- 새 영웅 디자인(`assets/concept/redesign/heroes`, 2026-11-21)에 맞춰 나중에 따로: 입장 그림(2026-11-24 사용자 그림으로 교체됨) + 앱 아이콘(`tools/art/make_icons.py`가 입장 그림에서 자동). 광개토 이야기 첫 장면(`assets/intro/gwanggaeto/s1.png`)도 옛 디자인. 오프닝 영상은 그 뒤
- 강화 카드 그림 12개(기술에 안 묶인 체력·기본 공격·이동·대시 강화)는 기존 그림을 얹은 임시 그림. GPT 그림을 받으면 `assets/concept/upgrade_icons/`에 넣고 `tools/art/make_upgrade_icons.py` 재실행 (프롬프트: `docs/upgrade_icon_prompts.md`)

가벼운 조정·마감 항목. 핵심 단계 진행을 막지 않는다.

- 플릭 vs 더블탭 비교 옵션 (오발동 대시는 기준 상향·급가속 조건으로 1차 조정함)
- 스킬 버튼 위치·크기, 파도격 연계 시간 재조정
- 정식 패키지 ID, Android 13+ 테마 아이콘
- 전투 이펙트 에셋(Stylized 2D VFX Lite 등) 검토. 효과음·음악은 OpenGameArt CC0로 1차 적용 (Kenney는 자동 다운로드가 막혀 있음)
- 터치 이벤트 합쳐짐·프레임 끊김 시 플릭 판정 확인 (Codex 메모)
- 단독 pck에 남는 `addons/gdUnit4/plugin.cfg` 정리 (APK에는 없음)
- GitHub Actions 자동 테스트(setup-godot), 저장소 공개 범위
- 장비 (나중에): 6부위(무기·투구·상의·하의·장갑·장화) × 5등급, 공통 능력치 + 영웅별 외형, 세트 효과. 외형은 Meshy 한 덩어리 모델 한계로 몸 통째 단계 + 무기 레이어 + 등급 빛이 현실적. 지금은 영웅당 모델 하나
- 레벨업 방식 다른 대안 (지금은 인장 낚아채기 + 정예 큰 변형): 롤식 스킬 포인트 "+", 쓰는 만큼 숙련 진화
- 순신 겹물결(판 안 패 +1타) 두 번째 베기: 영웅이 반경×3보다 멀면 건너뛰는 근사라, 같은 구역에서 0.66초 안에 연달아 내닫으면 빠질 수 있다. 판·구역 세대 번호로 끊으면 정확 (0.4.5 검토 nit)
- 영문판: `card_tier.gd`·`combo_counter.gd`가 `Loc.t(Loc.t(x))`로 두 번 감싼다. 영어 결과는 열쇠가 아니라 해는 없으나 한 번으로 줄이면 깔끔 (18.2 검토 low)
- 18.5 알려진 실패 (메인 12-08): 바탕(18.1b)부터 `test_mid_boss_fights` 한산 셋, `test_cover_sim` 경복궁 사임당(오락가락). 18.5에서 고침: 싸움 시계 멈춤 시간(fight-clock-pause), 같은 공격 연속 금지를 모든 바꿔 끼우기 길에(AttackSwap), 등 뒤 알림 그리는 순서. 나중 할 일: `test_boss.gd` 이긴 판 시험·`test_difficulty::test_run_tier_follows_map_step_not_clears`가 깬 기록을 되돌리지 않음, silla_chief·waegun_commander PNG 공유 시 한쪽 --repack 막는 검사
- 시험판 '모두 열기'(`OpenAll`)를 끈 직후 결과 화면 '다시 하기'는 그 판의 영웅·전장(`hero_picked`·`stage_picked`)을 그대로 다시 시작한다. 앱을 다시 켜면 정상. 시험판 전용이라 미룸 (2026-12-08)
- 광개토 '둘러싸이면 약함' (알려진 성격, 메인 12-10): 1번 뇌진격이 앞 부채가 된 뒤(12-09 너프) 뒤 무리를 못 친다. 한산 포격선 원정 시험에서 비키다 구석에 몰려 씨앗 셋 중 둘에서 95초쯤 쓰러짐 → 그 시험에서 빼고 자기 전장(만주·요동·신라) 장치 시험으로 바꿈 (`test_hazard_sim`)
- 19.2 순신 물 그림 (12-10 메인, 19.1은 지금 모양으로 냄): 4번 칼바람 마지막 칼용 엇갈린 X 베기 그림판, 3번 울돌목 끝의 깔끔한 물결 소용돌이 고리. 붓 그림만, 판정(마무리 해일 투사체 그림 크기 = 판정)은 그대로. Codex 3회 'NEEDS WORK': 띠는 머리만 보여 초승달로 안 읽히고, 고리는 물보라처럼 읽힘
- 머리 위 이름표가 화면 끝에서 잘림 (12-10 메인, 이름 세션 Codex 그림 검토): 적이 화면 가장자리에 서면 `enemy_name_tag.gd`의 360칸 이름표가 화면 밖으로 나간다. 이름 길이와 무관한 예전 동작. 고치려면 이름표 x를 화면 안으로 당기기
- 엔진 끝날 때 double free (20.2 통합 12-14, 메인: 게임 중에도 날 수 있는 신호, 조사는 나중): `test_enemy_look`·`test_ally_summon_sim`·`test_big_beat_data`·`test_boss_draw_manchuria` 네 묶음을 한 프로세스에서 돌리면 시험은 다 통과하고 'Run dispose test resources' 뒤 `double free or corruption` / `corrupted size vs. prev_size` (종료코드 -6). 혼자·나머지 셋만은 통과. 재현 lane 49287676855 조각 2 (`gh run download 49287676855 -n gdunit-nonsim` → `shard_2/log.txt`), 처음 49283150512 조각 1. `test_ally_summon_sim`은 tiers.json sim 층으로 옮겨 따로 돌린다. 옮긴 뒤에도 전체 비시뮬 49291069479 조각 1(`test_ally_summon_sim` 없음, 184묶음)에서 같은 종료코드 -6 — 네 묶음만의 일이 아니라 큰 프로세스 끝 정리에서 나는 것으로 보임.
- 바닥 색 보정 셰이더 색 공간 의심 (요동 조사 12-15): `floor_grade.gdshader` 재질이 붙으면 값이 모두 1이어도 요동 바닥 0.25→0.10 (원 그림 밝기를 sRGB→선형으로 한 번 더 바꾼 값과 비슷, 미확인). 다른 전장 look은 이 위에서 맞춘 값이라 고치면 전 전장이 바뀜 — 지금은 중립 look만 재질 없이 그림 (`StageLook.grades_floor`). 측정 도구 `shots/yodong-dark-1215` 가지 `tools/shots/stage_dark_probe.gd`
- 같이 싸우기 3D 영웅 잔상 메모리 (20.2 통합 12-15, 메인: 지금은 안 고침): 12-11 순간이동 잔상 예열(`HeroGhostAnims`) 뒤 순신은 잔상 시트를 1장 → 4장 읽는다 (1536x2048 lossy, 메모리에선 RGBA 장당 약 12MiB → 약 +36MiB). 잔상 시트 lossy 1536x2048 → 필요 동작만 잘라 담기 검토.
- ~~필살 총량 시뮬(`test_pilsal_total_sim`, 보고용) 90분 한도 넘김 (20.2 통합 12-15, 메인: 지금은 안 고침): run 49321770958에서 12대장 × old/new 288판 중 묵포공 7씨앗에서 잘림. 대장을 두 조각으로 나눠 돌리기.~~ → **은퇴 2026-12-16 (메인 승인)**: 보고용이고 old·new 값이 같아져(boss-data e9991b79) 더 볼 것이 없음. 다 맞으면 합은 비시뮬 `test_pilsal_total`이 봄.
- 람다 붙잡은 값이 풀림 (20.7 통합 12-15, 메인: 세션 안 둠): `test_v05_stage_smoke` 대장 시뮬 중 four_garrisons_1443(4군 추장) 씨앗 23 판 안에서 "Lambda capture at index 0 was freed. Passed null instead." 2번 (run 49479033347 조각 0). GDScript 역추적이 없어 어느 람다인지는 모름 — 4군 추장 기술(사냥 덫·도약·충격파) 쪽에서 적이 지워진 뒤 불리는 콜백(타이머·트윈 connect 람다) 의심. 시험은 통과.

## 시작하기

### 요구 사항

- Godot 4.7.2 (표준판)
- APK 빌드 시: Godot 4.7.2 내보내기 템플릿, JDK 17, Android SDK (platform-tools, build-tools 35.0.1, platforms;android-35)
  - Godot 편집기 설정 `export/android/java_sdk_path`, `export/android/android_sdk_path` 지정

### 실행

Godot 4.7.2로 `project.godot`을 열고 F5.

### 테스트 (gdUnit4)

```
godot --headless --path . --import
godot --headless --path . -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode -c
```

종료 코드 0이면 전체 통과. 결과는 `reports/`에 생성된다.

#### 층으로 고르고 나눠 돌리기 (`tools/test/parallel_gdunit.py`)

전체 시험이 길다 (한 줄로 돌리면 약 33분, 컴퓨터가 바쁘면 더). 고친 것에 맞게 층을 고르고 Godot 프로세스 여러 개로 나눠 돌린다.

```
python tools/test/parallel_gdunit.py --tier <fast|related|sim|full> --shards 4 --godot <Godot 콘솔 exe>
```

| 층 | 언제 | 무엇 |
|---|---|---|
| `fast` | 그림·글·UI·조작 안내 | `tools/test/tiers.json`의 fast (약 2분) |
| `related` | 보통 고침 | 바뀐 파일(git diff `--base` 이후 + 커밋 전) 이름·`class_name`이 나오는 스위트 + fast |
| `sim` | 전투 수치·적 행동 | related + 느린 시뮬 묶음 (`HH_SLOW`·`*_sim`) |
| `full` | 베타·출시 후보 | 전부 |

- 새 스위트를 더하면 `tools/test/tiers.json`의 알맞은 층에 이름을 적는다 (없는 이름은 `tools/test/test_gdunit_lock.py`가 잡는다). 시간표 `tools/test/suite_times.json`은 `--update-times`로 갱신 (full, 실패 없을 때).
- 규칙: `build/gdunit.lock` 하나를 전체가 쥔다 — 잠겨 있으면 멈춘다 (`--wait-minutes N`이면 기다림). 한 번에 하나만 만들고 자기 pid 잠금만 지우며, 부모 셸이 죽거나 `build/gdunit.stop` 파일이 생기면 모든 조각의 Godot를 나무째 끝낸다.
- 조각마다 `APPDATA`를 따로 써 `user://` 파일이 겹치지 않는다. 결과는 `--out`(기본 `build/parallel_gdunit`)의 `shard_N/log.txt`, 합친 요약은 화면, 결정적 시뮬 줄은 `sim_lines.txt`.
- 알려진 순서 의존: `test_difficulty`와 `test_upgrade_readout`가 한 프로세스에서 `test_sejong_saimdang`보다 앞에 함께 돌면 meteor·canvas 시험이 1 HP 어긋난다(혼자 돌리면 통과, 원인 미상 — 0.4.3). `tiers.json`의 `separate`가 둘을 다른 조각에 둔다. 시험끼리 새는 전역 상태는 조각 실행에서 먼저 드러난다.
- `--dry-run`: 고른 스위트와 나누기만 본다. 도구 시험: `python -m unittest tools/test/test_gdunit_lock.py`.
- 클라우드 lane(`gdunit.yml`, `docs/ci.md`) 보내기 전 목록 검사: `python tools/test/check_lane.py --ref <가지|SHA> --only test_a,test_b [--sims none]` — 그 SHA에 `tests/<이름>.gd`가 있는지·빈 목록·도우미 파일(`*_drive` 등)을 보고, 통과하면 보낼 `gh workflow run` 줄을 찍는다(문제면 고칠 목록 + 종료 1). 도구 시험: `python -m unittest tools/test/test_check_lane.py`.

#### 셰이더 실제 GL 컴파일 (`tools/test/shader_gl_check.py`, 출시 후보 점검)

gdUnit은 headless(가짜 렌더러)라 `.gdshader`를 컴파일하지 않는다 — 0.4.2는 `enemy_live.gdshader`의 varying 선언이 `vertex()` 뒤에 있어 폰에서 한산 우두머리가 셰이더 없이 그려졌는데 시험은 모두 통과했다. 출시 후보(APK·AAB)마다 창을 띄워 실제 렌더러(gl_compatibility + opengl3, 폰과 같은 길)로 모든 셰이더를 그려 본다.

```
python tools/test/shader_gl_check.py --godot <Godot 콘솔 exe>              # 오류 0이면 종료 코드 0
python tools/test/shader_gl_check.py --godot <Godot 콘솔 exe> --self-test  # 도구가 깨진 셰이더를 잡는지
```

- `addons`·`.godot`·`android`·`build` 밖의 `.gdshader`를 모두 그린다(canvas_item은 스프라이트, spatial은 사각형). SHADER ERROR·SCRIPT ERROR가 있거나 디스크의 셰이더를 다 못 그리면 실패.
- 창이 필요하다(원격·CI 불가). 몇 초라 시험 잠금은 쓰지 않는다. 판정 시험: `python -m unittest tools/test/test_shader_gl_check.py`.


### 플레이스토어 빌드 (AAB)

1. 한 번만: `%APPDATA%\Godot\export_templates\4.7.2.stable\android_source.zip`을 `android/build/`에 풀고, `android/.build_version`에 `4.7.2.stable`을 적고, `android/build/.gdignore`를 만든다 (`android/`는 용량이 커서 깃에서 제외).
2. 업로드 서명 키는 저장소 밖 `%USERPROFILE%\.haneol-keys\`(`upload.jks`, `upload-key.txt`)에만 둔다. **따로 백업한다.**
3. 출시 후보 점검: `full` 층 시험 + `python tools/test/shader_gl_check.py --godot <exe>`(셰이더 실제 GL 컴파일 오류 0). 그다음 `powershell -ExecutionPolicy Bypass -File tools/build/export_aab_official.ps1` → `build/android/haneol-heroes.aab` (공식 4.7.2 엔진, 내보내기 설정 "Android Play (AAB)", arm64 + armeabi-v7a; `libs/release` aar를 `android_source.zip`의 공식 것으로 되돌린 뒤 내보낸다). 직접 만든 엔진으로 만들 때는 `export_aab.ps1`. versionCode는 Console에 올리기 직전에만 +1 (versionName 0.4.x 함께). 내보내기 전에 `android/build/src/main/AndroidManifest.xml`에 `android.hardware.screen.portrait` 선택사항 선언을 넣고(세로 고정이 넣는 필수 기능 때문에 Play가 기기를 거르지 않게), 끝에 `tools/build/check_aab_manifest.ps1`로 권한(허용 목록: VIBRATE·Play 결제 BILLING과 결제 라이브러리가 붙이는 INTERNET·ACCESS_NETWORK_STATE)과 필수 기능을 점검한다.
4. 스토어 대표 그래픽: `assets/store/feature_graphic_1024x500.png` (APK 제외).

### 커스텀 내보내기 템플릿 (엔진 다이어트)

릴리스 APK·AAB는 쓰지 않는 엔진 기능을 뺀 Godot 4.7.2 Android 릴리스 템플릿으로 만든다 (원격 전달 한도 30 MiB 안에 그림 자리를 남기려고).

- 프로필: `tools/build/engine/haneol_android.py` (SCons 옵션·끈 모듈과 이유), 빌드: `tools/build/build_templates.ps1`
- 결과물: `build/templates/` (깃 제외) — `android_release.apk`(내보내기 설정 "Android"의 `custom_template/release`), `godot-lib.template_release.aar`(AAB용, `export_aab.ps1`이 `android/build/libs/release/`에 복사)
- 준비 (한 번, 관리자 권한 불필요): Godot 소스 `git clone --depth 1 --branch 4.7.2-stable https://github.com/godotengine/godot.git %LOCALAPPDATA%\haneol-build\godot-4.7.2` (다른 곳이면 `HANEOL_GODOT_SRC`), `python -m pip install --user scons`, PowerShell에서 `sdkmanager "ndk;29.0.14206865"` (4.7.2 `platform/android/detect.py`가 요구하는 판)
- 다시 빌드: `powershell -ExecutionPolicy Bypass -File tools/build/build_templates.ps1` (arm64 + arm32, 이 노트북에서 오래 걸린다)
- 게임이 3D, 정규식, mp3, 네트워크, 복잡한 문자(아랍어·태국어 등) 같은 새 엔진 기능을 쓰게 되면 프로필에서 해당 모듈을 다시 켜고 템플릿을 새로 빌드한다.
- 기본 엔진으로 되돌리기: 내보내기 설정 "Android"의 `custom_template/release`를 비우고, AAB는 `android_source.zip`의 `libs/release` aar로 덮는다.

### Android APK

```
godot --headless --path . --export-debug "Android" build/android/haneol-heroes.apk
```

디버그 서명 APK(arm64-v8a, minSdk 24, targetSdk 36, 세로 고정)가 생성된다.
APK는 git에 올리지 않는다. 패키지 ID `com.haneol.heroes`는 임시값이다.

## 구조

| 경로 | 내용 |
|---|---|
| `data/heroes/*.tres` | 영웅 데이터 (능력치, 대시, 기본 공격, 단일 버튼 기술 구성) |
| `data/enemies/*.tres` | 적 데이터: 잡병(chaser), 궁수(archer, 거리 유지·화살), 중장병(heavy, 느림·단단함·큰 내려찍기), 보스(boss_general: 40초 등장, 부채꼴·돌진·충격파 순환, 처치 시 승리) |
| `scripts/data/` | 데이터 클래스: `HeroData`, `BasicAttackData`, `EnemyData` |
| `scripts/skills/` | 공통 기술 시스템: 입력 상태(`SkillInput`), 상황 판단(`SkillCaster`), 기술 기반(`SkillDef`, `SkillRun`, `SkillContext`, `SkillKit`) |
| `scripts/heroes/<영웅>/` | 영웅 전용 기술 (이순신: 해룡참, 파도격, 해일검기) |
| `scripts/input/` | 터치 ID별 이동·플릭 판정, 스킬 버튼 라우팅 |
| `scripts/player/` | 플레이어 이동·대시·피격, 대시 충전, 임시 그래픽(`PlayerView`) |
| `scripts/combat/` | 적, 생성기(최대 30), 자동 공격, 투사체, 대상 선택 |
| `scripts/game/` | 60초 생존·처치·결과, 성능 기록, 씬 연결·재시작 |
| `scripts/ui/` | HUD, 스킬 버튼 표시 |
| `scripts/fx/` | 임시 전투 이펙트 |
| `tests/` | gdUnit4 테스트 |
| `docs/scenario.md` | 세계관·영웅 기준 문서 |

**새 영웅 추가:** `scripts/heroes/<영웅>/`에 `SkillDef`를 상속한 기술 4개(탭·대시·충전·반격)를 만들고, `data/heroes/<영웅>.tres`(능력치·기본 공격·기술 구성·성장 풀)와 `data/upgrades/<영웅>.tres`·`<영웅>_major.tres`를 적은 뒤 `scenes/main.tscn`의 Main `heroes` 목록에 넣는다. 공통 코드는 바꾸지 않는다 (광개토대왕으로 확인).
**3D → 2D 스프라이트 굽기:** `godot --path . -s res://tools/bake/bake_sprites.gd` (창 모드). `.glb` 모델을 쿼터뷰 8방향 시트(`assets/sprites/<이름>/`)와 `SpriteSheetSet`으로 굽는다. 영웅 데이터의 `sprite_sheet`에 지정하면 그 스프라이트로, 비우면 수묵풍 코드 그림으로 그린다.
**AI 3D 영웅 (Meshy):** 기준 그림(`assets/concept/<영웅>/`) → 3D 생성 → 자동 뼈대 → 동작 → 굽기 → 영웅 데이터 교체를 한 번에 한다. 유료 Meshy 플랜의 API 키를 저장소 루트 `.env`에 `MESHY_API_KEY=키`로 적은 뒤 (`.env.example` 참고, `.env`는 깃 제외):
`python tools/ai3d/meshy_pipeline.py plan tools/ai3d/heroes/yi_sun_sin.json` (예상 크레딧 확인) → `... run ... --yes`. 진행 상태는 `assets/models/meshy/<영웅>/state.json`에 남아 끊겨도 이어 한다. **무료 플랜(API 없음)**은 meshy.ai 웹에서 기준 그림으로 생성 → 뼈대(Rig) → 동작을 붙여 .glb로 받은 뒤 `... import <설정> 받은.glb [동작별.glb ...]`로 굽기·적용한다 (파일 이름에 idle/run/attack 등이 들어 있으면 동작별 파일로 인식). 무료 플랜 산출물은 CC BY 4.0이라 크레딧에 "Meshy" 표기가 필요하다. 동작 목록은 `... actions <검색어>`, 오프라인 테스트는 `python -m unittest tools/ai3d/test_meshy_pipeline.py`.
**무대:** `data/stages/<무대>.tres` (`StageTheme`: 연도·이름·바닥 색·수묵 소품 밀도), `RunConfig.stage`로 고른다. 첫 무대는 395년 만주 벌판 (거란 망령 군대).
**화면 글 언어 (한국어·English):** 엔진 기본 번역(TranslationServer + gettext PO). 한국어 원문이 곧 열쇠라 한국어 화면은 번역을 거치지 않는다. 영어는 `data/i18n/en/*.po` (용어 표 `data/ui/wording_en.json`). 화면 글은 `UiStyle.text` 등 그리는 길목에서 `Loc.t()`를 지나고, 조립하는 글(`"처치 %d" % n`)은 조립 전에 틀을 `Loc.t()`로 옮긴다. 새 화면 글을 넣으면 같은 한국어를 열쇠로 PO에 한 줄 더하고 `python tools/i18n/extract_strings.py --check`(빠진 열쇠)·`python tools/i18n/check_po.py data/i18n/en/*.po`(빈 번역·자리 글자·겹침)로 본다. 영어 화면 촬영: `HH_LANG=en`으로 `tools/shots/english_shots.gd` (`tests/test_language.gd`가 영웅·전장·강화 패 이름의 빠진 번역을 잡는다). 처음 켤 때 언어 고르기(`LanguagePick`, 기기 언어로 미리 고름), 바꾸기는 설정 "언어" 줄.
**새 적 추가:** `data/enemies/<적>.tres` (행동이 다르면 전용 스크립트, 처치 경험치 `xp`).
**성장 선택지:** `data/upgrades/<영웅>.tres` (`UpgradePool` → `UpgradeDef` → `StatMod`: 대상 hero/attack/kit/tap/dash/charge/counter의 속성을 더하기·곱하기). 큰 변형은 `data/upgrades/<영웅>_major.tres` (기술 스크립트의 변형 값을 켠다). 런 규칙(경험치 곡선, 정예·보스 시각)은 `data/runs/default_run.tres`.

## 개발·검증 방식

| 역할 | 담당 |
|---|---|
| 메인 개발·통합 | Claude |
| 독립 코드 검증·테스트 | Codex |
| 설계·기술 판정 | GPT |
| 제품 책임·최종 승인 | 사용자 |

1. 새 기능은 저장소 → 플러그인·스킬 → Asset Library·오픈소스 순으로 재사용 가능성을 먼저 조사하고, 부족한 부분만 최소 구현한다.
2. Claude가 구현·테스트 후 커밋한다.
3. Codex가 해당 커밋 SHA를 별도 클론에서 독립 검증한다 (코드 검토, 테스트 실행, 결함 재현).
4. 결함은 Claude가 수정하고 새 SHA로 재검증한다.
5. Codex PASS 전에는 완료로 표시하지 않는다.

Claude 개발 스킬: 프로젝트 범위 플러그인 `godot@awesome-gamedev-agent-skills` (`.claude/settings.json`).

## 외부 자산

| 자산 | 버전 | 라이선스 | 출처 |
|---|---|---|---|
| gdUnit4 | 6.2.3 | MIT (`addons/gdUnit4/LICENSE`) | https://github.com/godot-gdunit-labs/gdUnit4 |
| Godot Google Play Billing (전체판 구매, `addons/GodotGooglePlayBilling/`, Play 결제 라이브러리 `billing-ktx:9.1.0`을 gradle이 받음) | 3.3.0 (`godot-google-play-billing.zip` 43,050바이트, sha256 `20d75623…88b18568`, 2026-12-07 받음) | MIT (`addons/GodotGooglePlayBilling/LICENSE`) | https://github.com/godot-sdk-integrations/godot-google-play-billing/releases/tag/3.3.0 — 패치 없음, 그대로 넣음. 편집기 플러그인 켬(내보내기 때 aar를 붙인다), gradle 내보내기("Android Play (AAB)")에서만 들어가고 시험 APK(gradle 끔)에는 없다 → 가짜 구매·구매 없음으로 동작 |
| (임시 효과음) | — | 자체 합성 (`scripts/fx/sfx_synth.gd`) | 엔진 AudioStreamWAV. 정식 효과음은 아트·사운드 단계에서 교체 |
| KayKit Character Pack: Adventurers (Knight·Barbarian, 임시 캐릭터) | 1.0 | CC0 (`assets/models/kaykit/LICENSE.txt`) | https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0 (Kay Lousberg) |
| KayKit Character Pack: Skeletons (Minion·Rogue·Warrior, 임시 적) | 1.0 | CC0 (`assets/models/kaykit_skeletons/LICENSE.txt`) | https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0 (Kay Lousberg) |
| 영웅 대사 컷인 누끼 `assets/ui/hero_cut/<영웅>.png` (768px, 머리~허벅지, 아래 먹 번짐) | 2026-12-09 | 사용자 제공 원화 (영웅 고르기 '고른 뒤 그림' select_art와 같은 원본, 1024×1536 흰 바탕 — 저장소 밖 `build/stage_src/hero_select_src/chosen`) | 사용자 12-09 "고른 뒤 원화를 컷인으로". `tools/art/make_hero_cutin.py` (make_hero_chosen 누끼 기준 + portrait_cutout 아래 번짐, 미리 곱한 알파로 줄임) |
| 입장 배경 `assets/ui/title_bg.png`(941×1672)·이야기 마지막 장면 `assets/intro/s5_four_heroes.png`(1024×1536)·스플래시 `assets/ui/splash.png`(앞 그림에 제목을 얹음, `tools/art/korean_title_art.py`) | 2026-11-24 (같은 날 다시 그린 판으로 교체) | 사용자 제공 그림 (사용자가 GPT로 만듦, 한지 수묵풍). 원본 그대로, 무손실 가져오기 | 사용자. 입장 화면은 제목·낙관을 화면에서 글꼴로 그린다 |
| 요동 구역 1 바닥 `assets/backgrounds/yodong_frozen_river.png` (+ `assets/concept/stages/maps/` 1024×1536 원본) | 2026-12-02 | Codex `$imagegen`(gpt-image-2)으로 사용자 ChatGPT 로그인으로 생성, 이전 그림을 구도 참고로 얼어붙은 요하 어두운 푸른 얼음·붉은 깃발 없음으로 다시 그림. 2048×3072로 늘려 씀 (`build/plan/yodong_ice/`) | 사용자 요청 |
| 광개토 3번 정복 도장 `assets/vfx/gw_seal.png` (384px, 원본 1024px 두 장 중 b안) | 2026-12-09 | Codex `$imagegen`으로 사용자 ChatGPT 로그인으로 생성 (검은 바탕·위에서 본 금빛 네모 '王' 도장·삼족오, 빨강 없음) → `tools/vfx/black_to_vfx.py one --fill`로 투명 따기 | 사용자 승인 (메인 12-09, 2·3번 둥근 원 구분) |
| 광개토 3번 정복 도장 먹 판 `assets/vfx/gw_seal_ink.png` (384px) | 2026-12-16 | 위 `gw_seal.png`를 `tools/vfx/ramp_recolor.py gw_seal.png gw_seal_ink.png tools/vfx/seal_ink_ramp.txt 0.22 0.45 1.2`로 먹 → 흰 띠 색으로 다시 칠함 (금테·붉은 속 → 먹 검정 몸·흰 테) | 사용자 12-16 광개토 색 (파랑 없이 노랑 앞, 도장 먹·흰 테) |
| 전투 붓·먹 효과 그림 `assets/vfx/brush_splat.png`·`brush_ring.png`·`brush_crescent.png`·`ink_wash.png`·`ink_wash_rect.png`·`ink_streak.png` | 2026-12-02 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 코덱스 CLI 0.166.0 그림 생성(`codex exec`, image_gen). 부탁 글·원본은 저장소 밖 `build/codex_brush/` (장부 `build/plan/codex_image_log.md`). `tools/vfx/codex_to_vfx.py`로 안개 깎기·무채색·같은 크기로 맞춤 (코드는 그대로) |
| 지휘관 공격 이펙트 왜군 벌 `assets/vfx/enemy/waegun_fx.png` (원본 `assets/concept/vfx_src/enemy/waegun_*.png`) | 2026-12-10 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 코덱스 CLI 그림 생성(`codex exec`, image_gen) 4장. 부탁 글은 저장소 밖 `build/commander_fx/prompts/`. `tools/vfx/pack_enemy_fx.py`로 안개 깎기·붉은 기 빼기·한 장 아틀라스로 담기 (aura 가운데 비움, 바닥 자국은 터짐을 어둡게) |
| 지휘관 공격 이펙트 북방 벌 (거란·여진·후연, 얼음 청록) `assets/vfx/enemy/north_fx.png` (원본 `assets/concept/vfx_src/enemy/north_*.png`) | 2026-12-10 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 왜군 벌과 같은 방법 (부탁 글 `build/commander_fx/prompts/n_*.txt`, 보라 → 얼음 청록). `pack_enemy_fx.py <폴더> north n` (붉은 기는 회색으로 뺌) |
| 지휘관 공격 이펙트 그림 속 무리 벌 (초충도·묵포도, 잎 초록) `assets/vfx/enemy/garden_fx.png` (원본 `assets/concept/vfx_src/enemy/garden_*.png`) | 2026-12-10 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 왜군 벌과 같은 방법 (부탁 글 `build/commander_fx/prompts/g_*.txt`, 풀잎 초록). `pack_enemy_fx.py <폴더> garden g` |
| 명량 구루시마 기술 효과 세트 (울돌목 소용돌이·포탄 터짐·갈고리 사슬·물보라 칼, 보라 먹) `assets/vfx/enemy/kurushima_fx.png` (원본 `assets/concept/vfx_src/enemy/kurushima_*.png`) | 2026-12-13 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 왜군 벌과 같은 방법 (부탁 글 `build/commander_fx/prompts/k_*.txt`). `pack_enemy_fx.py <폴더> kurushima k` (칸 알파·포탄 가운데 비우기는 CELL_ALPHA·CELL_HOLLOW) |
| 북방1 대장 영웅급 기술 효과 (갈로한 청록·모용희 얼음 하늘·이만주 흙빛 갈색, 묵직한 먹) `assets/vfx/enemy/{galohan,murongxi,limanju}_hero/*.png` (원본 `assets/concept/vfx_src/enemy/{galohan,murongxi,limanju}_*.png`) | 2026-12-14 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 코덱스 CLI 그림 생성 15장 (부탁 글 `build/commander_fx/prompts/{gh,my,lj}_*.txt`). `tools/vfx/cut_boss_art.py`로 알파 자르기·정사각 1024/바닥 512/띠 폭 1024·영웅 자리 터짐 가운데 비움, 모용희는 `tools/vfx/deepen_boss_art.py`로 흰빛을 짙은 얼음 쪽으로 (Codex 12-14) |
| 북방2 대장 영웅급 기술 효과 (오시와케 옥색 돌 부조·갈다합 은회색 늑대·쇠, 묵직한 먹) `assets/vfx/enemy/{oshiwake,galdahap}_hero/*.png` (원본 `assets/concept/vfx_src/enemy/{oshiwake,galdahap}_*.png`) | 2026-12-14 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 코덱스 CLI 그림 생성 10장 (부탁 글 `build/north2_fx/prompts/{o2,g2}_*.txt`, 묶기 `build/north2_fx/gen_north2.py` = commander-fx gen_north1 함수). `tools/vfx/cut_boss_art.py`로 알파 자르기·정사각 1024/바닥 512/띠 폭 1024·필살 고리·방패벽 가운데 비움 |
| 오시와케 징 울림 고리 2판 (두 줄 고리, 놋쇠 흰 가장자리) `assets/vfx/enemy/oshiwake_hero/gong_ring.png` (원본 `assets/concept/vfx_src/enemy/oshiwake_gong_ring2.png`; 1판 `oshiwake_gong_ring.png`은 원본만) · 시마즈 베기 한 획 `assets/vfx/enemy/shimazu_hero/slash.png` (원본 `…/shimazu_slash.png`, 50° 돌려 세우고 오른쪽 반에) · 소다 쓸기 반달 자국 `assets/vfx/enemy/tsushima_hero/sweep_mark.png` (원본 `…/tsushima_sweep_mark.png`, 1024로만 줄임) | 2026-12-17 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 코덱스 CLI 그림 생성 4장 (부탁 글 `build/boss_fx_light/prompts/{gong_ring,oshiwake_gong2,shimazu_slash,soda_sweep}.txt`). `tools/vfx/cut_boss_art.py … square` (징) |
| 그림 속 대장 영웅급 기술 효과 (오이당 연못 연두·죽림공 대나무 짙은 초록·묵포공 먹 포도빛, 묵직한 먹) `assets/vfx/enemy/{oidang,jungnim,mukpo}_hero/*.png` (원본 `assets/concept/vfx_src/enemy/{oidang,jungnim,mukpo}_*.png`) | 2026-12-14 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 코덱스 CLI 그림 생성 15장 (부탁 글은 저장소 밖 세션 노트 폴더 `painted_hero_fx_12-14/prompts/{od,jn,mk}_*.txt` (+ 벌 만드는 `gen_painted.py`), 북방1 부탁 글 틀 그대로 + 색 줄만 바꿈). `tools/vfx/cut_boss_art.py`로 알파 자르기·정사각 1024/바닥 512/띠 폭 1024·영웅 자리 터짐(침·연못·낫질·접기·도토리·포도) 가운데 비움 |
| 노량 시마즈 기술 효과 세트 (총 연기·쪽빛 혼불) `assets/vfx/enemy/shimazu_fx.png` (원본 `assets/concept/vfx_src/enemy/shimazu_*.png`) | 2026-12-13 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 구루시마와 같은 방법 (부탁 글 `build/commander_fx/prompts/s_*.txt`). `pack_enemy_fx.py <폴더> shimazu s` |
| 대마도 왜구 두목 기술 효과 세트 (깨진 연기 단지·바다 물보라·검푸른 옥빛 혼불) `assets/vfx/enemy/tsushima_fx.png` (원본 `assets/concept/vfx_src/enemy/tsushima_*.png`) | 2026-12-13 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 구루시마와 같은 방법 (부탁 글 `build/commander_fx/prompts/t_*.txt`). `pack_enemy_fx.py <폴더> tsushima t` |
| 요동 모용희 기술 효과 세트 (공성 먼지·찢긴 비단 깃발·얼음빛 혼불) `assets/vfx/enemy/murongxi_fx.png` (원본 `assets/concept/vfx_src/enemy/murongxi_*.png`) | 2026-12-13 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 구루시마와 같은 방법 (부탁 글 `build/commander_fx/prompts/my_*.txt`). `pack_enemy_fx.py <폴더> murongxi my` |
| 건주 이만주 기술 효과 세트 (솔잎·서리 안개·짙은 청록 혼불) `assets/vfx/enemy/limanju_fx.png` (원본 `assets/concept/vfx_src/enemy/limanju_*.png`) | 2026-12-13 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 구루시마와 같은 방법 (부탁 글 `build/commander_fx/prompts/lm_*.txt`). `pack_enemy_fx.py <폴더> limanju lm` |
| 신라 구원 오시와케 기술 효과 세트 (북소리 물결·재·자두빛 혼불) `assets/vfx/enemy/oshiwake_fx.png` (원본 `assets/concept/vfx_src/enemy/oshiwake_*.png`) | 2026-12-13 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 구루시마와 같은 방법 (부탁 글 `build/commander_fx/prompts/os_*.txt`). `pack_enemy_fx.py <폴더> oshiwake os` |
| 와키자카 영웅급 기술 그림 (칼바람 초승달·쇠사슬 갈고리·군기 꽂기 먹 튐·칼바람 고리) `assets/vfx/enemy/waki/*.png` (원본 `assets/concept/vfx_src/enemy/waki_*.png`) | 2026-12-13 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/commander_fx/prompts/wk_*.txt`); 패치 12-13: flag_burst 가운데 투명 (반지름 0.30→0.56 부드럽게, 영웅 자리 비움). 알파로 잘라 정사각 1024(바닥 자국 512)로, 쇠사슬 띠는 폭 1024. (12-13 '밝게' 판 waki_bright는 12-14 사용자 '지금' 결정으로 뺌) |
| 구루시마 영웅급 그림 (물때 포격 물기둥·뱃전 갈고리 쇠사슬·갈고리 물기) `assets/vfx/enemy/kurushima_hero/*.png` (원본 `assets/concept/vfx_src/enemy/kurushima_hero_*.png`) | 2026-12-13 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/commander_fx/prompts/kr_*.txt`). 정사각 1024, 물기둥은 가운데를 비움(반지름 36~58% 부드럽게, 불투명 75%) |
| 거인 기운 붓 획 그림 5장 (소다 `assets/vfx/enemy/soda/fire/aura_{tongue,frenzy,powder}.png` — 잔불 불 혀·광폭 화염 갈기·화약 연기, 모용희 `assets/vfx/enemy/murongxi/ice/aura_{mist,blizzard}.png` — 발밑 냉기·끊어 찍은 눈보라) (원본 `assets/concept/vfx_src/enemy/{soda,murongxi}_aura_*.png`) | 2026-12-21 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 회색 명도 붓 그림 1024x256 (부탁 글 `build/giant_aura/prompt_*.txt` — 불 혀는 적장 그림 규칙 명세 틀, 나머지 4장은 astra(gpt-6.3) 설계 원문 그대로, 설계는 노트 `giant_aura_12-20/astra_design_v1.txt`). 패치 없음 (그대로). 색은 게임에서 `shaders/aura_ramp.gdshader`가 먹 → 원소색 → 빛으로 물들임 |
| 구루시마 영웅급 기술 4개 그림 (뱃칼 베기 물살 초승달 `slash.png`·화포 포탄 터짐 `cannon.png`·젖은 포격 자국 `cannon_ground.png`) `assets/vfx/enemy/kurushima_hero/*.png` (원본 `assets/concept/vfx_src/enemy/kurushima_hero_{slash,cannon,cannon_ground}.png`) | 2026-12-14 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/kurushima_fx/prompts/ks_*.txt`, 먹 검정 + 바닷물빛 #1C878F만). 패치 12-14: 알파로 잘라 정사각 1024(바닥 자국 512), slash 좌우 뒤집기(볼록한 쪽 오른쪽)·불투명 75% (몸 위 층이라 영웅이 비쳐 보이게), cannon 가운데 투명(반지름 0.30→0.46 부드럽게). 12-13 그림 geyser·hook_band·hook_bite와 영웅급 예고 고리용 `atlas_sea.png`(=`kurushima_fx.png`)는 보라 혼불(색상 235~345°)을 바닷물빛(184°, 명도 ×0.66)으로 바꿈 (`build/kurushima_fx/recolour.py`) |
| 순신 효과 새로 손그림 (해룡참 해룡 머리 `haeryong_head_ink.png`·몸 띠 `haeryong_body_ink.png`, 파도격 큰 파도 `pado_wave_ink.png`, 칼끝 붓 띠 흰 물마루 `blade_crest.png`) `assets/vfx/yi/*.png` (원본 `assets/concept/vfx_src/hero/yi_{dragon_head,dragon_body,pado_wave,blade_crest}.png`) | 2026-12-17 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/yi_fx_art/prompts/*.txt`, 짙은 쪽빛 먹 + 흰 빛만 — 빨강·금·보라 없음, 초록 크로마 바탕). 패치 12-17: 초록 바탕 빼기(초록 − max(빨강,파랑) 25~115 부드럽게)·초록 번짐 누름, 알파로 잘라 폭 384/1024/768(물마루 512)로 줄임 (`build/yi_fx_art/convert.py`) |
| 모용희 필살 답 얼음 '燕' 도장 `assets/vfx/pilsal_ice_seal.png` (원본 `assets/concept/vfx_src/enemy/pilsal_ice_seal.png`) | 2026-12-17 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/pilsal_seals/prompt_ice_seal.txt`, 쪽빛·얼음빛만 — 보라·빨강 없음). 패치: 1254 → 384 줄임만 |
| 시마즈 필살 답 '반격' 받아침 그림 (막힌 어깨 앞 먹 벽 + 갑판 널 부채꼴) `assets/vfx/pilsal_shimazu_block.png` (원본 `assets/concept/vfx_src/enemy/shimazu_counter_block.png`) | 2026-12-20 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/pilsal_own/prompts/shi_block.txt`, 먹 검정·흙갈색·회색 물보라만 — 빨강·보라·파랑·밝은 금 없음, 투명 바탕). 패치: 1254 → 512 줄임, 맞닿은 점(0.5, 0.6) 둘레 가운데 투명 (반지름 0.14→0.30 부드럽게, 두 몸이 보이게 — 12-20 Codex) |
| 구루시마 필살 답 네 갈래 갈고리 `assets/vfx/kur_hook.png` (원본 `assets/concept/vfx_src/enemy/kur_hook.png`) | 2026-12-17 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/pilsal_own/prompts/kur_hook.txt`, 빨강·금 없음 — 12-17 '빌려 쓰지 말고'). 패치: 빈 테 잘라 256 줄임 |
| 소다 등 부서진 배 조각 (부러진 돛대·탄 돛·갈라진 널·밧줄, 틈 잉걸) `assets/live3d/tsushima_chief/wreck_back.png` (원본 `assets/concept/vfx_src/enemy/soda_wreck_back.png`) | 2026-12-20 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/soda_ship_1220/prompts/b_wreck.txt`, 그을음 검정·나무 갈색·검붉은 잉걸만 — 주황·노랑 불꽃·보라 없음, 초록 크로마 바탕). 패치: 초록 바탕 빼기(초록 − max(빨강,파랑) 0.12~0.47 부드럽게)·초록 번짐 누름, 1254 → 512 줄임. 3D 뼈(Spine02)에 판으로 붙임 (Live3DAttach) |
| 구루시마 필살 답 사슬 끊김 `assets/vfx/kur_snap.png` (원본 `assets/concept/vfx_src/enemy/kur_snap.png`) | 2026-12-17 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/pilsal_own/prompts/kur_snap.txt`, 빨강·금 없음 — 12-17 '빌려 쓰지 말고'). 패치: 빈 테 잘라 384 줄임 |
| 구루시마 필살 답 뱃전 물보라 `assets/vfx/kur_spray.png` (원본 `assets/concept/vfx_src/enemy/kur_spray.png`) | 2026-12-17 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/pilsal_own/prompts/kur_spray.txt`, 빨강·금 없음 — 12-17 '빌려 쓰지 말고'). 패치: 빈 테 잘라 384 줄임 |
| 오시와케 필살 답 신호 불화살 `assets/vfx/osh_arrow.png` (원본 `assets/concept/vfx_src/enemy/osh_arrow.png`) | 2026-12-17 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/pilsal_own/prompts/osh_arrow.txt`, 빨강·금 없음 — 12-17 '빌려 쓰지 말고'). 패치: 빈 테 잘라 512 줄임 |
| 와키 필살 마지막 타 돌진 `assets/vfx/waki_charge.png` (원본 `assets/concept/vfx_src/enemy/waki_charge.png`) | 2026-12-17 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/pilsal_own/prompts/waki_charge.txt`, 빨강·금 없음, 무겁게 — 12-17 '필살기인 만큼 멋있게'). 패치: 빈 테 잘라 1024 줄임 |
| 기본 보상 패 아이콘 2장 (약초 꾸러미 `filler_heal`·덧막기 `filler_guard`) `assets/ui/icons/upgrades/common/*.png` (원본 `assets/concept/upgrade_icons/common/*.png`) | 2026-12-15 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/filler_icons/prompts/{herb,shield}.txt`, 금·빨강 없음). 패치 12-15: 가운데 정사각 잘라 금테 안에 넣고 수묵 후처리(약), 효과 표지 없음 (`tools/art/make_filler_icons.py`) |
| 광개토 패 아이콘 '뇌진격 · 끌어모음' `assets/ui/icons/upgrades/gwanggaeto/quake_finish.png` (원본 `assets/concept/upgrade_icons/gwanggaeto/quake_finish.png`) | 2026-12-15 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 1장 (부탁 글 저장소 밖 `build/gather_icon/quake_finish.txt`, 먹·돌빛·흙빛만, 금·빨강 없음). 패치 12-15: `tools/art/make_upgrade_icons.py` 길 그대로 (가운데 정사각 → 뇌진격 금테 안·수묵), 표지 '모음'(안쪽 화살, `icon_badges.py`) |
| 갈래 간판 패 아이콘 6장 (광개토 `path_bolts`·`earth_split`, 세종 `orbit_stars`·`glyph_burst`, 사임당 `ink_splash`·`flower_bees`) `assets/ui/icons/upgrades/<영웅>/*.png` (원본 `assets/concept/upgrade_icons/<영웅>/*.png`) | 2026-12-16 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 6장 (부탁 글 저장소 밖 `build/reward_icons/prompts/*.txt`, 금·빨강 없음; 꽃벌은 Codex 검토 FIX '벌이 작아 안 읽힘'으로 `flower_bees2.txt` 큰 벌 둘). 패치 12-16: `tools/art/make_upgrade_icons.py` 길 그대로 (가운데 정사각 → 기술 테 안·수묵, 표지 '큰 변형' = 순신 '검기 폭풍'과 같음) |
| 사임당 '매화 · 꽃벌' 벌 그림 `assets/vfx/bee.png` | 2026-12-16 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/reward_icons/prompts/bee_sprite3.txt`, 흰 바탕; 1·2판은 Codex 그림 검토 FIX '작게 보면 뭉개짐'·납작한 만화풍이라 버림). 패치 12-16: 가장자리에서 흰 바탕만 채워 알파로 (날개 흰빛은 남김, 테 1px 깎고 흐림 1.2), 잘라 정사각 512 |
| 시마즈 영웅급 그림 (돌파 띠·창 방패 깨짐 고리·불판자 고리, 12-14 더함: 칼 베기 부채꼴·사지 돌파 고리·둘레 말뚝 — 쪽빛 남색 먹) `assets/vfx/enemy/shimazu_hero/*.png` (원본 `assets/concept/vfx_src/enemy/shimazu_hero_*.png`, `shimazu_{cut,siege,post}.png`) | 2026-12-13·14 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/commander_fx/prompts/sm_*.txt`). 띠는 진한 앞 70%만 잘라 1024 폭, 고리는 정사각 1024에 가운데를 비움(반지름 40~56% 부드럽게) |
| 소다 영웅급 그림 더함 (해적칼 쓸기 먹 연기 부채꼴·올가미 줄 띠, 먹 연기) `assets/vfx/enemy/tsushima_hero/{sweep,snare}.png` (원본 `assets/concept/vfx_src/enemy/soda_{sweep,snare}.png`) | 2026-12-14 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 2장 (부탁 글 `build/commander_fx/prompts/sd_{sweep,snare}.txt`). `tools/vfx/cut_boss_art.py` 정사각 1024·띠 폭 1024 |
| 대마도 소다 영웅급 그림 (연막 고리·화약 항아리 고리) `assets/vfx/enemy/tsushima_hero/*.png` (원본 `assets/concept/vfx_src/enemy/tsushima_hero_*.png`) | 2026-12-13 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 (부탁 글 `build/commander_fx/prompts/sd_*.txt`). 정사각 1024, 가운데 비움 (연기 46~62%·불투명 75%, 항아리 56~70%) |
| 중장·정예 공용 기술 그림 15서랍 16장 (칼1 내려찍기 … 원3 한 줄 띠, 회색 붓 그림 — 군대 색으로 물들임) `assets/vfx/moves/moves.png` (원본 `assets/concept/vfx_src/moves/m_*.png`) | 2026-12-13 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 코덱스 CLI 그림 생성(`codex exec`, image_gen) 16장. 부탁 글은 저장소 밖 `build/move_fx/prompts/`. `tools/vfx/pack_move_fx.py`로 안개 깎기·무채색(밝기 늘임)·한 장 아틀라스 (영웅 자리 터짐·몸 둘레 고리는 가운데 비움, 먹 속심 옅게) |
| 아군 전장 사건 모습 (판옥선·신라 기병·신기전·포연, 쪽빛 먹) `assets/vfx/ally/ally_fx.png` (원본 `assets/concept/vfx_src/ally/a_*.png`) | 2026-12-13 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 코덱스 CLI 그림 생성(`codex exec`, image_gen) 4장. 부탁 글은 저장소 밖 `build/ally_fx/prompts/`. `tools/vfx/pack_ally_fx.py`로 안개 깎기·붉은·누런 기 빼기·한 장 아틀라스로 담기 (자취·포탄 칸은 저장소 `ink_streak.png`·`brush_dot.png`) |
| 판이 움직이는 역사 장면 그림 (만주 삼족오 `samjogo.png`·먹 깃털 `ink_feather.png`, 신라 구원 고구려 원군 깃발 줄 `goguryeo_banners.png`) `assets/vfx/ally/*.png` | 2026-12-16 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 3장 (부탁 글·원본 저장소 밖 `build/setpiece_fx/prompts/{samjogo,feather,banners}.txt`, 먹 검정·쪽빛 회색만, 빨강·금 없음). 패치 12-16: 흰 바탕을 밝기로 투명하게 (먹 진한 만큼 불투명), 둘레 잘라 폭 1024·256·2048로 줄임 |
| 초충도 역사 장면 호랑나비 3색 (한지 흰 `butterfly_white.png` — 씀, 옥빛 `butterfly_jade.png`·옅은 황토 `butterfly_ochre.png` — 바꿀 안) `assets/vfx/ally/*.png` | 2026-12-16 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 3장 (부탁 글·원본 저장소 밖 `build/butterfly_fx/prompts/bf_*.txt`, 보라·빨강·금 없음). 패치 12-16: 흰 바탕을 가장자리에서 채워 투명하게(날개 안 흰빛은 그대로), 둘레 잘라 폭 256, 황토 안은 채도 ×0.55 (금빛 안 나게) |
| 머리 위 막힘 방패 `assets/ui/guard/guard_shield.png` | 2026-12-17 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 방패 1장 (두 안 중 세운 방패 b, 부탁 글·원본 저장소 밖 `build/guard_icon/prompt_b.txt`·`out/`, 빨강·보라·금 없음). 패치 12-17: 초록 바탕 키잉(`build/guard_icon/key.py`, 초록 기 빼기), 둘레 잘라 정사각 128px |
| 여러 장 효과 시트 와키 칼바람 쓸기 바람 칼날 소용돌이 `assets/vfx/flipbook/waki_gale.png` 6칸 (원본 `assets/concept/vfx_src/enemy/waki_gale_sheet2.png` — 12-18 2판: 첫 칸 칼날 끝 날카롭게·끝 칸 옅게, 1판 `waki_gale_sheet.png`은 원본만) + 흐름 지도 `waki_gale_flow.png` | 2026-12-18 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 (흐름 지도는 우리 도구로 구움) | 코덱스 CLI 그림 생성 2장 (부탁 글 `build/fx_flipbook/prompts/waki_gale{,2}.txt`, 3×2 칸·투명). `tools/vfx/flipbook_sheet.py … --cell 384 --align none --cut 30`, 흐름 `tools/vfx/flipbook_flow.py` (OpenCV Farneback, opencv-python-headless 5.1.0 Apache-2.0 — 개발 도구만, 게임에 안 들어감) |
| 와키 바람 원소 붓 획·먹 가루 `assets/vfx/enemy/waki/wind/wind_stroke.png`·`wind_dust.png`·`wind_echo.png`·`wind_streaks.png`·`wind_cut.png`·`wind_blade.png`(둘 다 12-21 wind_band로 바뀌어 지움)·`wind_blade.png` (원본 `assets/concept/vfx_src/enemy/waki_wind_{stroke,dust,streaks,cut,blade}.png`) | 2026-12-20 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 붓 그림 2장 (부탁 글 `build/waki_wind/prompts/wind_{stroke,dust}.txt`, 먹 + 회청 백, 보라·빨강·금 없음, 투명). 패치: 알파로 잘라 4px 여백, 폭 1024·512로 줄임. 획 = 먹 몸통(#0A0E12) + 안쪽 밝은 붓결 흰 줄 + 바깥 테 마른 붓털(가장자리 마스크 × 가로 줄무늬 잡음, 시드 7)으로 다시 매김. `wind_echo.png`(바람 줄 512)는 같은 획을 강철 백(176,194,200→236,242,244)으로 매긴 것 (12-20). 12-20 메인 (가): `wind_streaks.png`(비백 바람 줄 몸통, 부탁 글 `build/waki_wind/prompts/wind_streaks.txt`)·`wind_cut.png`(한 방향 바람 베임, `wind_cut.txt`) 2장 더 — 알파로 잘라 4px 여백, 폭 1024·768로 줄임, 색 손대지 않음. 12-20 메인 A: `wind_blade.png`(곧게 베는 마른 붓 한 획, `wind_blade.txt`) — 잘라 폭 1024, 먹 안쪽에 가로 줄무늬 잡음(시드 11)으로 회청 백 비백 결 ~14% 넣음. 12-20 사용자: `wind_mark.png`(바닥 자국 바람 먼지)는 새 그림 없이 저장소 `assets/vfx/scorch.png`를 밝기 따라 회청 3색(#1A2129→#5C7385→#BDCFDB)으로 다시 매기고 알파 ×0.85 (불씨 주황 뺌) |
| 구루시마 태풍 원소 그림 `assets/vfx/enemy/kurushima_hero/typhoon/typhoon_rain.png`(12-21 typhoon_rainband로 바뀌어 지움) (원본 `assets/concept/vfx_src/enemy/kurushima_typhoon_{rain,vortex}.png`, vortex는 12-21 typhoon_whirl로 바뀌어 게임에서 뺌) + 남기는 그림 회록 사본 `typhoon/{hook_band,hook_bite}.png`(12-21 typhoon_hookband·hookbite로 바뀌어 지움) (화포는 12-21 새 그림 typhoon_cannon으로) | 2026-12-20 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 (사본은 저장소 자체 그림) | Codex image_gen 2장 (부탁 글 `build/typhoon_1220/prompts/typhoon_{rain,vortex}.txt`: 비 실은 태풍 줄·위에서 본 회오리, 먹 + 회록, 청록·보라·빨강·금 없음, 투명). 패치: 알파로 잘라 4px 여백, 폭 1024·768(정사각)로 줄임, 색 손대지 않음. 회록 사본: 저장소 `kurushima_hero/*.png`의 청록 칸만 밝기 따라 회록 3색(#2B312A→#5E6B5A→#B8C2B4)으로, 나머지는 20% 탈색 (12-20 사용자 '물결을 바람으로') |
| 적장 새 그림 12-21 (사임당식): 구루시마 뱃칼 `assets/vfx/enemy/kurushima_hero/typhoon/typhoon_crescent.png` (원본 `assets/concept/vfx_src/enemy/kurushima_typhoon_crescent.png`) · 와키 3연 베기 `assets/vfx/enemy/waki/wind/wind_fan.png` (원본 `assets/concept/vfx_src/enemy/waki_fan.png`) · 구루시마 화포 `typhoon/typhoon_cannon.png` · 물때 `typhoon/typhoon_whirl.png` (원본 `assets/concept/vfx_src/enemy/kurushima_typhoon_{cannon,whirl}.png`) | 2026-12-21 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 4장 (부탁 글 `build/enemy_art_1221/prompts/{kur_crescent,waki_fan,kur_cannon,kur_whirl}.txt`, 규칙 enemy_art_rules.md 틀: 회색 먹 한 획). 패치: 알파로 잘라 4px 여백, 정사각 768, 시계 방향 90° 돌림(+x = 치는 쪽). 초승달은 밝기 따라 회록 3색(#121612→#5E6B5A→#B8C2B4)으로 물들임, 부채는 회색 그대로 감마 1.6(빛 몫 0.28→0.12, 와키 띠 waki_deep가 물들임). 화포·회오리는 돌리지 않고 768로만 줄임 (가운데 = 맞는 자리); 화포 불똥은 색상 31° 아래를 31°로 올리고 밝기 ×1.45 (빨강 → 주황, 빛 몫 0.02→0.11), 회오리는 밝기×2.6으로 회록 3색(#121612→#5E6B5A→#C4CEC0); 5~10 (2026-12-21, 스위치 '대장 원소' 켬에서만 art_swap): 와키 칼바람 고리 `assets/vfx/enemy/waki/wind/wind_gale.png`·군기 조각 `wind_flagburst.png`·갈고리 띠 `wind_hookband.png`·물림 `wind_hookbite.png`·바람 띠 `wind_band.png`(옛 `wind_stroke`·`wind_streaks`·`wind_cut` 자리를 와키 원소에서 한 장으로, 옛 `wind_streaks`·`wind_cut`은 지움), 구루시마 갈고리 띠 `typhoon/typhoon_hookband.png`·물림 `typhoon/typhoon_hookbite.png`·비바람 띠 `typhoon/typhoon_rainband.png`(옛 회록 사본 `typhoon/{hook_band,hook_bite}.png`·`typhoon_rain.png`는 지움) — Codex image_gen 8장 (부탁 글 `build/enemy_art_1221/prompts/{waki_gale,waki_flag,waki_hookband,waki_hookbite,kur_hookband,kur_hookbite,kur_rain,waki_windband}.txt`). 손질: 감마·알파로 자름·구루시마 3장은 회록 물들임 (와키 5장은 회색 명도, waki_deep 띠가 물들임) |
| 갈다합 눈 원소 그림 `assets/vfx/enemy/galdahap_hero/snow/snow_clump.png` (12-18 대장 원소 시안 `snow_clumps.png` 4칸 중 1칸, 원래 가지 `feat/boss-element-1217`) | 2026-12-21 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 덩이: 12-18 Codex image_gen 그대로 (부탁 글 `build/boss_element/prompts/`), 덩이 시트에서 2번째 칸 128px만 잘라 씀 |
| 이만주 갈색 그림 회청 사본 `assets/vfx/enemy/limanju_hero/ice/{cut,far,ground,leap,hounds}_ice.png` + 얼음 조각 `ice_shard.png` | 2026-12-21 | 저장소 자체 그림의 사본 | 원본 limanju_hero 그림의 갈색 칸만 밝기 그대로 회청 3색(#2E3640→#7F8C99→#D9E2EA)으로 (먹·모양·크기 그대로, 메인 12-21 승인). 조각 = 와키 `wind_cut.png` 회청 사본의 끝 날 부분 96px |
| 북방 눈·얼음 새 그림 `galdahap_hero/snow/{slam_snow,snow_flurry}.png`, `limanju_hero/ice/{spin_ice,ice_flurry}.png` (원본 `assets/concept/vfx_src/enemy/north_*.png`, 얼음 띠는 astra 12-21 고칠 점 1로 쐐기 파편 띠를 따로 그림) | 2026-12-21 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 회색 명도 지도 3장 (부탁 글 `build/element_north/prompt_*.txt`, enemy_art_rules 12-21 틀). 명도만 3단(먹·중간·빛)으로 고르고, 밝기 그대로 원소 3색으로 칠함 (눈 #1E2226→#9AA3AA→#F4F6F8, 얼음 #262E35→#8698A4→#ECF2F5). 고리는 가운데 기준 768, 띠는 폭 1024 |
| 갈다합 눈 튐 바닥 자국 `galdahap_hero/snow/snow_ground.png` (원본 `assets/concept/vfx_src/enemy/north_gal_ground.png`, 효과 볼륨 12-22) | 2026-12-22 | OpenAI 이용약관: 출력물은 사용자 소유, 상업 이용 가능 | Codex image_gen 회색 명도 지도 1장 (부탁 글 `build/element_north/prompt_gal_ground.txt`). 가운데 기준 768, 눈 3색으로 칠함 (#1E2226→#9AA3AA→#F4F6F8) |
| 모용희 눈보라 새 그림 `assets/vfx/enemy/murongxi_hero/blizzard/{storm,wall,hook,chop}_blizzard.png` (원본 `assets/concept/vfx_src/enemy/north_mu_*.png`) | 2026-12-21 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 회색 명도 지도 4장 (부탁 글 `build/element_north/prompt_mu_*.txt`, enemy_art_rules 12-21 틀; astra 12-21 FAIL 뒤 초승달·갈고리·성벽 다시). 명도 3단으로 고르고 밝기 그대로 눈보라 3색(#22282E→#8E9AA4→#F0F3F5). 고리 768, 띠 폭 1024. chop = 내려 베기 slam_art (공용 12-21) |
| 순신 칼바람 막타 일필휘지 한 획 `assets/vfx/yi/kalbaram_final_{a,b}.png` (가 = 한 획, 나 = 한 획 + 물 갈기 3~4결) | 2026-12-21 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 회색 명도 붓획 2장 (부탁 글·원본 저장소 밖 `build/yi_final_stroke_1221/prompts/final_{a,b}.txt`·`out/`). 패치 12-21: `to_tex.py`로 가장자리와 이어진 흰 바탕만 투명, 명도 → 쪽빛 램프, `build/yi_sd_1221/sd_tone.py`로 먹 42·색 49·빛 9%·가장자리 번짐, 채도 낮춤(먹 쪽빛), 폭 1024 |
| 순신 해룡참·울돌목·파도격 사임당 세부 판 `assets/vfx/{sea_dragon_ring,wave_band,wave}_sd.png`, `assets/vfx/yi/haeryong_{head,body}_ink_sd.png` | 2026-12-21 | 원본과 같음 (저장소 기존 그림의 손질본) | 새 그림 아님: `build/yi_sd_1221/sd_tone.py`로 모양·크기·알파 범위 그대로 밝기 순위만 먹 ~40·색 ~50·빛 ~8%로 다시 매기고(내려간 빛은 그림의 쪽빛으로), 불투명 몸 둘레 2.5~5px만 잡음 섞어 옅게 (가장자리만 번짐). 원본은 그대로 두고 순신 데이터만 바꿔 가리킴 |
| 대장 원소 획 다시 칠한 사본 `assets/vfx/enemy/element/{fire_stroke,earth_stroke,earth_dust,iron_stroke,powder_stroke}.png` (시마즈 불·갈로한 흙·오시와케 쇠·소다 화약) | 2026-12-21 | 와키 바람 획과 같음 (OpenAI 이용약관, 저장소 자체 그림의 사본) | 새 그림 없음: 저장소 `waki/wind/wind_stroke.png`·`wind_dust.png`를 밝기 따라 원소 띠로 다시 매김 (알파 그대로). 불·흙·쇠는 밝기를 뒤집어 먹 심을 밝은 심으로 (불 #FFF2CC 심 → 주황 #EB6B1A → 그을음, 흙 회백 → 황토 #9E7D52 → 먹 갈색, 쇠 회색 #9EA3AD → 먹), 화약은 먹 연기 심 + 불꽃 주황 가장자리. 보라·빨강 없음 (`tools/vfx/recolor_element.py`) |
| 여러 장 효과 시트 (해룡참 정점 흰 물 터짐 `haeryong_apex.png` 6칸, 구루시마 갈고리 박힘 먼지·갈라짐 `kur_bite.png` 6칸·튀는 조각 `kur_splinters.png` 6칸, 사슬 끊김 불꽃·갈라진 고리 `kur_snap.png` 6칸) `assets/vfx/flipbook/*.png` | 2026-12-17 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 3x2 칸 시트 (부탁 글·원본 저장소 밖 `build/fx_flipbook/prompts/{apex_burst,bite_burst,bite_splinters,chain_snap}.txt`·`out/`, 투명 바탕, 보라·빨강 없음; 물 용 머리 `dragon_head`(12-17 역할 나눔으로 뺌)·물기둥 `water_pillar`·사슬 포함 `chain_bite`는 뽑았으나 안 씀). 패치 12-17: `tools/vfx/flipbook_sheet.py`로 옅은 알파(14·30 밑) 0·정점 터짐은 알파 2.5제곱(옅은 번짐 띠 걷음), 사슬 끊김은 #00FF00 바탕을 녹색 빼기(첫 장은 흰 바탕이 불투명해 버림), 칸마다 기준점(칸 가운데) 맞춰 한 배율로 줄여 288·256px 칸 아틀라스 |
| 순신 여러 장 효과 시트 (파도격 끝 물기둥 `yi_water_pillar.png`, 울돌목·칼바람 흰 거품 터짐 `yi_foam_burst.png`, 울돌목 소용돌이 `yi_whirl.png`, 각 6칸) `assets/vfx/flipbook/yi_*.png` | 2026-12-17 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | Codex image_gen 3x2 칸 시트. 물기둥·터짐은 fx-flipbook이 뽑아 둔 것(`build/fx_flipbook/prompts/{water_pillar,apex_burst}.txt`), 소용돌이는 새로(`build/yi_flip/prompts/kalbaram_whirl.txt`), 원본 `assets/concept/vfx_src/flipbook/yi_*.png`, 보라·빨강·금 없음. 패치 12-17: 터짐은 구운 흐린 빛무리를 알파 부드러운 문턱(110~220)으로 지움, `tools/vfx/flipbook_sheet.py`로 기준점(물기둥 = 밑동, 터짐 = 무게 중심, 소용돌이 = 칸 그대로) 맞춰 320px 칸 아틀라스 |
| 광개토 뇌진격 지진 그림 (갈라짐 띠 `assets/vfx/gw/quake_crack_strip.png` 512px, 가운데 쾅 자국 `assets/vfx/gw/quake_slam_center.png` 512px; 원본 `assets/concept/vfx_src/gw/`) | 2026-12-18 | Codex `image_gen` (OpenAI 이용약관: 출력물은 사용자 소유) | 흰 바탕 빼기(가장자리에서 이은 흰 픽셀), 자국 안 흰 먼지 반투명·흙색으로 누름, 512px로 줄임 |
| 오이당 이끼 원소 그림 (획 띠 `moss_stroke.png` 1024x256, 후려치기 초승달 `moss_fan.png`, 침 터짐 조각 고리 `moss_burst.png`, 착지 기는 고리 `moss_land.png`, 각 768px) `assets/vfx/enemy/oidang/moss/`; 원본 `assets/concept/vfx_src/enemy/oidang/` | 2026-12-21 | Codex `image_gen` (OpenAI 이용약관: 출력물은 사용자 소유, 상업 이용 가능) | 회색 명도 지도로 받음 (부탁 글 `tools/vfx/prompts_element_nature/moss_*.txt`, enemy_art_rules 12-21 틀; 처음 뽑은 반시계 초승달 `moss_crescent`은 부채꼴과 안 맞아 안 씀). 패치: `tools/vfx/element_bake.py` — 명도 순위로 먹 40%·색 52%·빛 8% 나눠 탁한 올리브 띠(보라·빨강 없음)로 칠함, 흰 바탕은 밝기로 알파, 띠는 알파로 잘라 여백 4px 1024x256, 정사각은 자리 그대로 768px로 줄임 |
| 죽림공 낙엽 원소 그림 (획 띠 `leaf_stroke.png` 1024x256, 낫 고리 `leaf_reap.png` 768px, 잎 가루 `leaf_dust.png` 256x128) `assets/vfx/enemy/jungnim/leaves/`; 원본 `assets/concept/vfx_src/enemy/jungnim/` | 2026-12-21 | Codex `image_gen` (OpenAI 이용약관: 출력물은 사용자 소유, 상업 이용 가능) | 회색 명도 지도 (부탁 글 `tools/vfx/prompts_element_nature/leaf_*.txt`). 패치: `tools/vfx/element_bake.py` leaves 띠(먹 → 마른 갈색 → 황토 → 빛, 보라·빨강 없음); 잎 가루는 잘라 256x128 |
| 묵포공 벌떼 원소 그림 (획 띠 `bee_stroke.png` 1024x256, 할퀴기 발톱 세 줄 `bee_claw.png`·터짐 붓 점 `bee_burst.png` 768px, 가루 쉼표 점 `bee_dust.png` 128x64 — 띠에서 한 점 잘라냄) `assets/vfx/enemy/mukpo/bees/`; 원본 `assets/concept/vfx_src/enemy/mukpo/` | 2026-12-21 | Codex `image_gen` (OpenAI 이용약관: 출력물은 사용자 소유, 상업 이용 가능) | 회색 명도 지도 (부탁 글 `tools/vfx/prompts_element_nature/bee_*.txt`). 패치: `tools/vfx/element_bake.py` bees 띠(먹 → 탁한 호박 → 황토 → 빛, 보라·빨강 없음); 띠는 알파 문턱 0.04~0.84로 눌러 반투명 몫 0.39 |
| 경복궁 목책 그림 `assets/props/gyeongbok/palisade_rise.png`·`palisade_stand.png`·`palisade_fall.png` (솟는 중·서 있음·무너지는 중) | 2026-12-04 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 코덱스 CLI 0.166.0 그림 생성 (`codex exec`, 경복궁 소품·게임 바닥을 참고 그림으로). 후보 셋 중 사용자 '나'(껍질 통나무), 솟는 중·무너지는 중은 '나'를 참고 그림으로 한 장 더. 부탁 글·원본은 저장소 밖 `build/codex_palisade/`. 붉은·노란 테두리 얼룩·거의 투명한 점을 지우고 가로대 폭으로 배율을 맞춘 뒤 `tools/art/ink_prop.py`로 수묵 처리 (기술 그림 수묵 톤 + 원래 색 섞기·따뜻한 먹빛·종이 결·바깥 먹 번짐) |
| 2·3장 전장 패 그림 8장 `assets/ui/stage_cards/<전장 id>.png` (명량 소용돌이 판옥선·노량 북과 불화살·요동 언 성문·신라 산성 망루·대마도 불타는 왜구 배·4군6진 진터 깃대와 각궁·초충도2 가지와 사마귀·묵포도 먹 포도) | 2026-12-07 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 코덱스 CLI `codex exec` 그림 생성 (1장 패 넷 — 거북선·만주 깃발·궁문·수박 — 을 참고 그림으로), 9장 생성(묵포도 한 번 다시). 부탁 글·원본은 저장소 밖 `build/codex_cards/`. `tools/art/ink_prop.py`로 먹 마무리 후 512² 투명 바탕 가운데로. 사용자가 시안 모음을 보고 고름 (18.1) |
| 오죽헌 뜰(사임당 2, 전장 id `chochungdo2_garden`) 구역 바닥 셋 `assets/backgrounds/ojukheon_{path,yard,backyard}.png` (+ `assets/concept/stages/maps/` 1024×1536 원본)·소품 넷 `assets/props/ojukheon/` (오죽 무더기 둘·기와 담·툇마루)·전장 패 그림 `assets/ui/stage_cards/chochungdo2_garden.png` | 2026-12-07 | OpenAI 이용약관: 출력물은 사용자 소유(OpenAI가 권리 양도), 상업 이용 가능 | 코덱스 CLI `codex exec` 그림 생성 8장 (다시 그리기 0, 초충도 2 지도·경복궁 지도·패·옹기를 화풍 참고로). 부탁 글·원본은 저장소 밖 `build/codex_art/ojukheon/`. 바닥은 `tools/art/make_ojukheon_maps.py` (2배 확대), 소품·패는 `tools/art/ink_prop.py` 먹 마무리. 사용자 12-07 '오죽헌 가자' — 초충도 2 가지밭·산차조기·원추리 그림과 '가지와 사마귀' 패를 바꿈 |
| 덕온공주체 (DeogonPrincess, 게임 글꼴 하나, 궁체) | 2021-10 TTF (sha256 `35ae40e5…`) | 공공누리 제3유형: 상업 사용 가능, 출처 표시, 변경 금지 (`assets/fonts/LICENSE_DeogonPrincess.txt`) | https://hanfont.hangeul.go.kr/relaxfont/font/deokon.do (국립한글박물관·윤디자인그룹) — 원본 파일 그대로 넣음 (글자 줄이기 안 함, `tests/test_fonts.gd`가 해시 확인). 출처는 설정 → "만든 이들" 화면에 표시 (`data/credits/credits.tres`) |
| 20 Sword Sound Effects (StarNinjas, 칼 휘두름·부딪힘) | — | CC0 | https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes — 잘라 줄임 (`tools/audio/prepare_audio.py`) |
| RPG Sound Pack (artisticdude, 대시·마법·적 쓰러짐·단추, 명중 재질: 물방울·옷 스침, 큰 타격 확인음, 적 공격 예고 "스릉"·휘두름 "휙") | `rpg_sound_pack.zip` | CC0 | https://opengameart.org/content/rpg-sound-pack — 같은 방식 |
| 80 CC0 RPG SFX (rubberduck, 명중 재질: 칼·불·돌·먹(점액)·글자(보석), 적 공격: 돌 내려침·조총 철컥·활 팅, 영웅 무기: 칼 챙(blade_02·metal_02)·창 턱(wood_03)·붓 착(book_02·03)·두루마리 탁(book_04·item_wood_01)·강타 돌(stones_03)) | `80-CC0-RPG-SFX_0.zip` (2026-11-21 받음) | CC0 | https://opengameart.org/content/80-cc0-rpg-sfx — 잘라 줄임 (`tools/audio/prepare_audio.py ... mat_*`) |
| 50 CC0 Sci-Fi SFX (rubberduck, 명중 재질: 세종 번개 지지직, 적 조총 "탕": explosion_01·02를 0.85배로 낮춤) | `sci-fi-sfx.zip` (2026-11-21 받음) | CC0 | https://opengameart.org/content/50-cc0-sci-fi-sfx — shoot_02·misc_07만 잘라 씀 |
| 37 hits/punches (Independent.nu, 영웅 피격음·명중 몸통 "퍽"·정예 처치 "쿵") | `independent_nu_ljudbank-hits_and_punches.7z` (2026-11-21 받음) | CC0 | https://opengameart.org/content/37-hitspunches — hit26·hit30을 0.85배 빠르기로 낮추고 0.35초로 자름 (`tools/audio/prepare_audio.py ... hurt`). 명중 몸통 hit17·22·28·32 (0.2초), 처치 확인 hit35·hit19 (0.7배 빠르기). 영웅 창 hit12, 3타째 강타 hit35 (0.75배 빠르기, `... w_*`) |
| 전통악기 장구·꽹과리 연주 (국악 덧소리: 큰 타격 꽹과리, 정예·보스 처치 장구) | 전통악기_장구_치다_보통속도_Ver.1_MKH418_ST_192 (wrtSn=13287485), 전통악기_꽹과리_치다_연주_MKH418_ST_192 (wrtSn=13287481), 2026-11-21 받음 | 공공누리 제1유형 (출처표시, 상업·변경 가능) — 저작권자 (재)전주정보문화산업진흥원. 출처는 설정 → "만든 이들" 화면에 표시 (`data/credits/credits.tres`) | https://gongu.copyright.or.kr/gongu/wrt/wrt/view.do?wrtSn=13287485&menuNo=200020 , https://gongu.copyright.or.kr/gongu/wrt/wrt/view.do?wrtSn=13287481&menuNo=200020 — 센 한 타씩 골라 0.35·0.7초로 자름 (`tools/audio/cut_gugak.py`) |
| 소리 묶음 '새로' 효과음 변형 (2026-12-17 받음, 사용자 OK "응 받아"): 칼·살·갑옷·나무·물 맞음, 휘두름 바람, 몸 쓰러짐, 갑옷 털고 일어섬, 낮은 쿵·울림, UI 단추 — `assets/audio/sfx_rich/*.wav` 80개 중 받은 것에서 자른 60개 (서브 쿵·바람 오름·국악 변형 20개는 저장소 합성) | OpenGameArt 18묶음 + 선택 1묶음(2개): 10 Impact/Shield Blocks (StarNinjas) · 75 CC0 Breaking/Falling/Hit SFX (rubberduck) · 100 CC0 Metal and Wood SFX (rubberduck) · 40 CC0 Water Splash/Slime SFX (rubberduck) · Swishes Sound Pack (artisticdude) · Air Whoosh (pyranostudios) · 35 Wooden Cracks/Hits/Destructions (Independent.nu) · 12 Wet Towel Hitting/Falling/Punching Floor (Independent.nu) · 2 Wooden Squish/Splatter Sequences (Independent.nu) · Metal Interactions (qubodup) · Footsteps Leather/Cloth/Armor (haeldb) · Muffled Distant Explosion (NenadSimic) · Rumble FX · 52 CC0 Drums and Synths · 51 UI Sound Effects · Impact (qubodup) · 100 CC0 SFX (rubberduck) · 100 CC0 SFX #2 (rubberduck) · Medieval Sound Effects: Weapon Impacts 1/2·2/2 (medicinestorm) | CC0 (Footsteps는 OGA-BY 3.0 / CC0 둘 중 CC0) — 상업 이용·변형 가능, 표시 의무 없음 | https://opengameart.org/content/10-impactshield-blocks · /content/75-cc0-breaking-falling-hit-sfx · /content/100-cc0-metal-and-wood-sfx · /content/40-cc0-water-splash-slime-sfx · /content/swishes-sound-pack · /content/air-whoosh · /content/35-wooden-crackshitsdestructions · /content/12-wet-towel-hittingfallingpunching-floor-sounds · /content/2-wooden-squish-splatter-sequences · /content/metal-interactions · /content/footsteps-leather-cloth-armor · /content/muffled-distant-explosion · /content/rumble-fx · /content/52-cc0-drums-and-synths · /content/51-ui-sound-effects-buttons-switches-and-clicks · /content/impact · /content/100-cc0-sfx · /content/100-cc0-sfx-2 · /content/medieval-sound-effects-weapon-impacts — 원본 묶음은 깃 밖 `C:/Haneol-Heroes/build/sfx_src_1217/` (직접 주소 curl). 고침: 소리 시작을 찾아 0.15~1.4초로 자르고 재생 속도 0.6~1.25배, 모노 32 kHz, 크기는 같은 종류 지금 소리 평균 RMS에 맞춤 (`tools/audio/make_sound_rich.py` + `sound_rich.json`). 쓰는 것만 저장소에 (원본·안 쓰는 소리는 없음) |
| 국악기 합성음 북·징·편경·가야금 (기술 소리 층), 방울 (일반 보상, 2026-11-23 추가) | 저장소가 직접 합성 (녹음·외부 파일 없음), 2026-11-22 | 저장소 자산 (외부 라이선스 없음) | `tools/audio/make_gugak_synth.py` → `assets/audio/sfx/gugak_{buk,jing,pyeon,gaya,bang}_*.wav`. 실제 녹음(CC0)을 구하면 같은 이름으로 바꿔 넣는다 |
| 노랫소리 끔용 반주 8개 (`assets/audio/music/<무대>/instrumental_stage·boss.ogg`, 설정 "노랫소리" 끔일 때 판 중에만): 원곡(Suno, 사용자 Voice)에서 목소리 없는 구간(전주·간주·후주)만 잘라 한 줄로 이은 반복 곡. 분리(demucs)는 쓰지 않음 — 원음 그대로, 음량만 맞춤. 짧은 곡은 Suno 반주 판으로 같은 이름 파일을 갈아 끼울 수 있다 | 2026-11-24 | 사용자 소유 Suno 곡 (원곡 mp3는 `build/music_src/`, 깃 제외) | 구간 계획 `tools/audio/vocal_off_plan.json`, 만드는 스크립트 `tools/audio/make_vocal_off.py` (구간 찾기 기록: `build/music_work/medley.json`, 깃 제외) |
| Health, HitBoxes, HurtBoxes and HitScans | 5.0.4 + HH 패치 | MIT (`addons/health_hitbox_hurtbox/LICENSE`) | https://github.com/cluttered-code/godot-health-hitbox-hurtbox |
| 바닥 결 재질 (한산 판자·만주 풀밭·경복궁 판석: 밝기만 남긴 회색 결 층으로 가공해 바닥 그림에 곱함, `tools/art/make_grain.py`) | Poly Haven `weathered_brown_planks`·`grass_ground`·`monastery_stone_floor` 2K diffuse (2026-11-23 받음, 원본 `assets/concept/textures_src/`) | CC0 (https://polyhaven.com/license: "Our assets are all licensed as CC0", 상업 이용·변형 가능, 출처 표시 불필요) | https://polyhaven.com/a/weathered_brown_planks |
| 바닥 결 재질 (초충도 한지: 밝기만 남긴 회색 결 층으로 가공해 바닥 그림에 곱함, `tools/art/make_grain.py` → `assets/textures/grain/hanji_paper.png`) | ambientCG `Paper006` 2K-JPG Color (2026-11-23 받음, 원본 `assets/concept/textures_src/Paper006_2K-JPG_Color.jpg`) | CC0 (https://docs.ambientcg.com/license/ — 상업 이용·변형 가능, 출처 표시 불필요) | https://ambientcg.com/view?id=Paper006 |
| 초충도 병풍 그림 소품 (식물·열매·나비·잠자리를 종이 바탕에서 잘라 `assets/props/chochungdo/screen_*.png`로: `tools/art/cut_chochungdo.py`, 크기만 줄임) | 전 신사임당필 초충도(신수3550) 8폭, 국립중앙박물관 (사용자가 2026-11-23 박물관에서 받은 그림만 잘린 판, 판당 약 15MB라 **저장소에는 올리지 않고** 로컬 `assets/concept/chochungdo_src/`에만 둠) | 공공누리 제1유형 (출처 표시, 상업 이용·변형 가능; 페이지 표기 "공공누리 1유형 - 출처표시") | https://www.museum.go.kr/site/main/relic/search/view?relicId=2061 — 게임 안 표기 문구는 `docs/credits_draft.md` |
| 한산 갑판 가장자리 먹선·용머리 (귀갑문·방패판 원 무늬 띠·용머리를 선만 뽑아 겹침 그림으로 합성: `tools/art/make_hansan_edge.py`) | 『이충무공전서』 전라좌수영 귀선(1795), 일본 국립국회도서관 소장, Wikimedia Commons `Geobukseon2.jpg` (2026-11-23 받음, 원본 1425px 인쇄물 1.8MB는 `assets/concept/gwiseon_src/`에 커밋) | 퍼블릭 도메인 (Commons 파일 페이지: PD + "Public Domain Mark 1.0") | https://commons.wikimedia.org/wiki/File:Geobukseon2.jpg |
| 만주 벌판 가장자리 먹선 (산 물결·사슴·말 탄 사냥꾼·호랑이의 검은 선만 뽑아 지도 위에 한 겹, `tools/art/make_manchuria_edge.py`; 원본 사본 `assets/concept/stage_edge_src/`) | 무용총 수렵도 (고구려 5세기 벽화), 국립문화재연구원(현 국립문화유산연구원) 문화유산 지식e음 포털 공개 사진 — Wikimedia Commons `Muyongchong Suryeopdo.jpg` 경유 (Commons 출처: https://portal.nrich.go.kr/kor/filePopUpImage.do?relmenucd=617&relkey=165&fileTypeCd=364&popType=P&file_idx=203903) | 공공누리 제1유형 (출처표시, 상업 이용·변형 가능) — 게임 안 표기 문구는 `docs/credits_draft.md` | https://commons.wikimedia.org/wiki/File:Muyongchong_Suryeopdo.jpg |
| 경복궁 가장자리 먹선 (행각 마당 배치·궁성 담장 곡선의 연필 선만 뽑아 지도 위에 한 겹, 격자 종이는 제거, `tools/art/make_gyeongbokgung_edge.py`; 원본 사본 `assets/concept/stage_edge_src/`) | 북궐후원도형 (조선 말 도면, 서울대 규장각한국학연구원 소장), Wikimedia Commons `북궐후원도형.jpg` | 퍼블릭 도메인 (Commons 표기) | https://commons.wikimedia.org/wiki/File:북궐후원도형.jpg |
| Meshy API (AI 3D 생성 서비스, 개발 도구에서 호출) | openapi v1 | 유료 플랜 산출물 사용 조건은 Meshy 약관 | https://docs.meshy.ai/en/api |
| 순신 실시간 3D 모델 (Meshy 유료 플랜 산출물을 가공: 뼈대·스킨 메시, 1024² 텍스처, 동작 9개) | 2026-11-22 생성 (Meshy 작업 01a200c7·01a200c8, 동작 Idle·Run 2·Roll Dodge·Hit Reaction·Dead·Triple Combo Attack·Charged Upward Slash·Right-hand Sword Slash·Double Blade Spin) | 유료 플랜 산출물 — Meshy 약관 (원본 .glb·state.json은 저장소에 없음) | `assets/live3d/yi_sun_sin/` ← `tools/live3d/pack_model.gd`가 `assets/models/meshy/yi_sun_sin/*.glb`(gitignore)에서 만든다. 패치: LOD·그림자 메시·동작 트랙 제거, 텍스처 2048→1024 (Lanczos, VRAM 압축), 동작은 .res로 따로 |
| 한산 대장(왜군 지휘관) 실시간 3D 모델 (Meshy 유료 플랜 산출물을 가공: 뼈대·스킨 메시, 1024² 텍스처, 동작 5개) | 2026-11-23 가공 (Meshy 작업 01a2009c·01a2009e, 동작 Idle·Walk Fight Forward·Hit Reaction·Charged Spell Cast·Charged Slash) | 유료 플랜 산출물 — Meshy 약관 (원본 .glb·state.json은 저장소에 없음) | `assets/live3d/waegun_commander/` ← `tools/live3d/pack_model.gd waegun_commander`가 `assets/models/meshy/waegun_commander/*.glb`(gitignore)에서 만든다. 패치: 순신과 같음 + 공격 동작에 구운 시트의 칸 시각(times) 덧붙임 (`data/live3d/waegun_commander.tres`) |
| 만주 부족장(거란 망령) 실시간 3D 모델 (Meshy 유료 플랜 산출물을 가공: 뼈대·스킨 메시, 2048² 텍스처, 동작 5개) | 2026-11-30 가공 (Meshy 작업 01a200af·01a200b1, 동작 Idle·Walk Fight Forward·Hit Reaction·Axe Spin Attack·Reaping Swing) | 유료 플랜 산출물 — Meshy 약관 (원본 .glb·state.json은 저장소에 없음) | `assets/live3d/biryeo_chieftain/` ← `tools/live3d/pack_model.gd biryeo_chieftain` (설정은 `live3d_id`로 `data/live3d/boss_general.tres`). 패치: 대장과 같음, 텍스처는 원본 크기 무손실 (사용자 화질 우선) |
| 경복궁 추장(여진 망령) 실시간 3D 모델 (Meshy 유료 플랜 산출물을 가공: 뼈대·스킨 메시, 2048² 텍스처, 동작 5개) | 2026-11-30 가공 (Meshy 작업 01a200c2·01a200c4, 동작 Idle·Walk Fight Forward·Hit Reaction·Axe Spin Attack·Heavy Hammer Swing) | 유료 플랜 산출물 — Meshy 약관 (원본 .glb·state.json은 저장소에 없음) | `assets/live3d/jurchen_chieftain/` ← `tools/live3d/pack_model.gd jurchen_chieftain` (`data/live3d/jurchen_chieftain.tres`). 패치: 대장과 같음, 텍스처 원본 크기 무손실 |
| 초충도 개구리 장군 실시간 3D 모델 (Meshy 유료 플랜 산출물을 가공: 뼈대·스킨 메시, 2048² 텍스처, 동작 5개) | 2026-11-30 가공 (Meshy 작업 01a1f3f6·01a1f3f8, 동작 Idle·Walk Fight Forward·Hit Reaction·Axe Spin Attack·Charged Slash) | 유료 플랜 산출물 — Meshy 약관 (원본 .glb·state.json은 저장소에 없음) | `assets/live3d/cc_frog/` ← `tools/live3d/pack_model.gd cc_frog` (`data/live3d/cc_frog.tres`). 패치: 대장과 같음, 텍스처 원본 크기 무손실 |
| 한산 중간 우두머리 실시간 3D 모델 셋 (무사 대장 와타나베 = 왜군 무사 대장 모델, 조총 명수 마나베 = 철포병 모델, 북잡이 사헤에 = 북 든 졸병 웹 뼈대 모델; 뼈대·스킨 메시, 2048² 텍스처 무손실) | 2026-12-13 가공 (사용자 "추천": 중간 우두머리 = 실시간 3D) | 유료 플랜 산출물 — Meshy 약관 / 북잡이는 이 프로젝트 졸병 모델을 Meshy 웹에서 다시 뼈대 입힘 (위 북잡이 줄) | `assets/live3d/waegun_elite/`·`waegun_gunner/`·`waegun_drum_soldier/` ← `tools/live3d/pack_model.gd` (설정은 `live3d_id`로 `data/live3d/waegun_elite.tres`·`waegun_gunner_captain.tres`·`waegun_drummer.tres`; 철포병 잡몹은 구운 그림 그대로). 패치: 대장과 같음 + 공격 3D 휘두름 `l1_attack`(strike_probe), 북잡이는 굽기와 같은 뼈 소품(북·북채, `tools/bake/bone_prop.gd`)을 pack_model이 붙이고 창은 rigid hide |
| 순신 전장 정예 실시간 3D 모델 열둘 (한산 손님 사발로·아라손, 명량 도도·간·니시무라·아쇼, 노량 마치다·데라자와·가바야마·다카하시·두을비·우문타 + 같은 모델의 만주 구발; 뼈대·스킨 메시, 텍스처 2048² 무손실 상한) | 2026-12-14 가공 (사용자 "정예도 3D", 텍스처 2048 "줄여야지") | 그 굽기 작업 모델과 같음 — Meshy 약관 (원본 .glb는 저장소에 없음, 크레딧 0) | `assets/live3d/<굽기 작업>/` ← `tools/live3d/pack_model.gd` (설정은 `live3d_id`로 `data/live3d/<정예 id>.tres`, 사발로는 구발 설정 사본). 패치: 4096 원본은 무손실 2048로 줄임(작업 `live3d_max_tex`), 공격 3D 휘두름 `l1_attack`(굽기 칸 시각, 북 신호수는 strike_probe), 빈손 넷은 칼 소품 `props_weapons/katana_r·l.scn`(`tools/bake/weapon_cut.gd`, 왜군 무사 대장(waegun_elite) 모델의 칼, 캡슐 `[[-0.30,0.755,-0.02,-0.672,0.29,0.54,0.04]]`) |
| 광개토 전장 정예 실시간 3D 모델 넷 (만주 여진 뿔나팔·거란 활 정예, 요동 가두발, 신라 이와이케; 뼈대·스킨 메시, 텍스처 2048² 무손실 상한) | 2026-12-14 가공 (사용자 "정예도 3D", 텍스처 2048 "줄여야지") | 그 굽기 작업 모델과 같음 — Meshy 약관 (원본 .glb는 저장소에 없음, 크레딧 0) | `assets/live3d/<굽기 작업>/` ← `tools/live3d/pack_model.gd` (설정은 `data/live3d/<정예 id>.tres`). 패치: 순신 전장 줄과 같음 + 요동 가두발은 창 소품 `props_weapons/spear_r.scn`(`tools/bake/weapon_cut.gd`, 요동 창병(yodong_spear) 웹 모델의 창, 캡슐 `[[-0.368,0.0,0.165,-0.368,0.95,0.165,0.025],[-0.368,1.07,0.165,-0.368,1.62,0.165,0.035]]`, 775 삼각형), 신라 이와이케는 칼 소품 katana_r |
| 세종 전장 정예 실시간 3D 모델 다섯 (경복궁 고롱개, 4군 후란두·올라쿠·시랑개, 대마도 사스; 뼈대·스킨 메시, 텍스처 2048² 무손실 상한) | 2026-12-14 가공 (사용자 "정예도 3D", 텍스처 2048 "줄여야지") | 그 굽기 작업 모델과 같음 — Meshy 약관 (원본 .glb는 저장소에 없음, 크레딧 0) | `assets/live3d/<굽기 작업>/` ← `tools/live3d/pack_model.gd` (설정은 `data/live3d/<정예 id>.tres`). 패치: 순신 전장 줄과 같음, 후란두 휘두름 시각은 같은 동작(heavyhammerswing)의 사스 strike_probe 값, 사스는 칼 소품 katana_r |
| 사임당 전장 정예 실시간 3D 모델 여덟 (초충도 풀잎날, 초충도2 댓잎·뾰족이·활방아·흑산이, 묵포도 묵갑·알밤이·까망이; 뼈대·스킨 메시, 텍스처 2048² 무손실 상한) | 2026-12-15 가공 (사용자 "정예도 3D", 텍스처 2048 "줄여야지") | 그 굽기 작업 모델과 같음 — Meshy 약관 (원본 .glb는 저장소에 없음, 크레딧 0) | `assets/live3d/<굽기 작업>/` ← `tools/live3d/pack_model.gd` (설정은 `data/live3d/<정예 id>.tres`). 패치: 순신 전장 줄과 같음, 풀잎날·댓잎은 새로 굽지 않고 대장 철갑동 `assets/live3d/cc2_mantis`를 같이 씀 (같은 cc_mantis 모델, 휘두름 시각은 철갑동 l_grab), 찌르기(thrustslash) strike_probe가 튀어 뾰족이·흑산이는 굽기 작업의 시트 시각, 알밤이는 같은 동작의 사스 값 |
| 중장 전부 실시간 3D 모델 스물다섯 + 설정 사본 여덟 (1장 만주·경복궁·초충도·손님, 2장 요동·대마도·묵포도·명량, 3장 신라·4군·초충도2·노량 — 한산 셋·묵암·가토·개골옹·아다랑가·다치바나·갈로한 빼고 남은 33; 뼈대·스킨 메시, 텍스처 2048² 무손실 상한, 1024 원본 넷은 그대로) | 2026-12-15 가공 (사용자 12-13 "중간 = 3D", 메인 12-15 나머지 전장까지) | 그 굽기 작업 모델과 같음 — Meshy 약관 (원본 .glb는 저장소에 없음, 크레딧 0) | `assets/live3d/<굽기 작업>/` ← `tools/live3d/pack_model.gd` (설정은 `live3d_id`로 `data/live3d/<중장 id>.tres`). 같은 모델은 새로 굽지 않고 설정 사본: 쌍낫←풀잎날(cc2_mantis), 콩닥이←활방아(걷기 동작 뺌: 중장 걸음엔 질주 동작), 아라손 둘←아라손 정예, 파사보←고롱개, 사발로←구발, 가와무라←와타나베, 단구진 손님←단구진(같은 시트의 밝기 사본). 패치: 공격 3D 휘두름 `l1_attack`(굽기 칸 시각, 칸 시각이 없는 동작은 같은 원본의 정예 값), 뽑기 기술 묶음(`data/enemies/draw/*_mid/`)에도 같은 동작, 뿔나팔 소품 `props_horn/horn.glb`는 `assets/live3d/props/horn.glb`로 옮김 |
| 초충도 다른 폭 우두머리 사마귀 구운 시트 (1장 사마귀 모델 + 개구리 모델의 Charged Slash 동작) | 2026-12-04 다시 구움 | 유료 플랜 산출물 — Meshy 약관 (원본 .glb는 저장소에 없음) | `assets/sprites/cc2_mantis/` ← `tools/bake/jobs/cc2_mantis.json` (224px 8방향, attack2 추가). 전에는 개구리 시트를 그대로 가리켰음 |
| 왜군·비려·여진 졸병의 쓰러짐·날아감·죽음 칸 다시 구움 (160px 가장자리에서 잘리던 것: 큰 칸으로 구워 필요한 크기로 오림, 그림 밀도 같음) | 2026-12-04 | 위 시트들과 같음 | `tools/bake/widen_cells.py` → `bake_sprites.gd` (칸 크기는 시트 높이 / 8, `SpriteSheetSet.cell_size`·`enemy_rim.gdshader`) |
| 여진 궁수 v2 구운 그림 (Meshy 웹 생성 모델 + 웹 뼈대·동작, 크레딧 27) | 2026-11-23 생성 (`jurchen_archer_v2_web_meshyrig.glb`, MeshyRig 20,961면, 동작 Idle·Walking·Archery_Shot_1·Hit_Reaction_to_Waist·Dead) | Meshy 산출물 — Meshy 약관 (원본 .glb는 저장소에 없음) | `assets/sprites/jurchen_archer/` ← `meshy_pipeline.py import … --no-bake` + `bake_sprites.gd --only=jurchen_archer`. 패치: 활이 왼손 손가락·왼 정강이 뼈에 나뉘어 묶여 꺾여서 활 전체를 LeftHand에 단단히 묶음 (`bake.rigid`, 상자 셋·캡슐 둘) |
| Meshy 웹 뼈대 동작 (0크레딧) → 기존 뼈대로 옮긴 동작 (.res): 대장 돌진·땅 찍기·외침·사망, 정예 외침·사망, 영웅 넷 승리 | 2026-11-23 받음 (웹 MeshyRig 파일: Male_Head_Down_Charge·Charged_Ground_Slam·Sword_Shout·Dead·Victory 등) | Meshy 산출물 — Meshy 약관 (원본 .glb는 저장소에 없음) | `assets/live3d/<캐릭터>/anims/web_*.res` ← `tools/live3d/retarget_clip.gd` (뼈마다 기본 자세에서 돈 만큼, 엉덩이 위치는 메시 키 비율). 굽기와 3D가 같은 클립을 쓴다 (`reuse.from`) |
| 광개토 2타·3타·뇌진격 몸 동작 (사용자 12-16 동작 안 가: 올려베기·머리 위 내리치기·두 손 땅 찍기) `assets/live3d/gwanggaeto/anims/{chargedupwardslash,heavyhammerswing,chargedgroundslam}.res` | 2026-12-16 옮김 (원본 = 모용희 Meshy 동작 `assets/live3d/murongxi/anims/` 같은 이름, 크레딧 0) | Meshy 산출물 — Meshy 약관 | `tools/live3d/retarget_res.gd gwanggaeto res://assets/live3d/murongxi/model.scn <원본 .res>` (모용희 뼈대 기본 자세 → 광개토 뼈대). 구간·칸 시각표(times)는 `data/live3d/gwanggaeto.tres` |
| 순신 1·2타 동작 Double Combo Attack (Meshy 유료 API 동작, 6크레딧: #92 Double Combo Attack + #4 Attack, 쓰는 것은 #92) | 2026-11-25 생성 (Meshy 작업 01a200c8 뼈대에 붙임, `animated_extra5.glb`) | 유료 플랜 산출물 — Meshy 약관 (원본 .glb·state.json은 저장소에 없음) | `assets/live3d/yi_sun_sin/anims/doublecomboattack.res` (원본 동작 그대로 꺼냄, 자르기는 게임이) + 구운 `assets/sprites/yi_sun_sin/attack.png`·`attack2.png`. 2타 1.10~2.02초(내려베기)만 쓴다 (1타 0.37~1.10은 원본이 내리베기라 "찌르기"로 읽히지 않아 2026-11-25 예전 Weapon_Combo_1로 되돌림. 찌르기는 #240 Thrust Slash도 시험했으나 내려다보는 화면에서 준비 동작처럼 보여 탈락 — 찌르기 동작은 더 받지 않는다) |
| 한산 왜군 맞는 반응 동작 (Meshy 유료 API, 47크레딧: 뼈대 다시 넣기 4 × 5 + 동작 9 × 3) | 2026-11-25 생성 — 무사: Spin Down and Stand Up #100·Hit Reaction to Waist #171·Shot and Fall Backward #183, 정예: #100, 졸병·철포병: BeHit FlyUp #7·Dying Backwards #189 (철포병 설정에 남아 있던 Walk Forward While Shooting #234도 함께 받아짐, 쓰지 않음) | 유료 플랜 산출물 — Meshy 약관 (원본 .glb·state.json은 저장소에 없음) | 구운 `assets/sprites/waegun_{soldier,gunner,heavy,elite}/` 의 `fly`·`death`·`down`(졸병·철포병·정예)·무사 `hit` (무사 넘어짐은 판이 길어져 끔, 시트 뺌). 죽음·날아감은 몸 180° 돌려 구움 (영웅 반대쪽으로 넘어지게), 넘어짐은 넘어짐+일어남 구간만 |
| 영웅 젊은 기합 (`assets/audio/voice/{yi,gw,sj,sa}_{dash,finisher,skill}_{1,2,3}.wav` 36개, 쓰임당 셋을 돌림 — 남자 셋은 사용자가 고른 결 (2026-12-03 "B C A": 내닫기 밝은 숨, 4타 목소리 실린 하앗, 기술 힘주기), 32kHz 모노 16비트 wav) | 2026-12-03 받음 (사용자 OK): EFFORT SOUNDS (Male) — VoiceBosch (2024-05-13, wav 41개) · Female Gruntwork - 1 — PlumpDev (mp3 1개) | **CC-BY-SA 4.0** (Female Gruntwork는 본문에 CC BY 4.0이라 적었으나 라이선스 칸을 따라 BY-SA로). 고친 소리 36개도 CC-BY-SA 4.0, 저작자: VoiceBosch · PlumpDev. 같은 조건은 이 소리 파일에만 (게임 코드·다른 자산은 아님). 출처는 설정 → "만든 이들" 화면에 표시 (`data/credits/credits.tres`) | https://opengameart.org/content/effort-sounds-male-audio-pack · https://opengameart.org/content/female-gruntwork-1 · 고침: 공격 순간부터 잘라 0.15~0.35초, 음높이 -2~+5반음 (광개토·세종 내닫기는 사용자가 고른 B: 광개토 effort 04 묵직하게 -1·0·-2반음, 세종 effort 01 가볍게 +4·+3·+5반음, 2026-12-03), 150Hz 아래 걷음 (사임당은 더 젊게 250Hz, 사용자 "aa"·기술 new2; 광개토·세종 4타·기술은 사용자 말로 맞바꿈), 끝 40ms 줄임 (`tools/audio/make_voice_young.py` + `voice_young.json`, 원본은 깃 밖 `build/grunt_src/p20·p23`) |
| 영웅·우두머리 기합 소리 (`assets/audio/voice/*.wav` 중 위 36개 밖 21개 — 맞음·쓰러짐·우두머리 3종, 광폭·졸개 외침(2026-12-04)은 yelling 묶음, `tools/audio/frenzy_cry.json`; 대사 없음: 음높이·포화·자르기로 영웅마다 결을 다르게, `data/voice/*.tres`. 2026-12-03 맞음·쓰러짐·광폭·우두머리 쓰러짐은 꺼 둠. 2026-12-04 광폭 함성: 같은 yelling 묶음에서 `boss_cry_1`·`boss_taunt_1~3`·`minion_cry_1~6` 10개 — 우두머리는 3~4반음 낮추고 5반음 더 낮춘 겹·짧은 울림, 졸개는 0~2반음 낮춤, `tools/audio/make_frenzy_cry.py` + `frenzy_cry.json`) | 2026-12-02 받음: `yelling sounds.zip` · `RPG Voice Starter Pack.zip` (Cici Fyre) · `female_hurt_grunts_groans_1.ogg` · `death pain grunts.wav` · `troll-roars_0.ogg` | CC0 (1번은 OGA-BY 3.0 / CC0 둘 중 CC0) | https://opengameart.org/content/male-gruntyelling-sounds · https://opengameart.org/content/female-rpg-voice-starter-pack · https://opengameart.org/content/female-hurt-grunts-groans · https://opengameart.org/content/grunts-male-death-and-pain · https://opengameart.org/content/big-scary-troll-sounds |
| (효과음·기합 파일 형식, 2026-12-03) | — | 위 각 행의 라이선스 그대로 | 효과음·기합은 모두 32kHz 모노 16비트 wav(무압축, .import `compress/mode=0`). ogg는 play()마다 머리말을 풀어 한 번에 약 1ms(PC)가 걸려 죽음 프레임이 끊겼다. 있던 ogg를 풀어 그대로 담았다(음질 추가 손실 없음). 값이 1.0을 넘던 confirm_kill·e_heavy·w_heavy는 줄여 담고 묶음 volume_db를 그만큼 올렸다. 발소리 2개는 예전 그대로(QOA) |
| awesome-gamedev-agent-skills (`godot` 플러그인, 개발용) | — | Apache-2.0 | https://github.com/gamedev-skills/awesome-gamedev-agent-skills |
| 한산 북잡이 "북 든 졸병" (기존 왜군 졸병 3D를 Meshy 웹에 올려 새 뼈대·동작 Heavy_Hammer_Swing 0크레딧, 북·북채는 뼈 소품 `tools/bake/bone_prop.gd`로 직접 만든 3D, 창은 `rigid hide`로 지움) | 2026-11-27 | 원본은 이 프로젝트 졸병 모델(자체 산출). 웹 업로드 때 라이선스 "비공식적인" 선택, 웹 동작 라이브러리는 무료 사용 | `assets/sprites/waegun_drum_soldier/` ← `tools/bake/jobs/waegun_drum_soldier.json`로 `bake_sprites.gd --only=waegun_drum_soldier` (원본 .glb는 저장소에 없음). 패치: 공격은 내려치기, 대기·달리기 졸병과 같은 칸·스케일. 초충도 쇠똥벌레 북잡이는 그대로 |
| 명량 적 7종 구운 그림 (Meshy 커뮤니티 모델 7개: 4 Samurai Warrior in Red Armor · 5 Samurai Inferno · 6 Warrior in Shadows · 38 skull ninja · 39 dark ninja · 41 Crimson Ronin · 56 Japanese ashigaru) | 2026-12-03~04 가공 (웹 올리기·MeshyRig 뼈대, 크레딧 0) | CC0 (내려받을 때 확인; 가공본을 올릴 때 Meshy 라이선스 설정은 비공개) | https://www.meshy.ai/ko/posts/019afb36-a568-7819-927f-ab809c2e1dab , https://www.meshy.ai/ko/posts/0198f2c3-ec32-759e-bd61-c6906cf618f6 , https://www.meshy.ai/ko/posts/019ae594-87bc-7c35-b539-7f8acaf13fed , https://www.meshy.ai/ko/posts/0195aa92-3475-7615-9a55-918ebbc4462f , https://www.meshy.ai/ko/posts/01974270-e567-76b1-bc3b-6c3710d515fe , https://www.meshy.ai/ko/posts/019ea875-9d7b-76ba-8b88-3294793d1f70 , https://www.meshy.ai/ko/posts/019e7f14-ffca-74e8-86d5-3a4a4b19557e → `assets/sprites/myeong_*/` (`tools/bake/make_myeong_jobs.py`). 패치: 면 줄이기·텍스처 1024 (`tools/art/shrink_glb.gd`, 56은 받침 떼기), 도포·칼집을 몸통에 묶기 (`tools/bake/skin_tighten.gd`), 창을 오른손에 묶기, 동작은 한산 왜군 것을 뼈 방향 맞춰 옮김. 원본 .glb는 저장소에 없음 |
| 노량 적 7종 구운 그림 (Meshy 커뮤니티 모델 7개: 3 Ornate Samuraiwarrior · 37 Lanternblade Samurai · 40 Crimson Shadow Assassin · 49 samouraï ninja · 52 Ironclad Ronin · 58 Low-Poly Samuraiwarrior · 69 Armored Ashigaru) | 2026-12-04 가공 (웹 올리기·MeshyRig 뼈대, 크레딧 0) | CC0 (내려받을 때 확인; 가공본을 올릴 때 Meshy 라이선스 설정은 비공개) | https://www.meshy.ai/ko/posts/019fa3cd-7e4b-76ab-8097-faacc1ceaeec , https://www.meshy.ai/ko/posts/01a1f33b-dda7-718d-be82-575cc95c51a0 , https://www.meshy.ai/ko/posts/019f3beb-2aae-74ee-84d2-02fd486c2524 , https://www.meshy.ai/ko/posts/samourai-ninja-01a01104-eb06-7f2a-9633-a556e4f1ad85 , https://www.meshy.ai/ko/posts/Ironclad-Ronin-01a00ff9-2f60-732e-970e-3808d2955352 , https://www.meshy.ai/ko/posts/019fa3cd-bac4-7fa3-9e41-76925447068e , https://www.meshy.ai/ko/posts/019ce323-5eed-7ace-bc5d-2ebbef5739d8 → `assets/sprites/noryang_*/` (`tools/bake/make_noryang_jobs.py`). 패치: 면 줄이기·텍스처 1024 (`tools/art/shrink_glb.gd`, 58은 받침·풀 떼기), 도포·칼집을 몸통에 묶기, 69의 언월도·칼을 두 손에 묶기 (`tools/bake/rigid_weapon.gd`), 58의 총구를 쏠 때 앞쪽 수평으로 (`tools/bake/level_weapon.gd`), 3(시마즈)은 검은 옻칠·금 장식으로 다시 칠함 (`tools/bake/recolor.gdshader`), 동작은 한산 왜군 것을 뼈 방향 맞춰 옮김. 원본 .glb는 저장소에 없음 |
| 방패병 4종 구운 그림 (KayKit Adventurers `Knight.glb`의 Rectangle_Shield·Round_Shield) | 2026-12-04 (저장소에 있던 KayKit 1.0) | CC0 | https://kaylousberg.itch.io/kaykit-adventurers → `assets/sprites/shield_*/` (`tools/bake/make_shield_jobs.py`, `tools/bake/shield_prop.gd`). 패치: 나무 결 칠, 몸 앞에 똑바로 세움; 몸은 명량 창병(56)·노량 갑주 보병(69, 왼손 언월도 지움)·여진 졸병·비려 졸병 |
| 왜구 궁수 구운 시트 (노량 갑주 보병 69 모델에서 긴 무기를 지우고 코드로 만든 활을 손에, 활쏘기는 여진 궁수 동작) | 2026-12-04 | 몸: Meshy 커뮤니티 69 Armored Ashigaru — CC0 (https://www.meshy.ai/ko/posts/019ce323-5eed-7ace-bc5d-2ebbef5739d8). 동작: 여진 궁수 (Meshy 산출물 — Meshy 약관). 활: 직접 만듦 | `assets/sprites/tsushima_archer/` ← `tools/bake/make_wako_jobs.py` + `tools/bake/shield_prop.gd` ("bow") |
| 전장·우두머리·메뉴 노래 (`assets/audio/music/` 네 전장 구간·boss·menu) — 전통 아리랑 가락 등에 가사를 붙인 곡, 목소리는 사용자(Suno Voice) | 2026-11-20~24 | Suno 유료 플랜 산출물 — Suno 약관 | 프롬프트·구간 `docs/song_prompts.md`, 원곡 `build/music_src/` (깃 제외) |
| 오프닝 영상 `assets/video/opening.ogv` | 2026-11-30 | Google Gemini 생성물 (보이는 표시 그대로) | 사용자. Theora로 바꾸고 소리 뺌 |
| 예고 소리 `assets/audio/sfx/tell_*.ogg` 7개·발소리 `step_*.wav` | 2026-12-01~02 | 저장소 직접 합성 (새 외부 녹음 없음) | 예고 소리는 저장소 합성 북·징(`gugak_buk`·`gugak_jing`)을 가공 + 합성, 발소리는 `scripts/fx/sfx_synth.gd` |
| 이야기 그림 `assets/intro/` | 2026-11 | OpenAI 이용약관 (출력물 사용자 소유). 영웅별 장면 20장의 도구: TODO 사용자 확인 | 사용자 |
| 전장 지도 `assets/backgrounds/` 1장 네 전장 (가림 마스크는 지도에서 코드로) | 2026-11-20~ | 사용자 GPT 생성물. 만주·경복궁·초충도 구역 2·3의 도구: TODO 사용자 확인 | 사용자. 원본 `assets/concept/stages/maps/`, `tools/art/make_backgrounds.py` |
| 전장 소품 `assets/props/` — 만주 벌판 소품·문·결계·거미줄 | 2026-11~12 | 사용자 GPT 그림에서 오림 | 사용자, `tools/art/cut_props.py` 등 |
| 전장 소품 `assets/props/` — 한산·경복궁·초충도 소품판에서 오린 것 (초충도 병풍·경복궁 목책 제외) | 2026-11-19 | 그림판을 만든 도구: TODO 사용자 확인 | 원본 `assets/concept/stages/*_props.png` |
| 기술 아이콘·강화 패 `assets/ui/icons/` | 2026-11~12 | 사용자 GPT 원화·그림판 + 기존 그림에서 코드로. 순신 기술 아이콘의 도구: TODO 사용자 확인 | `tools/art/make_upgrade_icons.py` |
| 영웅 고르기 그림 `assets/ui/heroes/`·초상 `assets/ui/portraits/`·앱 아이콘 `assets/ui/icon/` | 2026-11~12 | 원화를 만든 도구: TODO 사용자 확인. 초상은 우리 3D 모델에서 | 사용자 원화, `tools/art/make_portraits.py`·`make_hero_chosen.py` |
| 전투 효과 그림 `assets/vfx/` (붓 6장 줄 제외) | 2026-11~12 | OpenAI 생성물(사용자 GPT·코덱스) + 저장소 코드 생성 (OpenAI 이용약관: 출력물 사용자 소유) | `tools/vfx/`, `tools/art/` |
| 영웅 4인 구운 그림·실시간 3D (`assets/sprites/`·`assets/live3d/`의 yi_sun_sin·gwanggaeto·sejong·shin_saimdang) | 2026-11-22~ | Meshy 유료 플랜 산출물 — Meshy 약관 (원본 .glb는 저장소에 없음). 2026-11-24 뒤 받은 것의 유료 증빙: TODO 사용자 확인 | 원화 사용자 GPT, `tools/ai3d/heroes/*.json`, `tools/bake/jobs/*.json` |
| 1장 적 구운 그림·3D (왜군·비려·여진·초충도 `assets/sprites/`·`assets/live3d/`) | 2026-11-19~ | Meshy 유료 플랜 산출물 — Meshy 약관 (원본 .glb는 저장소에 없음). 2026-11-24 뒤 받은 것의 유료 증빙: TODO 사용자 확인 | `tools/bake/jobs/*.json` |
| 임시 아이콘 `icon.svg` | — | 저장소 직접 그림 | — |
| 0.5 전장 노래 (`assets/audio/music/v05/`, `common/` — `common/`은 아직 안 써서 내보내기에서 뺌) | 2026-12-01 | Suno 유료 플랜 산출물 — Suno 약관 — 만들 때 유료·내려받은 방법: TODO 사용자 확인 | 곡 번호 `build/music_src/v05/suno_ids.txt` (깃 제외) |
| 0.5 전장 지도 `assets/backgrounds/` (요동 1구역 줄 제외) | 2026-11-30 | 사용자 생성 그림. 도구(명량 3장은 만든 이 포함): TODO 사용자 확인 | 원본 `assets/concept/stages/maps/` |
| 명량·노량 1구역 소품 `assets/props/myeongnyang/`·`noryang/` | 2026-12 | 위 0.5 전장 지도에서 오림 | `tools/`의 소품 자르기 |
| 신라 나무 방패 `assets/sprites/silla_wood_shield/` | 2026-12-04 | 한산 소품 그림에서 오림 (위 소품판 줄과 같음) | `assets/props/hansan/shields.png` |
| 4군 6진 사냥개 늑대 구운 시트 ('Lobo' by Zazgul, Meshy 커뮤니티, 원본 3,023,758면 → 188,984 삼각형으로 줄임 `tools/art/decimate_glb.gd` + Meshy v2 네 발 뼈대·걷기·뛰기 동작) | 2026-12-08 받음(0크레딧)·구움 (뼈대 Meshy 작업 01a254ae, 5크레딧) | 모델 CC0, 뼈대·동작은 유료 플랜 산출물 — Meshy 약관 (원본 .glb는 저장소에 없음) | https://www.meshy.ai/posts/lobo-01a0dad9-0e92-7287-982a-a00b44b4f4e4 → `assets/sprites/fg_hound/` ← `tools/bake/jobs/fg_hound.json`. 패치: 장면 뿌리 둘(메시·뼈대)을 하나로 (`tools/art/glb_one_root.py`, JSON만), 원점이 몸 가운데라 굽기 "offset"으로 올림. 12-08 밤: Meshy 웹 작업 공간에서 리메시 100K·'사족 개과' 뼈대(작업 01a2556b, 0크레딧) + 웹 라이브러리 동작 11개(늑대 죽음·경계·점프·대기·전투 달리기, 표범 덮치기·웅크리기·눕기·일어나기; 0크레딧)을 한 파일로 받아(`web_actions.glb`, 저장소에 없음) 다시 구움 — 대기 = 늑대 전투 대기, 달리기 = 전투 전진, 달려들기 = 표범 덮치기, 맞음 = 표범 웅크리기 앞, 넘어짐 = 늑대 죽음의 쓰러짐 → 거꾸로 일어남(times), 날아감 = 점프 공중 자세 + 한 바퀴(BakeWobble), 죽음 = 늑대 죽음 |
| 묵포도 우두머리 복면 산적 다람쥐 (구운 시트 + 실시간 3D; 'Werewolf Warrior' by sonvt.av, Meshy 커뮤니티, 원본 825,422면) | 2026-12-13 웹 작업 공간 리메시 100K 삼각형 + '이족 동물' 뼈대 + '쓰러지다' 동작 (작업 01a26c6a, 0크레딧) | 모델 CC0 (게시물에 표시), 뼈대·동작은 Meshy 산출물 — Meshy 약관 (원본 .glb는 저장소에 없음) | https://www.meshy.ai/ko/posts/019ddf5a-af57-7e6d-a178-47b1926ccd1d → `assets/sprites/mukpodo_squirrel/`, `assets/live3d/mukpodo_squirrel/` ← `tools/bake/jobs/mukpodo_squirrel.json`. 패치: 원래 텍스처 색 그대로 (다시 칠하기 없음), 두 단검을 손뼈에만 묶기 (`tools/bake/rigid_weapon.gd`, 캡슐 둘), 실시간용 5만 삼각형 사본 (`tools/art/decimate_glb.gd`), 동작은 한산 왜군·여진 족장 것을 뼈 방향 맞춰 옮김, 죽음 = 쓰러지다 |
| 초충도 올챙이 구운 시트 (Meshy image-to-3d + 네 발 뼈대, 동작 없음) | 2026-12-08 생성·구움 (Meshy 작업 01a25489·01a2548a, 35크레딧) | 유료 플랜 산출물 — Meshy 약관 (원본 .glb는 저장소에 없음) | `assets/sprites/cc_tadpole/` ← `tools/bake/jobs/cc_tadpole.json`. 동작이 없어 쉬는 자세를 통째로 흔들어 구움 (`tools/bake/bake_wobble.gd`) |
| 요동 방패병 구운 시트 (Meshy image-to-3d + 사람 뼈대·Dead 동작, 나머지 동작은 왜군 모델 동작을 옮김) | 2026-12-08 생성·구움 (Meshy 작업 01a2548b·01a2548c, 38크레딧) | 유료 플랜 산출물 — Meshy 약관 (원본 .glb는 저장소에 없음) | `assets/sprites/yodong_shield/` ← `tools/bake/jobs/yodong_shield.json` (신라 방패병 작업과 같은 짜임) |
| 초충도2 갑옷 사마귀·묵포도 먹 사마귀 구운 시트 (1장 사마귀 모델을 청동 갑옷 빛·먹빛으로 다시 칠함, 0크레딧) | 2026-12-08 구움 | 유료 플랜 산출물 — Meshy 약관 (원본 .glb는 저장소에 없음) | `assets/sprites/cc2_armor_mantis/`·`assets/sprites/mk_mantis/` ← `tools/bake/jobs/cc2_armor_mantis.json`·`mk_mantis.json` (recolor) |
| 객귀·정예 20종 자기 몸 구운 시트 (Meshy Agent 그림 → 3D, 웹 리메시 10만 면 아래·'이족' MeshyRig 뼈대·'쓰러지다' Fall_Down 동작; 정예 대장 셋 yodong/tsushima/silla_elite_captain, 객귀 gu_* 일곱, 명량 my_raid_warrior·my_gun_leader, 노량 ny_fire_warrior·ny_twin_blade·ny_drum_signal, 4군 6진 fg_hunt_bowman·fg_forest_brave·fg_horn_driver, 묵포도 mk_ink_mantis·mk_beetle_drummer) | 2026-12-08~09 생성·구움 (Agent 크레딧 809, 웹 리메시·뼈대·동작 0크레딧; 장부는 노트 meshy_web_ledger_12-08.md) | 유료 플랜 산출물 — Meshy 약관 (원본 .glb는 저장소에 없음) | `assets/sprites/<적>/` ← `tools/bake/make_variety_jobs.py` → `tools/bake/jobs/<적>.json`. 패치: 대기·걷기·공격·맞음은 전에 빌려 쓰던 시트의 동작을 새 뼈대로 옮김(칸 이름 그대로), 넘어짐·날아감·죽음은 자기 Fall_Down 1.0~2.4초. 색은 원래 텍스처 그대로 (다시 칠하기 없음, 굽기 빛 주광 1.7·주변 1.1·먹 번짐 0.25), 256px 칸·품질 0.75 (적 자료 sprite_scale ×160/256, 테두리 폭 ×256/160). 전에는 다른 적 시트를 빌려 씀 |
| Claude Code Game Studios (Donchitos, 출시 절차 참고) | v1.3.0 abc0de79 | MIT | 출시 뒤 대응·버그 분류·긴 시간 시험·점검표 보강의 생각만 참고 (build/plan/post_launch_runbook.md 등), 코드·글 복사 없음 |

HH 패치: `health/health.gd`의 피격 로그를 `verbose_debug`(기본 꺼짐)일 때만 출력하도록 변경. 원본은 매 피격마다 출력해 적 30마리 전투에서 성능 부담이 있다.

게임 코드에 외부 코드를 가져올 때는 이 표에 출처와 라이선스를 기록한다.
