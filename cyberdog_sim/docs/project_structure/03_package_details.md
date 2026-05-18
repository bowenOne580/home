# 包与模块职责

## cyberdog_locomotion

`cyberdog_locomotion` 是运动控制核心包。顶层 `CMakeLists.txt` 提供多个构建选项：

- `BUILD_CYBERDOG2`：选择 Cyberdog2 相关编译定义。
- `BUILD_SIMULATOR`：仿真相关构建开关。
- `BUILD_HARDWARE`：实机硬件驱动构建开关。
- `BUILD_CONTROL`：控制器构建开关。
- `ONBOARD_BUILD`：是否按机载环境编译。
- `BUILD_ROS`：是否作为 ROS2/colcon 包构建。

构建逻辑：

- 始终构建 `common`。
- `ONBOARD_BUILD=ON` 时构建 `hardware` 和 `control`，控制器链接硬件桥。
- `ONBOARD_BUILD=OFF` 时构建 `simbridge` 和 `control`，控制器链接仿真桥。
- `BUILD_ROS=ON` 时执行 `ament_package()`，并把 `cyberdog_control` 安装到 `lib/cyberdog_locomotion`。

### common

`common` 构建为共享库，依赖 Eigen、LCM、ParamHandler、cpptoml。它提供控制系统的基础数据结构和工具：

- 机器人动力学：`dynamics/cyberdog.hpp`、`quadruped.hpp`、`floating_base_model.hpp`。
- 腿部控制和估计器容器：`controllers/leg_controller.hpp`、`state_estimator_container.hpp`。
- 参数系统：`control_parameters/`、`parameters/`。
- 命令接口：`command_interface/`。
- 仿真数据结构：`sim_utilities/`。
- LCM 类型：`common/lcm_type/lcm/*.lcm`。

常见 LCM 类型包括：

- 控制命令/反馈：`leg_control_command_lcmt`、`leg_control_data_lcmt`、`robot_control_cmd_lcmt`。
- 仿真通信：`simulator_lcmt`、`sim_command_t`。
- 状态估计：`state_estimator_lcmt`、`localization_lcmt`。
- 传感器/电源：`microstrain_lcmt`、`bms_lcmt`、`spi_data_t`、`spi_command_t`。
- 可视化/地图：`visualization_lcmt`、`heightmap_t`、`traversability_map_t`。

### control

`control` 构建为共享库，链接 `common`、`qpOASES`、`Goldfarb_Optimizer`、LCM 和 pthread。它实现实际运动控制算法。

主要子模块：

- `balance_controller`：平衡控制器。
- `convex_mpc`：步态定义、凸 MPC 运动控制和线性 MPC 求解接口。
- `estimator`：方向、触地、足端力触地、位置速度、地形、电池估计。
- `fsm_states`：控制状态机，包括被动、站立恢复、平衡站立、移动、姿态控制、跳跃、阻尼、双腿站立、RL 状态等。
- `offline_optimization_controller`：基于离线轨迹的动作控制。
- `position_controller`：位置控制器。
- `trajectory`：身体和足端轨迹生成。
- `wbc`、`wbc_ctrl`：全身控制、任务、接触约束和运动控制任务集合。
- `motion_list`：预置动作和用户自定义动作配置。
- `offline_trajectory`：跳跃等动作的离线轨迹数据。
- `rl_models`：RL 控制相关模型文件。
- `user`：`cyberdog_control` 可执行程序入口。

`control/user/main.cpp` 创建 `CyberdogController` 并调用 `SubMain()`，是运控程序启动入口。

### simbridge

`simbridge` 在仿真模式下连接控制器和仿真器。`simulation_bridge.cpp` 通过共享内存等待仿真器数据，按仿真器提供的模式执行：

- 控制参数请求处理。
- 控制器单步运行。
- 空转等待。
- 退出。

该模块是 Gazebo 仿真循环与 `CyberdogController` 控制循环之间的桥。

### hardware

`hardware` 是实机运行相关模块，仿真时一般不是主路径。它包含：

- SPI、电机、IMU、BMS、遥控和串口处理。
- 机载 manager 程序。
- 硬件参数、标定和滤波工具。

当 `ONBOARD_BUILD=ON` 时，`cyberdog_control` 链接 `hardware`。

## cyberdog_gazebo

`cyberdog_gazebo` 是 Gazebo 物理仿真包，构建两个 Gazebo 插件：

- `legged_plugin`：模型插件。
- `foot_contact_plugin`：足端接触传感器插件。

`legged_plugin` 的职责：

- 在 Gazebo 中加载机器人 model。
- 读取机器人关节、IMU、足端接触传感器。
- 维护关节位置、速度、力矩和控制侧坐标映射。
- 订阅 ROS2 `apply_force`，对指定 link 施加外力。
- 通过 LCM 与控制程序交换仿真状态和控制命令。
- 使用 `SimParam` 处理仿真参数。

`launch/gazebo.launch.py` 的职责：

- 设置 `GAZEBO_MODEL_PATH` 和 `GAZEBO_PLUGIN_PATH`。
- 根据 xacro 生成 URDF。
- 启动 Gazebo server/client。
- 调用 `/spawn_entity` 把机器人放入 world。
- 支持 `use_lidar`、`hang_robot`、`wname`、`rname` 等参数。

其他 launch：

- `gazebo_nav.launch.py`：默认启用激光雷达。
- `heightmap_gazebo.launch.py`：默认加载 `heightmap` world，初始高度更高。
- `race_gazebo.launch.py`：默认加载 `race` world。
- `cyberdog_control_launch.py`：定位安装后的 `cyberdog_control` 并执行 `./cyberdog_control m s`。

## cyberdog_description

路径：`cyberdog_robot/cyberdog_description`

该包提供机器人结构描述：

- `xacro/robot.xacro`：机器人主描述文件。
- `xacro/leg.xacro`：腿部结构。
- `xacro/gazebo.xacro`：Gazebo 插件、传感器和仿真属性。
- `xacro/transmission.xacro`：传动/关节控制描述。
- `meshes/`：机器人视觉模型。
- `launch/cyberdog_description.launch.py`：单独启动 joint_state_publisher、robot_state_publisher 和 RViz 查看模型。

Gazebo launch 与 visual launch 都依赖该包生成 `robot_description`。

## cyberdog_visual

`cyberdog_visual` 是 LCM 到 ROS2/RViz 的可视化桥。

它构建可执行文件 `cyberdog_visual`，运行时：

- 从参数读取 `robot_description`、`publish_frequency`、`joint_state_topic`、`use_state_estimator`。
- 解析 URDF，获得关节列表和 root link。
- 从 LCM 接收：
  - `state_estimator` 或 `global_to_robot`：机器人位姿。
  - `leg_control_data`：腿部关节状态。
- 发布：
  - `sensor_msgs/msg/JointState`
  - TF transform
- 配合 `robot_state_publisher` 和 RViz 展示机器人运动。

launch 文件：

- `cyberdog_visual.launch.py`：用于实时仿真可视化，默认 `use_sim_time=true`。
- `cyberdog_lcm_repaly.launch.py`：用于 LCM log 回放可视化，默认 `use_state_estimator=false`。

## cyberdog_msg

该包通过 `rosidl_generate_interfaces()` 生成两个 ROS2 消息：

`ApplyForce.msg`：

```text
string link_name
float64 time
float64[3] force
float64[3] rel_pos
```

用于向 Gazebo 插件发送外力作用目标、持续时间、力向量和相对作用点。

`YamlParam.msg`：

```text
uint64 DOUBLE = 1
uint64 S64 = 2
uint64 VEC_X_DOUBLE = 3
uint64 MAT_X_DOUBLE = 4

string name
uint64 kind
int64 s64_value
float64 double_value
float64[12] vecxd_value
int64 is_user
```

用于传递控制/仿真参数名、类型和值。

## cyberdog_example

示例包，依赖 `cyberdog_msg`、`std_msgs`、`rclcpp` 和 `rclcpp_action`。主要用于演示命令和消息发送：

- `keybroad_commander.cpp`：键盘命令控制示例。
- `cyberdogmsg_sender.cpp`：Cyberdog 自定义消息发送示例。

## cyberdog_simulator 元包

`cyberdog_simulator` 包本身没有复杂源码，主要通过 `exec_depend` 聚合：

- `cyberdog_msg`
- `cyberdog_gazebo`
- `cyberdog_description`
- `cyberdog_visual`
- `cyberdog_example`

它用于让 colcon 可以按包依赖一次性构建和安装仿真相关组件。

