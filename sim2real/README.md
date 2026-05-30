# sim2real — 真机部署（在现场笔记本上做）

把 sim2sim 验证过的同一个策略部署到真机 Go2。**与 sim2sim 唯一的本质差别 = DDS 接口从 `lo` 换成真机网卡名**；
obs/action 维度、`policy.onnx`、go2 C++ 控制器三者完全一致。

> 本机是训练机，这里只放脚手架。真正的编译/部署在**明天带去现场、连 Go2 的那台笔记本**上做。

## 现场步骤

1. **把这套工作区拷到现场笔记本**（或在现场笔记本上重做 `../CLAUDE.md` 的 Phase A–D）。
   核心是编译出 `unitree_rl_lab/deploy/robots/go2/build/go2_ctrl`，并备好 `$HOME/.local`（sdk2 + DDS）。

2. **拷策略**：把训练机上导出的
   `unitree_rl_lab/logs/rsl_rl/unitree_go2_velocity/<时间戳>/{exported/policy.onnx, params/deploy.yaml}`
   整个 run 目录拷到现场笔记本同样位置。go2_ctrl 会自动选最新含 `exported/` 的 run（见 `deploy/include/param.h::parser_policy_dir`）。

3. **连接 & 关机载控制**：网线连 Go2，`ip addr` 看网卡名（如 `eth0`/`enpXsX`）；**关闭 Go2 机载运动控制程序**
   （否则抢 `rt/lowcmd` 通道，go2_ctrl 会报 “other process is using the lowcmd channel”）。

4. **启动**：
   ```bash
   ./run_sim2real.sh eth0      # 把 eth0 换成你的真机网卡名
   ```

5. **用官方手柄操作**（真机不是键盘！键盘虚拟手柄只用于 sim2sim）：
   - `L2 + A` → 站立 (FixStand)
   - `Start` → 跑策略 (Velocity)
   - 左摇杆 前后 = 前进/后退，右摇杆 = 转向
   - `L2 + B` → 趴下 (Passive，急停/收脚)

## ‼️ 安全规程
- 机器人放空旷地面或挂支架，周围无人；手持急停、随时能断电。
- 第一次先**挂起来**让它空跑策略，确认动作正常，再落地。
- 盲走策略对小起伏 OK，台阶别冒进（5–10cm 小台阶稳过即可）。

## 排错
- `other process is using the lowcmd channel` → 没关机载控制程序。
- 连不上 / 无 LowState → 网卡名错、或 domain 不匹配（go2_ctrl 固定 domain 0，见 `deploy/robots/go2/main.cpp`）。
- 动作发抖/不对 → 确认 `deploy.yaml`（PD 增益、关节序）与训练一致；确认 `policy.onnx` 是这套机器人训练出来的。
