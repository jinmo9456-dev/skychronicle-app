# 하늘의 연대기 — Capacitor 앱 빌드 가이드

이 폴더는 **《하늘의 연대기》** 최신 웹 코드(실시간 Supabase 서버 점검 ON/OFF 포함)를 **안드로이드/iOS 앱**으로 만들기 위한 Capacitor 프로젝트입니다.

## 폴더 구조
- `www/` : 앱 안에 들어가는 실제 게임 파일 (`index.html`, 아이콘, `manifest.webmanifest`, `offline.html`, `privacy.html`, `sw.js`)
- `sql/setup7_maintenance.sql` : Supabase SQL Editor에서 **최초 1회** 실행할 실시간 점검용 SQL
- `capacitor.config.json` : 앱 ID(`com.skychronicle.game`), 앱 이름(`하늘의 연대기`), 웹 폴더 설정
- `.github/workflows/android-apk.yml` : GitHub Actions로 Android Studio 없이 APK 자동 빌드

---

## 1단계: Supabase 준비 (최초 1회)
1. Supabase 대시보드 → **SQL Editor**
2. `sql/setup7_maintenance.sql` 내용 붙여넣기 → **Run**
3. (이메일 인증 링크/비번 재설정을 쓰신다면) **Authentication → URL Configuration → Redirect URLs**에 아래 주소 추가:
   - `https://localhost`
   - `capacitor://localhost`

---

## 2단계: 안드로이드 APK 만들기

### 방법 A: 내 PC (Android Studio)로 빌드
```bash
npm install
npx cap add android
npx cap sync android
npx cap open android
```
Android Studio가 열리면:
- 테스트용 APK: **Build → Build Bundle(s) / APK(s) → Build APK(s)**
- 플레이 스토어용 AAB: **Build → Generate Signed Bundle / APK**

### 방법 B: GitHub Actions (PC에 Android Studio 없이)
1. 이 폴더를 GitHub 저장소(`main` 브랜치)에 업로드
2. GitHub 저장소 상단 **Actions** 탭 → **Build Android APK** 실행
3. 완료 후 Artifacts에서 `skychronicle-debug-apk` 다운로드 → 안드로이드 폰에 바로 설치!

---

## 3단계: 아이폰(iOS) 앱 (Mac 필요)
```bash
npm install
npx cap add ios
npx cap sync ios
npx cap open ios
```
Xcode에서 서명(Signing) 팀을 선택하고 기기 빌드 / TestFlight 업로드를 진행하세요.

---

## 게임 업데이트할 때
1. `www/index.html`을 수정 (필요하면 `<meta name="app-version" ...>` 값도 변경)
2. `npx cap sync` 실행 후 다시 앱 빌드
3. 점검이 필요할 때는 **게임 안 관리자 메뉴 → `점검` 탭** 또는 **서버 선택 화면 → `실시간 서버 점검`**에서 **`🛠 서버 닫기` / `✅ 서버 열기`** 버튼만 누르시면 됩니다!
