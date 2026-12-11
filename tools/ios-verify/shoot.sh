#!/bin/bash
# FitLog iOS · 模拟器截图 / 运行时验证
#
#   ./shoot.sh                    # 空数据截图（今日/训练/饮食/身体/统计7天）
#   ./shoot.sh --demo             # 塞 30 天演示数据后再截图
#   ./shoot.sh --demo --session   # 另外截「训练进行中」全屏页
#
# 说明：截图用的临时工程会加两个只在 DEBUG 生效的启动参数（-fitlog-tab / -fitlog-span），
# 你的 FitLog-iOS 源码不会被修改。
set -eo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"   # 项目根（含 FitLog.xcodeproj）
SHOT=/tmp/FitLog-shot
DD=/tmp/fitlog-shot-dd
MC=/tmp/fitlog-mc
OUT="${OUT:-$ROOT/screenshots/ios}"
BUNDLE=com.fitlog.app
SIM="${SIM:-iPhone Air}"
ONLY_TAB=""
DEMO=0
SEED_SESSION=0
for a in "$@"; do
  case "$a" in
    --demo) DEMO=1 ;;
    --session) SEED_SESSION=1 ;;
    *) ONLY_TAB="$a" ;;   # 也可以直接传 tab 序号只截一页
  esac
done

mkdir -p "$MC" "$OUT"
export CLANG_MODULE_CACHE_PATH="$MC" SWIFT_MODULE_CACHE_PATH="$MC"

echo "==> 准备临时工程（加 DEBUG 启动参数）"
bash "$ROOT/tools/ios-verify/build-shot-app.sh" >/dev/null

echo "==> 编译"
cd "$SHOT"
xcodebuild -scheme FitLog -destination "platform=iOS Simulator,name=$SIM" \
  -derivedDataPath "$DD" OTHER_SWIFT_FLAGS='$(inherited) -disable-sandbox' \
  build 2>&1 | grep -E "error:|BUILD" || true

xcrun simctl bootstatus "$SIM" -b >/dev/null 2>&1 || true
xcrun simctl terminate booted $BUNDLE 2>/dev/null || true
xcrun simctl install booted "$DD/Build/Products/Debug-iphonesimulator/FitLog.app"

DATA="$(xcrun simctl get_app_container booted $BUNDLE data)/Library/Application Support/FitLog"
mkdir -p "$DATA"

seed() {  # seed <file>
  if [ -f "$1" ]; then cp "$1" "$DATA/data.json"; echo "==> 写入数据 $(basename "$1")"; fi
}

if [ "$DEMO" = 1 ] || [ "$SEED_SESSION" = 1 ]; then
  python3 "$ROOT/tools/ios-verify/demo-data.py" >/dev/null
  seed /tmp/demo-data.json
fi

capture() {  # capture <name> <tab> [span]
  xcrun simctl terminate booted $BUNDLE 2>/dev/null || true
  sleep 0.4
  xcrun simctl launch booted $BUNDLE -fitlog-tab "$2" ${3:+-fitlog-span "$3"} >/dev/null
  sleep 4
  # simctl 直接写 ~/Downloads 会被 macOS 目录保护拦截，先落 /tmp 再复制
  xcrun simctl io booted screenshot "/tmp/fitlog-shot-$1.png" >/dev/null 2>&1
  cp "/tmp/fitlog-shot-$1.png" "$OUT/$1.png"
  echo "==> $OUT/$1.png"
}

if [ -n "$ONLY_TAB" ]; then
  capture "tab${ONLY_TAB}" "$ONLY_TAB"
else
  capture 01-today 0
  capture 02-train 1
  capture 03-diet 2
  capture 04-body 3
  capture 05-stats-7d 4 7
  [ "$DEMO" = 1 ] && { capture 06-stats-30d 4 30; capture 07-stats-90d 4 90; }
  if [ "$SEED_SESSION" = 1 ]; then
    # 进行中的训练会让 App 一启动就弹全屏训练页，所以放到最后单独种、单独截
    python3 "$ROOT/tools/ios-verify/make-session.py" >/dev/null
    seed /tmp/demo-session.json
    capture 08-session 0
  fi
fi
echo "==> 完成。文字校验：swift tools/ios-verify/ocr.swift <截图.png>"
