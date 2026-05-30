#!/usr/bin/env bash
# ============================================================================
#  sim2real 启动：用 go2_ctrl 直接控制真机 Go2
#
#  ⚠️ 本机(训练机)不要对真机跑这个。请在【现场连狗的笔记本】上：
#     1) 先按 sim2sim 的方式编译好 go2_ctrl（见 ../CLAUDE.md 的 Phase D），
#     2) 用网线把笔记本连到 Go2，确认网卡名（ip addr，例如 eth0 / enpXsX），
#     3) 关闭 Go2 机载的运动控制程序（否则两个程序抢 lowcmd 通道）。
#
#  用法：
#     ./run_sim2real.sh <网卡名>          # 例如 ./run_sim2real.sh eth0
#
#  ‼️ 安全规程（务必）：
#     - 机器人放空旷地面或挂在支架上，周围无人。
#     - 手持急停 / 随时能断电。
#     - 用【宇树官方手柄】操作：L2+A 站立(FixStand) → Start 跑策略(Velocity) → L2+B 趴下(Passive)。
#       左摇杆前后=前进/后退，右摇杆=转向。（真机用真手柄，不是键盘——键盘虚拟手柄只用于 sim2sim）
#     - 与 sim2sim 唯一的本质差别：把 DDS 接口从 lo 换成真机网卡名。obs/action/策略文件完全相同。
# ============================================================================
set -e
IFACE="${1:?用法: ./run_sim2real.sh <网卡名>  (例如 eth0)}"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"      # .../unitreeGo2
SDK="$ROOT/unitree_sdk2"
ORT="$ROOT/unitree_rl_lab/deploy/thirdparty/onnxruntime-linux-x64-1.22.0"
CTRL="$ROOT/unitree_rl_lab/deploy/robots/go2/build/go2_ctrl"

# 运行时动态库（与 sim2sim 相同：本地 sdk2 DDS + onnxruntime）
export LD_LIBRARY_PATH="$HOME/.local/lib:$SDK/thirdparty/lib/x86_64:$ORT/lib:$LD_LIBRARY_PATH"

if [ ! -x "$CTRL" ]; then
  echo "[sim2real] 找不到 go2_ctrl，请先在本机编译（见 ../CLAUDE.md Phase D）。"; exit 1
fi

echo "[sim2real] ‼️ 确认：已关闭 Go2 机载控制程序？机器人已固定/空旷？急停在手？"
echo "[sim2real] 3 秒后用网卡 [$IFACE] 连接真机… (Ctrl-C 取消)"
sleep 3
echo "[sim2real] 用官方手柄：L2+A 站立 → Start 跑策略 → L2+B 趴下"
exec "$CTRL" --network "$IFACE"
