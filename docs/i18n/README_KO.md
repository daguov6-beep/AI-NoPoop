<p align="center">
  <img src="../../assets/logo.svg" width="140" alt="AI-NoPoop Logo" />
</p>

<h1 align="center">AI-NoPoop · 🚫💩 AI 앱 캐시 무단 투기 방지 도구</h1>

<p align="center">
  <b>Windows / macOS용 무의존성 오픈소스 도구: 30개 이상의 AI 앱 숨겨진 폴더 추적, 백그라운드 SSD 쓰기 실시간 감시, 안전한 캐시 정리 및 공식 환경 변수 통합 관리.</b>
</p>

<p align="center">
  <a href="../../README.md">简体中文</a> ·
  <a href="../../README_EN.md">English</a> ·
  <a href="README_JA.md">日本語</a> ·
  <b>한국어</b> ·
  <a href="README_ES.md">Español</a> ·
  <a href="README_FR.md">Français</a> ·
  <a href="README_DE.md">Deutsch</a>
</p>

<p align="center">
  <img src="../../assets/preview.svg" width="840" alt="AI-NoPoop Visual Preview" />
</p>

---

## 왜 만들었나요?

Cursor, Antigravity, ChatGPT, Claude, Ollama, LM Studio, Playwright 같은 AI 도구를 몇 개만 설치해도 C 드라이브나 Mac 내장 SSD에서 수십 GB가 조용히 사라집니다:

- **알려주지 않는 숨겨진 폴더들**: `~/.xxx`, `AppData`, `~/Library/Application Support` 곳곳에 대용량 캐시 분산 저장.
- **창을 닫아도 계속되는 SSD 쓰기**: 백그라운드에서 로그와 캐시를 계속 기록하는 앱 존재.
- **불완전한 제거**: 앱을 지워도 수백 MB의 죽은 캐시가 남음.

**AI-NoPoop**는 100% 평문 스크립트(PowerShell 5.1/7+ & macOS Bash/Zsh)로 작성되어 누구나 코드를 직접 감사할 수 있으며, 오프라인으로 안전하게 동작합니다.

---

## 핵심 기능

1. **🗺️ AI 스토리지 레이더 & 48시간 활성 쓰기 탐지**: 30개 이상의 AI 앱 폴더 용량과 파일 수를 한눈에 파악하고 최근 48시간 내 활발히 디스크를 쓴 앱을 표시합니다.
2. **🧻 원클릭 안전 정리 (엄격한 화이트리스트)**: `Cache`, `Code Cache`, `logs`, `Temp`만 정리하며 로그인 세션, 쿠키, 대화 기록, 모델, 코드는 절대 건드리지 않습니다.
3. **💩➡️📦 다른 드라이브로 통합 (공식 환경 변수 마법사)**: `OLLAMA_MODELS`, `HF_HOME`, `PIP/UV/NPM`, `PLAYWRIGHT` 경로를 자동 백업 후 데이터 드라이브나 Mac 외장 SSD(`/Volumes/...`)로 깔끔하게 정리합니다.
4. **📹 실시간 감시 카메라**: 5초마다 물리 SSD 쓰기 속도와 방금 파일을 기록한 AI 폴더를 실시간 포착합니다 (`Ctrl+C`로 즉시 종료).
5. **🤖 스마트 자동 정리 (기본 OFF, 백그라운드 RAM 0)**: Windows 작업 스케줄러 / macOS `launchd`를 이용해 지정 주기(기본 30일)마다 캐시가 임계값(기본 2GB)을 넘을 때만 정리해 SSD 수명을 보호합니다.
6. **📊 시각화 HTML 리포트**: 다크/라이트 모드, 검색/필터, 개인정보가 자동 마스킹된 요약 복사 기능을 제공합니다.

---

## 빠른 시작

- **Windows**: ZIP 압축 해제 후 `启动_AI禁止拉屎.bat` 더블 클릭 (또는 `.\ai_nopoop.ps1 -Mode Audit`)
- **macOS**: ZIP 압축 해제 후 `启动_AI禁止拉屎.command` 더블 클릭 (또는 `chmod +x ./ai_nopoop_mac.sh && ./ai_nopoop_mac.sh audit`)

> 💡 **SSD 수명 보호 팁**: 캐시를 매일 지우면 앱 실행 시 수백 MB를 다시 내려받아 오히려 SSD 쓰기량이 늘어납니다. 1~2개월에 한 번 또는 임계값 기반 자동 정리를 권장합니다.

---

## 라이선스 (GNU GPLv3)

본 프로젝트는 **[GNU General Public License v3.0 (GPLv3)](../../LICENSE)** 라이선스를 따릅니다. 수정 및 재배포 시 **원저작자(`daguov6-beep`) 표기, 변경 사항 명시 및 동일한 GPLv3 라이선스로 전체 소스 코드 공개**가 필수입니다(비공개 상업적 재포장 금지).
