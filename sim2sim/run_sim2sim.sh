#!/usr/bin/env bash
# ============================================================================
#  sim2sim 一键启动：unitree_mujoco (MuJoCo 仿真) + go2_ctrl (官方 C++ 控制器)
#  二者通过 DDS 在 loopback(lo) + domain_id 0 通信。
#
#  用法：在带图形显示的桌面终端里运行
#      ./run_sim2sim.sh
#
#  起来后，点中 MuJoCo 窗口，用【键盘】驱动（无需手柄，已编译进虚拟手柄）：
#      O  →  站立      (FixStand,  等价 LT+A)
#      P  →  跑策略    (Velocity,  等价 Start)   ← 狗开始按策略行走
#      L  →  阻尼/趴下 (Passive,   等价 LT+B)
#      ↑/↓ → 前进/后退       ←/→ → 左转/右转
#      (若开了弹性带模式：7/8 调长度, 9 开关, Backspace 复位)
# ============================================================================
set -e
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"      # .../unitreeGo2
SDK="$ROOT/unitree_sdk2"
ORT="$ROOT/unitree_rl_lab/deploy/thirdparty/onnxruntime-linux-x64-1.22.0"
MJ="/home/user/mujoco-3.4.0"

SIM="$ROOT/sim2sim/unitree_mujoco/simulate/build/unitree_mujoco"
CTRL="$ROOT/unitree_rl_lab/deploy/robots/go2/build/go2_ctrl"

# 运行时动态库：本地 sdk2 DDS + onnxruntime + mujoco + glfw
export LD_LIBRARY_PATH="$HOME/.local/lib:$SDK/thirdparty/lib/x86_64:$ORT/lib:$MJ/lib:$LD_LIBRARY_PATH"

cleanup() { echo "[run_sim2sim] 退出，清理子进程…"; kill "$SIM_PID" 2>/dev/null || true; }
trap cleanup EXIT INT TERM

echo "[run_sim2sim] 启动 MuJoCo 仿真器 (robot=go2, domain=0, 键盘虚拟手柄)…"
"$SIM" &
SIM_PID=$!
sleep 3   # 等仿真器起好、DDS 上线

echo "[run_sim2sim] 启动 go2_ctrl (--network lo)…"
echo "    >> 点中 MuJoCo 窗口后：按 O 站立 → 按 P 跑策略 → ↑前进 / ←→转向"
"$CTRL" --network lo

# go2_ctrl 退出后 trap 会清理仿真器
