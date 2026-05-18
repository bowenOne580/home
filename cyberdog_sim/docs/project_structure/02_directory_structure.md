# 目录结构说明

## 根目录 `/home/cyberdog_sim`

```text
cyberdog_sim
├── README.md
├── LICENSE
├── cyberdog_sim.repos
├── src
├── build
├── install
└── log
```

- `README.md`：项目安装、依赖、构建、启动和 LCM log 回放说明。
- `LICENSE`：项目许可证文件。
- `cyberdog_sim.repos`：vcstool 仓库清单，用于拉取 `cyberdog_locomotion` 和 `cyberdog_simulator`。
- `src/`：主要源码目录。
- `build/`：colcon/CMake 构建中间产物。
- `install/`：构建安装后的库、可执行文件、ROS2 share 资源和环境脚本。
- `log/`：colcon 构建日志。

## `src/`

```text
src
├── cyberdog_locomotion
└── cyberdog_simulator
```

- `cyberdog_locomotion`：运动控制核心。包含机器人模型参数、控制器、状态估计、FSM、MPC/WBC、LCM 消息、仿真桥接和硬件桥接。
- `cyberdog_simulator`：仿真与可视化层。包含 Gazebo 插件、world/model 资源、机器人描述、ROS2 消息、RViz 可视化节点和示例程序。

## `src/cyberdog_locomotion`

```text
cyberdog_locomotion
├── common
├── control
├── hardware
├── simbridge
├── scripts
├── docker
├── document
├── CMakeLists.txt
├── package.xml
├── README.md
└── README_en.md
```

- `common/`：控制器和桥接层共享的基础库。
  - `include/dynamics/`：四足机器人动力学、浮动基模型、空间惯量等。
  - `include/controllers/`：腿部控制器、状态估计容器等。
  - `include/control_parameters/`：控制参数接口与参数集合。
  - `include/command_interface/`：遥控器、手柄等命令输入接口。
  - `include/math/`：姿态、旋转和数学工具。
  - `include/sim_utilities/`：仿真侧 IMU、spine board、可视化数据结构。
  - `include/utilities/`：周期任务、计时、异常处理和通用工具。
  - `config/`：Cyberdog/Cyberdog2 机器人参数、SPI 参数、控制用户参数、仿真默认参数和标定参数。
  - `lcm_type/`：LCM 消息定义和生成脚本。
  - `third_party/`：ParamHandler、cpptoml、rapidjson 等本地依赖。
- `control/`：运动控制算法和控制器主库。
  - `include/control/balance_controller/`：平衡控制。
  - `include/control/convex_mpc/`：步态、MPC 数据结构和线性 MPC 求解。
  - `include/control/estimator/`：姿态、触地、位置速度、地形、电池等估计器。
  - `include/control/fsm_states/`：控制状态机和状态节点，如 passive、locomotion、recovery stand、pose control、RL reset/rapid 等。
  - `include/control/offline_optimization_controller/`：离线轨迹和跳跃动作控制。
  - `include/control/position_controller/`：位置控制。
  - `include/control/trajectory/`：身体和足端摆动轨迹。
  - `include/control/wbc/`、`include/control/wbc_ctrl/`：全身控制任务、接触约束和控制任务集合。
  - `motion_list/`：预置动作、用户动作和步态 TOML/TXT 配置，区分 `cyberdog` 与 `cyberdog2`。
  - `offline_trajectory/`：跳跃等离线优化轨迹数据。
  - `rl_models/`：Cyberdog2 强化学习相关模型参数文件。
  - `third_party/`：qpOASES、Goldfarb_Optimizer。
  - `user/`：控制器可执行文件入口，生成 `cyberdog_control`。
- `hardware/`：实机硬件桥接和管理代码。
  - `include/hardware/`：SPI、串口、BMS、遥控、IMU 标定、滤波工具等接口。
  - `src/`：硬件桥、串口、manager 等实现。
  - `json/`：工厂/硬件相关配置。
- `simbridge/`：仿真桥接层。
  - 使用共享内存连接仿真器和控制器。
  - 在非 `ONBOARD_BUILD` 时，`cyberdog_control` 链接该库而不是硬件库。
- `scripts/`：LCM 类型生成、LCM spy/log/logplayer、部署到机器人、网络配置等辅助脚本。
- `docker/`：实机交叉编译 Dockerfile 和说明。
- `document/`：第三方许可证资料。

## `src/cyberdog_simulator`

```text
cyberdog_simulator
├── cyberdog_gazebo
├── cyberdog_robot
├── cyberdog_visual
├── cyberdog_msg
├── cyberdog_example
├── cyberdog_simulator
├── CMakeLists.txt
├── package.xml
└── ReadMe.md
```

- `cyberdog_gazebo/`：Gazebo 仿真包。
  - `src/legged_plugin.cpp`：机器人模型插件，读取 Gazebo 关节、IMU、足端接触等状态，处理外力命令，并通过 LCM/ROS2 与控制侧交互。
  - `src/foot_contact_plugin.cpp`：Gazebo ContactSensor 插件，用于足端接触传感器激活和更新挂接。
  - `src/lcmhandler.cpp`：LCM 收发处理。
  - `src/legged_simparam.cpp`：仿真参数处理。
  - `include/`：Gazebo 插件、LCM、仿真参数和节点执行器头文件。
  - `launch/`：Gazebo、导航、赛道、高度地图和控制器启动文件。
  - `world/`：Gazebo world 文件。
  - `model/`：赛道和障碍物 STL 模型资源。
  - `media/`：Gazebo 材质资源。
  - `script/`：一键启动 Gazebo、控制器、可视化的脚本。
  - `third-party/ParamHandler/`：参数处理依赖。
- `cyberdog_robot/cyberdog_description/`：机器人 URDF/xacro 描述包。
  - `xacro/`：机器人本体、腿部、Gazebo 插件和 transmission 描述。
  - `meshes/`：机身、髋关节、膝关节等 DAE 模型。
  - `launch/`：单独查看机器人描述的 RViz launch。
  - `rviz/`：机器人描述 RViz 配置。
- `cyberdog_visual/`：RViz 可视化节点。
  - 从 LCM 接收机器人位姿和关节状态。
  - 发布 `sensor_msgs/JointState` 和 TF。
  - 启动 `robot_state_publisher` 与 RViz。
- `cyberdog_msg/`：ROS2 自定义消息。
  - `ApplyForce.msg`：对指定 link 施加外力。
  - `YamlParam.msg`：控制/仿真参数传输结构。
- `cyberdog_example/`：示例程序。
  - `keybroad_commander.cpp`：键盘控制示例。
  - `cyberdogmsg_sender.cpp`：消息发送示例。
- `cyberdog_simulator/`：元包，用于把 msg、gazebo、description、visual、example 组合成一个仿真包集合。

