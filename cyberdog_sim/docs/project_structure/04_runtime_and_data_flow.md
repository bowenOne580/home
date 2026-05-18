# 运行流程与数据流

## 标准仿真启动流程

项目 README 给出两种启动方式。

一键启动：

```bash
python3 src/cyberdog_simulator/cyberdog_gazebo/script/launchsim.py
```

拆分启动：

```bash
source /opt/ros/galactic/setup.bash
source install/setup.bash
ros2 launch cyberdog_gazebo gazebo.launch.py

source /opt/ros/galactic/setup.bash
source install/setup.bash
ros2 launch cyberdog_gazebo cyberdog_control_launch.py

source /opt/ros/galactic/setup.bash
source install/setup.bash
ros2 launch cyberdog_visual cyberdog_visual.launch.py
```

## Gazebo 启动链路

`cyberdog_gazebo/launch/gazebo.launch.py` 执行以下动作：

1. 找到 `cyberdog_gazebo`、`gazebo_ros` 和机器人描述包。
2. 设置 Gazebo 环境变量：
   - `GAZEBO_MODEL_PATH`
   - `GAZEBO_PLUGIN_PATH`
3. 根据 `wname` 选择 world，例如 `simple.world`、`race.world`。
4. 读取 `cyberdog_description/xacro/robot.xacro`，按 `hang_robot`、`use_lidar` 参数生成 URDF。
5. 启动 `gzserver`，可选启动 `gzclient`。
6. 通过 `/spawn_entity` 服务把机器人插入 Gazebo。

机器人被插入后，xacro 中声明的 Gazebo 插件会被加载，`legged_plugin` 开始参与仿真循环。

## 控制器启动链路

`cyberdog_gazebo/launch/cyberdog_control_launch.py` 定位安装目录下的 `cyberdog_locomotion` 可执行文件，并执行：

```bash
./cyberdog_control m s
```

`cyberdog_control` 的入口在：

```text
src/cyberdog_locomotion/control/user/main.cpp
```

入口创建 `CyberdogController` 并调用 `SubMain()`。在仿真构建下，控制器链接 `simbridge`，通过共享内存和仿真器交互，而不是直接访问实机硬件。

## Gazebo 与控制器的数据链路

核心链路可以理解为：

```text
Gazebo world/model
  ↓ 传感器与关节状态
cyberdog_gazebo::legged_plugin
  ↓ LCM / 共享内存 / 仿真参数
cyberdog_locomotion::simbridge
  ↓
CyberdogController
  ↓ 控制命令
simbridge / LCM
  ↓
legged_plugin
  ↓
Gazebo 关节力矩/运动更新
```

`legged_plugin` 在 Gazebo 中读取：

- 关节位置、速度、力矩。
- IMU 数据。
- 四足接触传感器。
- 外力命令 topic `apply_force`。

控制器侧根据状态估计、FSM、MPC/WBC、轨迹规划等模块生成腿部控制命令，再返回仿真插件执行。

## 可视化链路

`cyberdog_visual.launch.py` 启动三个节点：

- `cyberdog_visual`
- `robot_state_publisher`
- `rviz2`

数据流：

```text
LCM: state_estimator 或 global_to_robot
LCM: leg_control_data
  ↓
cyberdog_visual
  ↓
ROS2 JointState + TF
  ↓
robot_state_publisher
  ↓
RViz
```

`cyberdog_visual` 会读取 URDF 的关节列表，把 LCM 中的腿部状态映射为 ROS2 `JointState`，同时发布机器人根坐标系的 TF。

## LCM log 回放链路

项目支持把实机或仿真记录的 LCM log 在 RViz 中回放。

启动可视化：

```bash
ros2 launch cyberdog_visual cyberdog_lcm_repaly.launch.py
```

生成 LCM 类型并启动回放：

```bash
cd src/cyberdog_locomotion/scripts
./make_types.sh
./launch_lcm_logplayer.sh
```

回放时，`cyberdog_visual` 从 LCM log 中读取位姿与关节状态，再发布 ROS2 可视化数据。

## World、模型与场景资源

Gazebo world 位于：

```text
src/cyberdog_simulator/cyberdog_gazebo/world
├── simple.world
├── race.world
├── race2024.world
└── race2025.world
```

赛道和障碍模型位于：

```text
src/cyberdog_simulator/cyberdog_gazebo/model
├── race2024_meshes
├── race2025_meshes
└── race2026_meshes
```

`launch/gazebo.launch.py` 默认使用 `simple` world；`race_gazebo.launch.py` 默认使用 `race` world。其他 world 可以通过 `wname:=...` 传入。

## 关键参数

Gazebo launch 常用参数：

- `headless`：是否不启动 Gazebo GUI。
- `use_simulator`：是否启动仿真器。
- `paused`：启动时是否暂停仿真。
- `use_sim_time`：是否使用仿真时间。
- `gui`：是否启用 Gazebo GUI。
- `hang_robot`：是否按调试/悬挂模式生成机器人描述。
- `use_lidar`：是否启用激光雷达。
- `rname`：机器人名称，默认 `cyberdog`。
- `wname`：world 名称，默认 `simple`。

