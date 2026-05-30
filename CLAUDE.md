# unitreeGo2 — 宇树 Go2 强化学习 train → sim2sim → sim2real（官方 unitree_rl_lab）

基于**官方 `unitree_rl_lab`** 的 Go2 工作区。今晚已在本机（RTX 4090，训练机）跑通到 **sim2sim**：
训练 Go2 速度策略 → 导出 `policy.onnx` → 官方 C++ 控制器 `go2_ctrl` 经 DDS 驱动 `unitree_mujoco`，
**Go2 在 MuJoCo 里能站立、跑策略、向前走**。真机 sim2real 留给现场笔记本。

## 目录
```
unitreeGo2/
├── unitree_rl_lab/        官方整仓：训练(scripts/rsl_rl) + 部署(deploy/robots/go2 C++)
├── unitree_ros/           机器人 URDF 资源（Go2 用 URDF spawn）
├── unitree_sdk2/          DDS + sdk2（头文件 + 预编译库；已本地装到 ~/.local）
├── sim2sim/
│   ├── unitree_mujoco/    官方 MuJoCo 仿真器（+ 本地键盘虚拟手柄改动）
│   ├── run_sim2sim.sh     一键：起仿真 + go2_ctrl，键盘驱动
│   └── README.md
├── sim2real/
│   ├── run_sim2real.sh    真机启动（现场笔记本用，--network <iface>）
│   └── README.md
└── CLAUDE.md
```

## 环境（关键）
- **conda 环境 `atec`**：IsaacLab 2.3.2 / IsaacSim 5.1.0 / rsl-rl-lib 3.1.2 / torch 2.7+cu128 —— 与官方要求匹配。
  - Python：`/home/user/miniconda3/envs/atec/bin/python`；脚本里用 `conda run -n atec ...`（别用裸 `conda activate`）。
  - `ISAACLAB_PATH=/home/user/IsaacLab_2.3.2`（已写入 atec 的 activate.d）。
- 不要用 `isaaclab` 环境（IsaacLab 0.41/IsaacSim 4.5，太旧）。

## 全流程命令

### 训练（Phase C）
```bash
cd unitree_rl_lab
# 冒烟（验证管线）
conda run -n atec python scripts/rsl_rl/train.py --task Unitree-Go2-Velocity --headless --num_envs 64 --max_iterations 10
# 正式训练（1500 iter ~十几分钟到 mean reward ~29；想更稳就加大 max_iterations 过夜跑）
conda run -n atec python scripts/rsl_rl/train.py --task Unitree-Go2-Velocity --headless --max_iterations 1500
```
输出：`logs/rsl_rl/unitree_go2_velocity/<时间戳>/{model_*.pt, params/deploy.yaml}`。

### 导出策略（Phase C）
```bash
conda run -n atec python scripts/rsl_rl/play.py --task Unitree-Go2-Velocity --headless --num_envs 1
# 它在进入回放循环前导出 exported/{policy.onnx, policy.pt}，导出后可 Ctrl-C / kill。
```
产物：`logs/rsl_rl/unitree_go2_velocity/<时间戳>/exported/policy.onnx`。go2_ctrl 会自动选最新含 `exported/` 的 run。

### sim2sim（Phase E）—— 已验证
```bash
cd sim2sim && ./run_sim2sim.sh
# 点中 MuJoCo 窗口：O 站立 → P 跑策略 → ↑ 前进 / ←→ 转向。详见 sim2sim/README.md。
```

### sim2real —— 现场笔记本
见 `sim2real/README.md`。本质上只是把 `go2_ctrl --network` 的接口从 `lo` 换成真机网卡名，用真手柄操作。

## 编译部署侧（Phase D，全程免 sudo）
> 本机 5 个依赖(libyaml-cpp/boost/eigen/spdlog/fmt)已装；sdk2 是预编译库；故**不需要 sudo / apt**。
```bash
# 1) sdk2 本地装到 ~/.local（满足 unitree_mujoco 的 find_package）
cd unitree_sdk2 && mkdir -p build_local && cd build_local
cmake -DCMAKE_INSTALL_PREFIX=$HOME/.local .. && make install     # 无 sudo

# 2) 编 go2_ctrl（用环境变量指向本地 sdk2，不改官方 CMakeLists）
cd unitree_rl_lab/deploy/robots/go2 && mkdir -p build && cd build
SDK=/home/user/Desktop/WHD/unitreeGo2/unitree_sdk2
CPATH="$SDK/include:$SDK/thirdparty/include:$SDK/thirdparty/include/ddscxx" \
LIBRARY_PATH="$SDK/lib/x86_64:$SDK/thirdparty/lib/x86_64" \
cmake .. && make -j4                                              # 产出 go2_ctrl

# 3) 编 unitree_mujoco（mujoco 用本机 3.4.0；glfw 已源码装到 ~/.local）
ln -sfn /home/user/mujoco-3.4.0 sim2sim/unitree_mujoco/simulate/mujoco
cd sim2sim/unitree_mujoco/simulate && mkdir -p build && cd build
cmake -DCMAKE_PREFIX_PATH=$HOME/.local .. && make -j4
```
**运行时**需要 `LD_LIBRARY_PATH` 含：`~/.local/lib`（sdk2 DDS + glfw）、`unitree_sdk2/thirdparty/lib/x86_64`、
`unitree_rl_lab/deploy/thirdparty/onnxruntime-*/lib`、`/home/user/mujoco-3.4.0/lib`。（run_sim2sim.sh 已设好。）

## 本地改动清单（相对官方仓库）
1. `unitree_rl_lab/source/.../assets/robots/unitree.py`：设 `UNITREE_ROS_DIR`，Go2 spawn 从 USD 切到 **URDF**（IsaacSim 5.1 推荐）。
2. `unitree_rl_lab/scripts/rsl_rl/play.py`：`pretrained_checkpoint` 导入改为容错（IsaacLab 2.3.2 无此模块；仅 `--use_pretrained_checkpoint` 才需要）。
3. `unitree_rl_lab/deploy/thirdparty/onnxruntime-*/lib/`：补 `libonnxruntime.so` 软链（仓库只带版本号 .so）。
4. `sim2sim/unitree_mujoco/`：键盘虚拟手柄（config.yaml + physics_joystick.h + unitree_sdk2_bridge.h + main.cc），详见 `sim2sim/README.md`。

## 关键坑 / 注意
- **Go2 不自带预训练策略**（只有 g1 带），必须先训练 + 导出才能 sim2sim。
- **domain_id 必须一致**：go2_ctrl 固定 domain 0（`deploy/robots/go2/main.cpp`），sim 的 `config.yaml` 也设 0。
- **策略路径自动解析**：`policy_dir: ../../../logs/rsl_rl/unitree_go2_velocity` → 训练输出目录，自动取最新含 `exported/` 的 run（`deploy/include/param.h::parser_policy_dir`）。无需软链。
- **FSM 组合键时序**：`LT + A.on_pressed` 是轴+按钮边沿；键盘虚拟手柄用“LT 立即生效 + A/B 脉冲”规避平滑延迟错位。
- **地形**：Go2-Velocity 默认 `COBBLESTONE_ROAD_CFG`≈平地（rough/楼梯在 `tasks/.../go2/velocity_env_cfg.py` 里注释着）。
  要练台阶/起伏：放开那些 sub_terrains（如 `pyramid_stairs` step 0.05–0.10）再长训。
- sim 的 viewer 需要图形显示（本机 `DISPLAY=:1` OK）。按 O 前先点中 MuJoCo 窗口拿焦点。
