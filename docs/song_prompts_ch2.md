# 2장 노래 8곡 — Suno 프롬프트 · 가사 · 설정 (명량 · 요동 · 대마도 · 초충도 다른 폭)

> 결정 (2026-12-07, 사용자): "2장 노래도 다 바꾸자, 가사가 안 맞더라. 수노에서 만들어서."
> 지금 2장은 1장 곡의 다른 아리랑 판(`assets/audio/music/v05/alt_*`)을 빌려 쓴다 → 전장마다 **전장 곡 1 + 우두머리 곡 1**을 새로 만든다 (3장처럼 둘씩).
> 사용자가 Suno에서 직접 만든다. 가사는 초안이며 사용자가 Suno에서 쓴 최종본이 기준. 원곡 mp3는 `build/music_src/v05/` (깃 제외).
> 형식은 1장 문서 `docs/song_prompts.md`를 따른다.

## 공통 규칙 (8곡 모두, 1장 규칙 그대로)

- 빠르기 처음부터 끝까지 일정 (장단 하나로). 2:30–3:30.
- 가사 칸 구조: `[Intro]` 악기만 → `[Verse]` → `[Chorus]` → `[Instrumental Break]` → `[Chorus]` → `[Outro]` 악기만 → `[End]`
- 1절은 평소 내내 반복되니 짧게, 후렴은 가장 힘 있게.
- 한국적인 느낌: 스타일에 계면조·시김새·민요/판소리/정가 창법, 대중가요식 진행은 제외 스타일로.
- 가사는 순우리말·한자어. 외래어 없음. 추임새는 괄호.
- 목소리: 1장과 같은 Suno **Voice** (사용자 녹음본). **원곡 오디오 없음**, 커버 쓰지 않음 (커버는 같은 곡이 된다, 1장 §7-1).
- 가락: 1장처럼 **누구나 아는 전통 민요·전통 곡의 가락**을 바탕으로 (멜로디 저작권 없음, "중국스럽다" 피하기, 1장 §6).
  같은 영웅의 1장 곡과 **악기 색은 잇고, 가락(곡)·장단은 다르게** 골랐다 (아래 표).
- 세계관: 후손이 잊어 망령이 깨어나고, 영웅은 혼으로 불려 왔다 (`docs/scenario.md` 3.1.2·3.1.3). 적장 이름은 기록에 있는 이름만 (구루시마 미치후사 · 모용희), 이름 없는 쪽은 직함 (왜구 두목 · 사마귀).
- 우두머리 곡: 같은 전장 곡의 가락을 바탕으로 **새로 만들기**(커버 아님), 국악기만으로 빠르고 세게 (1장에서 실제로 쓴 판이 국악기판). 가사는 우두머리와 맞선 내용으로 따로.
- 제외 스타일 (8곡 공통, 곡마다 더한 것은 그 곡 칸에): `K-pop, pop ballad, western chord progression, EDM, trap, autotune, rap, tempo change, fade out, harpsichord, electric guitar, synth`
  (노량 곡에 하프시코드가 잘못 들어간 일이 있어 처음부터 뺀다.)

| | 1장 곡 (지금) | 2장 곡 (새로) | 이어지는 악기 색 | 달라지는 것 |
|---|---|---|---|---|
| 순신 | 진도아리랑 · 세마치 | **남도 뱃노래** ("어기야 디여차") · 중중모리 | 북·장구·아쟁·대금, 바닷소리 | 가락 (노 젓는 소리), 장단, 회오리 물살 |
| 광개토 | 밀양아리랑 · 중모리 | **쾌지나 칭칭 나네** (메기고 받기) · 자진모리 | 대각·징·큰북, 거친 남자 목소리 | 가락, 빠른 장단, 떼 소리 받기, 언 바람 |
| 세종 | 종묘제례악풍 · 긴아리랑 | **대취타** (무령지곡) 행진 가락, 느리고 무겁게 | 편종·용고·대금, 정가 창법 | 가락, 4박 행진, 나발·나각·태평소 |
| 사임당 | 정선아리랑 · 굿거리 | **도라지 타령** · 세마치 | 가야금 산조·해금·단소, 가벼운 장구 | 가락, 3박 세마치, 꽃밭의 밝음 |

화면 설정 (1장 표에서 잇는다, 원곡 오디오 없음; 곡마다 칸에도 그대로 적었다):

| 화면 설정 | 순신 | 광개토 | 세종 | 사임당 |
|---|---|---|---|---|
| 기이함 | 20–25% | 30% | 20% (1장 v2처럼 진지하게) | 35% |
| 스타일 영향 | 70% | 75% | 85% | 75% |
| 오디오 영향 | 없음 | 없음 | 없음 | 없음 |
| 다양성 | 정상 | 정상 | 정상 | 정상 |

우두머리 곡은 4곡 모두 기이함 25%, 스타일 영향 80% (1장 §7-1과 같다).

---

## 1. 순신 — 명량 (1597, 울돌목) `울돌목 뱃노래`

근거: 칠천량 뒤 다시 통제사, 울돌목 좁은 물길·거센 물살, 판옥선 열세 척(기록 따라 열둘), 왜 수군 장수 **구루시마 미치후사**가 이 싸움에서 죽음. 게임 이야기 줄: 「잊힌 울돌목 물살이 깨어난다」 / 「물살이 다시 우리 편이 되었다」.
전장 구역: 바닷가 진지 → 난파선 → 대장선.

### 1-1. 전장 곡

화면 설정: 기이함 22% · 스타일 영향 70% · 오디오 영향 없음 · 다양성 정상 · 목소리 1장과 같은 Voice
파일 이름: `build/music_src/v05/myeongnyang_stage_A.mp3` (두 번째 판 `_B`, 세 번째 `_C`)

스타일:
```
Korean folk song Namdo Baetnorae boat song, famous traditional melody with the refrain "eogiya diyeocha eoyadiya", southern coast namdo minyo with deep yukjabaegi sigimsae, jungjungmori 12/8 rhythm, steady tempo 84 BPM, rowing call and response, buk war drums, janggu, low ajaeng, daegeum, jing, roaring whirlpool sea currents and creaking oars, tense naval battle at a narrow strait, male namdo vocal with group answer on the refrain, authentic Korean folk melody, not a pop song, instrumental intro and outro
```
제외 스타일 (그대로 붙여 넣기):
```
K-pop, pop ballad, western chord progression, EDM, trap, autotune, rap, tempo change, fade out, harpsichord, electric guitar, synth, cheerful, festive, playful
```

가사:
```
[Intro]
[Instrumental: low ajaeng over a roaring whirlpool, oars creak, buk drum enters]

[Verse]
울돌목 물길이 운다
잊힌 바다가 소용돌이친다
열세 척 남은 배에
혼이 되어 다시 오른다
(어기야!)

[Chorus]
어기야 디여차 어야디야
어기야 디여 어기여차
물살이 돌아설 때까지
노를 잡고 버텨라
둥 둥 둥 둥
이 물목은 내가 지킨다

[Instrumental Break]
[Instrumental: fast buk and jing like crashing currents, daegeum cries above]

[Chorus]
(같음)

[Outro]
[Instrumental: currents calm, one long daegeum note, last buk hit]

[End]
```

### 1-2. 우두머리 곡 (구루시마 미치후사)

화면 설정: 기이함 25% · 스타일 영향 80% · 오디오 영향 없음 · 다양성 정상 · 목소리 같은 Voice
파일 이름: `build/music_src/v05/myeongnyang_boss_A.mp3`

스타일:
```
Korean traditional boss battle, Namdo Baetnorae melody played fierce and fast, hwimori rhythm, steady tempo 150 BPM, Korean instruments only, thundering buk and geongo war drums, kkwaenggwari, jing crashes, taepyeongso lead, screaming ajaeng, whirlpool roaring like a storm, powerful high-register male vocal with belted high notes and namdo sigimsae, gang shouts on the refrain, intense climax, short instrumental intro
```
제외 스타일 (그대로 붙여 넣기):
```
K-pop, pop ballad, western chord progression, EDM, trap, autotune, rap, tempo change, fade out, harpsichord, electric guitar, synth, soft, lo-fi, acoustic only, slow intro, low mumbling vocal
```

가사:
```
[Intro]
[Instrumental: taepyeongso call over pounding drums and storm currents]

[Verse]
대장선에 붉은 깃발
구루시마 망령이 칼을 든다
물길이 제 편이라 하나
이 바다는 누구 편이냐
(어이!)

[Chorus]
어기야 디여차 돌아라 물살아
어기여차 적선을 삼켜라
열세 척이 버틴 바다
잊혀도 다시 일어선다
둥 둥 둥 둥
물살이 우리 편이다

[Instrumental Break]
[Instrumental: kkwaenggwari and buk duel, taepyeongso screams]

[Chorus]
(같음)

[Outro]
[Instrumental: one huge jing, the whirlpool fades into still water]

[End]
```

---

## 2. 광개토 — 요동, 후연 (402~406 무렵) `요동성 칭칭`

근거 (『삼국사기』, 확인 필요): 405 후연 왕 **모용희**가 요동성을, 406 목저성을 쳤으나 못 이기고 돌아감. 기마 군대, 얼어붙은 요하, 서리 내린 성벽. 이야기 줄: 「잊힌 말발굽 소리가 돌아왔다」 / 「서리 내린 성벽이 고요해졌다」.
전장 구역: 얼어붙은 요하 → 성벽 아래 → 성벽 위.
가락 메모: 「쾌지나 칭칭 나네」는 메기고 받는 성 싸움·말달리기에 맞는 누구나 아는 가락. 임진왜란 때 생겼다는 민간 이야기가 있으나 가사에는 그 대목을 넣지 않는다. 마음에 걸리면 대안: 서도 민요 「몽금포 타령」 가락 (북쪽 소리, 더 덜 알려짐).

### 2-1. 전장 곡

화면 설정: 기이함 30% · 스타일 영향 75% · 오디오 영향 없음 · 다양성 정상 · 목소리 같은 Voice
파일 이름: `build/music_src/v05/yodong_stage_A.mp3`

스타일:
```
Korean folk song Kwaejina Chingching Nane, famous traditional call and response melody with the refrain "kwaejina chingching nane", gyeongsang minyo style, jajinmori 12/8 rhythm, steady tempo 104 BPM, galloping cavalry drums, heavy buk, jing gong, daegak war horns, low geomungo and ajaeng drones, freezing wind over a frozen river, siege of a stone fortress, rough husky male lead vocal with deep sigimsae and a war band answering the refrain, solemn and fierce, not a pop melody, instrumental intro and outro
```
제외 스타일 (그대로 붙여 넣기):
```
K-pop, pop ballad, western chord progression, EDM, trap, autotune, rap, tempo change, fade out, harpsichord, electric guitar, synth, cheerful, festive, playful, celebration
```

가사:
```
[Intro]
[Instrumental: icy wind, distant daegak horn, hooves on frozen ground, buk enters]

[Verse]
얼어붙은 요하 위로
잊힌 말발굽이 돌아온다
서리 내린 성벽 아래
후연의 망령이 몰려든다
(어허!)

[Chorus]
쾌지나 칭칭 나네
성문을 굳게 지켜라
쾌지나 칭칭 나네
한 번 쥔 땅은 놓지 않으리
둥 둥 둥 둥
영락의 깃발 아래

[Instrumental Break]
[Instrumental: daegak horns call, cavalry drums charge across the ice]

[Chorus]
(같음)

[Outro]
[Instrumental: drums stop, one long jing, wind over the fortress wall]

[End]
```

### 2-2. 우두머리 곡 (모용희)

화면 설정: 기이함 25% · 스타일 영향 80% · 오디오 영향 없음 · 다양성 정상 · 목소리 같은 Voice
파일 이름: `build/music_src/v05/yodong_boss_A.mp3`

스타일:
```
Korean traditional boss battle, Kwaejina Chingching Nane melody played fierce and heavy, hwimori rhythm, steady tempo 138 BPM, Korean instruments only, thundering buk and geongo war drums, galloping cavalry rhythm, jing crashes, daegak and nabal war horns, taepyeongso lead, growling ajaeng, powerful high-register male vocal with fierce belted high notes and rough husky tone, war cry chants answering the refrain, tragic and fierce, epic climax, short instrumental intro
```
제외 스타일 (그대로 붙여 넣기):
```
K-pop, pop ballad, western chord progression, EDM, trap, autotune, rap, tempo change, fade out, harpsichord, electric guitar, synth, soft, lo-fi, acoustic only, slow intro, low mumbling vocal
```

가사:
```
[Intro]
[Instrumental: war horns from both sides, pounding hooves]

[Verse]
후연의 왕 모용희
기마를 몰아 성을 치니
성문은 열릴 것이라
망령이 소리 높여 외친다
(어이!)

[Chorus]
쾌지나 칭칭 나네
요동성은 열리지 않는다
쾌지나 칭칭 나네
돌아가라 너의 땅으로
둥 둥 둥 둥
천둥이 길을 막는다

[Instrumental Break]
[Instrumental: taepyeongso and daegak duel over galloping drums]

[Chorus]
(같음)

[Outro]
[Instrumental: hooves fade away, one great jing, frost settles]

[End]
```

---

## 3. 세종 — 대마도 정벌 (1419) `바다 건너 대취타`

근거 (『세종실록』): 왜구가 비인·해주를 노략 → 이종무가 병선 227척으로 거제를 떠나 대마도에 오름, 왜구의 배와 집을 불태움, 니로 부근에서 큰 피해, 7월 초 거제로 물러남. 상왕 태종이 이끈 정벌. 우두머리 직함 **왜구 두목** (실명 기록 없음). 이야기 줄: 「잊힌 노략이 포구를 태운다」 / 「불길 속 포구가 잠잠해졌다」.
전장 구역: 포구 → 불타는 어촌 → 니로 숲.
가락 메모: 대취타는 임금 행차·군대 행진 음악. 1장 세종 첫 판이 "경박하다"로 뒤집혔으므로 (`song_prompts.md` §3), 바라(자바라)·흥겨운 행진은 빼고 **느리고 무거운 원래 대취타 빠르기**로. 첫머리의 "명금일하 대취타 하랍신다" 외침은 대취타의 시작을 알리는 전통 구령이다.

### 3-1. 전장 곡

화면 설정: 기이함 20% · 스타일 영향 85% · 오디오 영향 없음 · 다양성 정상 · 목소리 같은 Voice
파일 이름: `build/music_src/v05/tsushima_stage_A.mp3`

스타일:
```
Korean royal military music Daechwita, famous traditional Muryeongjigok march melody, slow solemn procession, steady tempo 72 BPM 4/4, taepyeongso lead melody, nabal long trumpet and nagak conch shell calls, yonggo drum, jing, pyeonjong bronze bells, daegeum, low ajaeng, fleet crossing the sea, distant burning harbor, male jeongga court singing style with long sustained notes, heavy and dignified, not a pop melody, cinematic, instrumental intro and outro
```
제외 스타일 (그대로 붙여 넣기):
```
K-pop, pop ballad, western chord progression, EDM, trap, autotune, rap, tempo change, fade out, harpsichord, electric guitar, synth, upbeat, cheerful, playful, bouncy, festive, fast tempo, jabara cymbals, chuimsae shouts
```

가사:
```
[Intro]
[Spoken call: 명금일하 대취타 하랍신다]
[Instrumental: nagak conch, nabal, yonggo drum, slow taepyeongso melody]

[Verse]
거제를 떠난 배 이백 척
바다 건너 섬 포구에
잊힌 노략의 불길 속
왜구의 망령이 일어선다

[Chorus]
붙잡힌 백성을 구하라
불길을 넘어 나아가라
기록이 한 줄로 남겼으나
나는 그 이름을 다 적으리
둥 둥 둥 둥
바다 건너 대취타

[Instrumental Break]
[Instrumental: full daechwita band, taepyeongso and nabal over heavy yonggo]

[Chorus]
(같음)

[Outro]
[Instrumental: procession slows, bronze bells ring, one final jing]

[End]
```

### 3-2. 우두머리 곡 (왜구 두목)

화면 설정: 기이함 25% · 스타일 영향 80% · 오디오 영향 없음 · 다양성 정상 · 목소리 같은 Voice
파일 이름: `build/music_src/v05/tsushima_boss_A.mp3`

스타일:
```
Korean traditional boss battle, Daechwita melody turned fierce and fast, steady tempo 120 BPM 4/4, Korean instruments only, thundering yonggo and buk war drums, jing crashes, nabal and nagak war calls, taepyeongso lead, pyeonjong bronze bells, ajaeng, burning fortress in a dark forest, majestic and explosive, powerful high-register jeongga vocal with long soaring high notes, male choir answering, epic climax, short instrumental intro
```
제외 스타일 (그대로 붙여 넣기):
```
K-pop, pop ballad, western chord progression, EDM, trap, autotune, rap, tempo change, fade out, harpsichord, electric guitar, synth, soft, lo-fi, acoustic only, slow intro, low mumbling vocal, jabara cymbals, cheerful
```

가사:
```
[Intro]
[Instrumental: nagak conch blasts, war drums in a burning forest]

[Verse]
니로 숲 산채 위에
왜구 두목이 칼을 든다
바다는 저희 길이라
불타는 섬에서 외친다

[Chorus]
나라의 바다를 지켜라
노략의 길을 끊어라
배도 집도 불에 타니
이 섬에 다시 오지 마라
둥 둥 둥 둥
임금의 군대가 간다

[Instrumental Break]
[Instrumental: taepyeongso and nabal over pounding yonggo, bells clash]

[Chorus]
(같음)

[Outro]
[Instrumental: flames die down, one deep bell, one final jing]

[End]
```

---

## 4. 사임당 — 초충도 다른 폭 (가지·산차조기·원추리) `꽃밭 도라지`

근거: 국립중앙박물관 「전(傳) 신사임당 초충도」 8폭 중 가지·산차조기·원추리 폭 (작가 확정 아님, "전"). 우두머리 직함 **사마귀** (그림 속 생물). 이야기 줄: 「잊힌 폭마다 벌레가 깨었다」 / 「풀숲에 바람만 남았다」.
전장 구역: 가지밭 → 산차조기 꽃밭 → 원추리 언덕.

### 4-1. 전장 곡

화면 설정: 기이함 35% · 스타일 영향 75% · 오디오 영향 없음 · 다양성 정상 · 목소리 1장 사임당과 같은 Voice
파일 이름: `build/music_src/v05/chochungdo2_stage_A.mp3`

스타일:
```
Korean folk song Doraji Taryeong, famous traditional melody with the refrain "ehe-yo ehe-yo eheya", gyeonggi minyo style with gentle sigimsae, semachi 9/8 rhythm, steady tempo 96 BPM, gayageum sanjo lead, haegeum, danso, light janggu, soft buk accents, flower garden in an ink painting, insects buzzing in the grass, bright yet mysterious, female minyo vocal, whispered chuimsae, authentic Korean folk melody, not a pop song, instrumental intro and outro
```
제외 스타일 (그대로 붙여 넣기):
```
K-pop, pop ballad, western chord progression, EDM, trap, autotune, rap, tempo change, fade out, harpsichord, electric guitar, synth, rock, heavy drums, orchestral
```
목소리: 1장 사임당과 같은 Voice (여성 목소리 시험도 1장 메모 그대로).

가사:
```
[Intro]
[Instrumental: gayageum plucks like dew on petals, soft danso, janggu enters]

[Verse]
가지 잎 뒤 꽃대 사이
그려지다 만 것들이 깬다
잊힌 폭을 펼쳐 보니
풀벌레가 눈을 뜨네
(얼쑤!)

[Chorus]
에헤요 에헤요 에헤야
산차조기 꽃이 핀다
원추리 언덕 넘어
한 폭씩 다시 그리리
사뿐 사뿐 사뿐
작은 것도 모두 담으리

[Instrumental Break]
[Instrumental: fast gayageum run, haegeum answers, janggu speeds the groove]

[Chorus]
(같음)

[Outro]
[Instrumental: gayageum slows, last note rings like a brush lifting from paper]

[End]
```

### 4-2. 우두머리 곡 (사마귀)

화면 설정: 기이함 25% · 스타일 영향 80% · 오디오 영향 없음 · 다양성 정상 · 목소리 같은 Voice
파일 이름: `build/music_src/v05/chochungdo2_boss_A.mp3`

스타일:
```
Korean traditional boss battle, Doraji Taryeong melody turned sharp and fast, jajinmori rhythm, steady tempo 150 BPM, Korean instruments only, fast gayageum sanjo and haegeum duel, ajaeng slashes, danso trills, janggu and buk driving hard, jing hits, rustling grass like blades, mysterious and intense, powerful high-register female vocal with bright soaring high notes and sigimsae, short instrumental intro
```
제외 스타일 (그대로 붙여 넣기):
```
K-pop, pop ballad, western chord progression, EDM, trap, autotune, rap, tempo change, fade out, harpsichord, electric guitar, synth, soft, lo-fi, slow intro, low mumbling vocal, orchestral
```

가사:
```
[Intro]
[Instrumental: blade-like ajaeng scrape, rustling grass, fast janggu]

[Verse]
원추리 언덕 위에
사마귀가 낫을 든다
이 풀밭의 주인이라
먹빛 그늘이 일어선다
(얼쑤!)

[Chorus]
에헤요 에헤요 에헤야
붓끝이 칼이 되어
꽃대 하나 잎 하나도
빼앗기지 않으리
사뿐 사뿐 사뿐
바람만 남기고 가리

[Instrumental Break]
[Instrumental: gayageum and haegeum duel, janggu races, jing rings]

[Chorus]
(같음)

[Outro]
[Instrumental: wind through the grass, one last gayageum note]

[End]
```

---

## 받으면 (실행 세션 몫)

1. 받은 mp3는 `build/music_src/v05/<전장>_<stage|boss>_<판>.mp3`로 둔다 (3장 `noryang_stage_B.mp3`와 같은 규칙).
   전장 = `myeongnyang` · `yodong` · `tsushima` · `chochungdo2` (게임 데이터 `data/stages/` 이름과 맞춤), 판 = Suno가 준 순서대로 `A`·`B`·`C`.
   예: `myeongnyang_stage_A.mp3`, `myeongnyang_stage_B.mp3`, `myeongnyang_boss_A.mp3`. 쓸 판을 고르면 그 이름을 실행 세션에 알려 준다.
2. (12-07 바뀜: 곡 전체로 틀기) `tools/audio/prepare_full_songs.py`의 `SONGS`에 넣어 곡 전체를 만든다 → `assets/audio/music/full/<전장>_{a,b,boss_a,boss_b}.ogg`. 구간 자르기(`prepare_v05.py`)는 쓰지 않는다.
3. `data/songs/v05_<전장>.tres`의 `stage_takes`·`boss_takes`에 A → B로 넣고, 2장 전장 4곳(`data/stages/myeongnyang_1597.tres` · `yodong_402.tres` · `tsushima_1419.tres` · `chochungdo2_garden.tres`)의 `song`·`music`을 바꾼다. **(완료 12-07, 사용자가 고르기 전까지 A 먼저)**
4. 예전 2장용 `v05_alt_*`는 지웠다 (그 곡 전체는 1장 두 번째 판 `full/<무대>_b.ogg`로 남는다).
5. 귀로 확인: 반복 이음새, 박자 격자, 가사가 화면 이야기 줄과 어긋나지 않는지. APK 크기는 줄이지 않는다 (원본 품질 ogg).
