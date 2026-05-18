# 项目总览

## 项目定位

`cyberdog_sim` 是机械狗仿真工作区，目标是在 Ubuntu 20.04 + ROS2 Galactic + Gazebo 环境下运行四足机器人 Cyberdog 的仿真、控制和可视化。根目录 README 说明它整合了两个上游仓库：

- `src/cyberdog_locomotion`：四足机器人运动控制代码库，基于 MIT Cheetah Software 思路构建。
- `src/cyberdog_simulator`：Gazebo 仿真、机器人描述、ROS2 消息和 RViz 可视化。

`cyberdog_sim.repos` 指向的两个仓库为：

- `https://github.com/MiRoboticsLab/cyberdog_simulator.git`
- `https://github.com/MiRoboticsLab/cyberdog_locomotion.git`

## 技术栈

- ROS2 Galactic：包管理、launch、消息接口、RViz、robot_state_publisher。
- Gazebo Classic：物理仿真、world 加载、机器人模型加载、模型插件和传感器插件。
- LCM：运动控制器、Gazebo 插件和可视化节点之间的高频状态/控制数据通信。
- CMake/ament_cmake/colcon：构建 C++ 库、插件、ROS2 节点和消息接口。
- Eigen：线性代数、动力学、控制算法。
- yaml-cpp、cpptoml、rapidjson：参数和动作配置解析。
- qpOASES、Goldfarb_Optimizer：MPC/WBC 等控制算法中使用的优化求解组件。

## 源码与生成目录边界

需要重点阅读和维护的源码：

```text
/home/cyberdog_sim
├── README.md
├── cyberdog_sim.repos
└── src
    ├── cyberdog_locomotion
    └── cyberdog_simulator
```

构建/安装/日志生成目录：

```text
/home/cyberdog_sim
├── build    # colcon/CMake 中间文件和目标文件
├── install  # colcon install space，包含安装后的库、可执行文件、share 资源
└── log      # colcon 构建日志
```

除非需要排查构建问题，通常不应把 `build/`、`install/`、`log/` 当作源码分析重点。

## 构建与启动入口

根 README 推荐构建方式：

```bash
source /opt/ros/galactic/setup.bash
colcon build --merge-install --symlink-install --packages-up-to cyberdog_locomotion cyberdog_simulator
```

一键启动脚本：

```bash
python3 src/cyberdog_simulator/cyberdog_gazebo/script/launchsim.py
```

拆分启动方式：

```bash
ros2 launch cyberdog_gazebo gazebo.launch.py
ros2 launch cyberdog_gazebo cyberdog_control_launch.py
ros2 launch cyberdog_visual cyberdog_visual.launch.py
```

## 主要产物

- Gazebo 插件：
  - `legged_plugin`
  - `foot_contact_plugin`
- 控制器可执行文件：
  - `cyberdog_control`
- 可视化节点：
  - `cyberdog_visual`
- ROS2 消息：
  - `cyberdog_msg/msg/ApplyForce.msg`
  - `cyberdog_msg/msg/YamlParam.msg`
- 机器人描述与资源：
  - xacro：`robot.xacro`、`leg.xacro`、`gazebo.xacro` 等
  - mesh：`body.dae`、`hip.dae`、`knee.dae` 等
  - world：`simple.world`、`race.world`、`race2024.world`、`race2025.world`

