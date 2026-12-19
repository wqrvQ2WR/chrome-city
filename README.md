# CHROME CITY (크롬 시티)

Godot 4.7 3D 사이버펑크 오픈월드 액션 RPG 버티컬 슬라이스. 외부 에셋 없이 전부 코드와 합성음으로 만든다.

실행: `./run.sh`  /  자동 촬영: `./run.sh -- --shot`  /  음향 재생성: `python3 tools/gen_audio.py`

- 조작: WASD, Shift 달리기, Space 점프(공중 한 번 더), E 대시, 마우스 사격, 우클릭 조준, R 재장전, 1 2 3 무기, H 맥스닥, F 상호작용, Q 퀵핵(감속, 1 2 3 업로드), Tab 사이버덱, Esc 일시정지
- 임무: 픽서 렌 -> 재칼 구역 소탕 -> 데이터 칩 -> 광인 K-9(보스) -> 보고 -> 길거리 사건(반복)
- 구조: scripts/world.gd(도시) player.gd enemy.gd quest.gd hud.gd, shaders/ (건물, 도로, 홀로, 후처리)
