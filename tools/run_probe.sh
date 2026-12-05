#!/usr/bin/env bash
# 人物节点实测脚本：跑测试战斗场景，统计每个士兵的节点数，可选保存截图。
# 用法：
#   bash tools/run_probe.sh <标签> [检查点帧号,逗号分隔] [截图路径]
# 不给截图路径时用无头模式；给截图路径时用 Xvfb + softpipe 真实渲染。
# 注意：llvmpipe 的着色器 JIT 在本机会触发非法指令，所以渲染模式固定用 softpipe。
set -uo pipefail
cd "$(dirname "$0")/.."

TAG="${1:-run}"
CHECKS="${2:-60,300,600,900}"
SHOT="${3:-}"
G=/opt/godot/Godot_v4.3-stable_linux.arm64
LOG="/tmp/probe_${TAG}.log"
DUMP="/tmp/probe_${TAG}.dump"

export GODOT_SILENCE_ROOT_WARNING=1
export PROBE_CHECKS="$CHECKS" PROBE_DUMP=1 PROBE_DEBUG=1

if [ -n "$SHOT" ]; then
	export PROBE_SHOT="$SHOT"
	LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=softpipe timeout 900 \
		xvfb-run -a -s "-screen 0 1280x720x24" \
		"$G" --audio-driver Dummy --resolution 704x352 --fixed-fps 60 --path . res://tools/Probe.tscn > "$LOG" 2>&1
else
	timeout 600 "$G" --headless --fixed-fps 60 --path . res://tools/Probe.tscn > "$LOG" 2>&1
fi
CODE=$?

sed -n '/PROBE_DUMP_BEGIN/,/PROBE_DUMP_END/p' "$LOG" | grep -v 'PROBE_DUMP' > "$DUMP"
REAL_ERR=$(grep '^ERROR' "$LOG" | grep -v 'leaked at exit\|still in use at exit' | wc -l)
echo "exit=$CODE script_error=$(grep -c 'SCRIPT ERROR' "$LOG") real_error=$REAL_ERR warning=$(grep -c '^WARNING' "$LOG")"
grep '^PROBE frame\|^PROBE soldier_nodes\|^PROBE_SHOT\|^PROBE_FAIL\|^PROBE_DEBUG all_soldier' "$LOG"
echo "节点树已存: $DUMP（$(wc -l < "$DUMP") 行）"
grep '^PROBE frame\|^PROBE battle\|^PROBE soldier\[\|^PROBE battle_started\|^PROBE_FAIL' "$LOG" > "/tmp/probe_${TAG}.fp"
echo "指纹已存: /tmp/probe_${TAG}.fp"
