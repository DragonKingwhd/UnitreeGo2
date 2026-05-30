# sim2sim — 在 MuJoCo 里验证策略（官方 C++ 链路）

用官方 `unitree_mujoco`(仿真器) + `go2_ctrl`(C++ 控制器) 通过 DDS 跑通训练出的策略。
**本机已验证可用**：Go2 能站立、跑策略、向前走。

## 一键运行
```bash
./run_sim2sim.sh
```
脚本会：起仿真器(robot=go2, domain=0) → 起 go2_ctrl(--network lo)。点中 MuJoCo 窗口后用**键盘**驱动。

## 键位（键盘虚拟手柄，无需真手柄）
| 键 | 作用 | 等价手柄 |
|---|---|---|
| `O` | 站立 (FixStand) | L2 + A |
| `P` | 跑策略 (Velocity) | Start |
| `L` | 趴下 (Passive) | L2 + B |
| `↑`/`↓` | 前进 / 后退 | 左摇杆 |
| `←`/`→` | 左转 / 右转 | 右摇杆 |
| `Backspace` | 复位机器人到原点 | — |

> 操作顺序：先 `O` 站稳 → 再 `P` 跑策略 → 然后 `↑` 前进 / `←→` 转向。

## 这套是怎么搭起来的（本机已完成，免 sudo）
- `unitree_mujoco/`：官方 MuJoCo 仿真器。`simulate/mujoco` 软链到本机 `/home/user/mujoco-3.4.0`。
  C++ 编译产物在 `unitree_mujoco/simulate/build/unitree_mujoco`。
- **键盘虚拟手柄**是对官方 `unitree_mujoco` 的本地改动（因为官方只支持真手柄，无手柄就没法切 FSM）：
  - `simulate/config.yaml`：`use_joystick: 2`、`domain_id: 0`
  - `simulate/src/physics_joystick.h`：新增 `KeyboardJoystick` 类
  - `simulate/src/unitree_sdk2_bridge.h`：`use_joystick==2` 时启用它
  - `simulate/src/main.cc`：`user_key_cb` 把按键映射到虚拟手柄
  - 实现要点：FSM 转换是 `LT + A.on_pressed`（轴+按钮边沿），LT 轴有平滑延迟，所以代码里
    **LT 立即生效、A/B 脉冲触发**，规避轴-按钮时序错位。
- go2 控制器：`../unitree_rl_lab/deploy/robots/go2/build/go2_ctrl`（编译见 `../CLAUDE.md` Phase D）。
- 策略：go2_ctrl 自动读 `../unitree_rl_lab/logs/rsl_rl/unitree_go2_velocity/<最新>/{exported/policy.onnx, params/deploy.yaml}`。

## 排错
- 仿真器开不了窗口 → 需要图形显示（本机 `DISPLAY=:1` 已 OK；纯 SSH 无显示则要 EGL/headless）。
- go2_ctrl 连不上 → domain 必须都是 0；接口都用 `lo`。
- 按 O 没反应 → 必须先点中 MuJoCo 窗口让它获得键盘焦点。
