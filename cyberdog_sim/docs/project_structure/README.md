# Cyberdog 仿真项目结构说明

本文档集整理 `/home/cyberdog_sim` 项目的目录结构、各 ROS2 包职责、主要运行流程和数据链路。该项目是一个 ROS2 + Gazebo + LCM 的四足机器人仿真工作区，整合了运动控制仓库 `cyberdog_locomotion` 与仿真/可视化仓库 `cyberdog_simulator`。

## 文档索引

- [01_project_overview.md](01_project_overview.md)：项目总体定位、依赖、构建产物与源码边界。
- [02_directory_structure.md](02_directory_structure.md)：按目录层级说明各文件夹功能。
- [03_package_details.md](03_package_details.md)：按 ROS2/CMake 包说明模块职责、输入输出和关键文件。
- [04_runtime_and_data_flow.md](04_runtime_and_data_flow.md)：仿真启动流程、Gazebo/控制器/可视化之间的数据流。
- [05_external_workspace_notes.md](05_external_workspace_notes.md)：`/home` 下相关工作区、第三方依赖源码和生成目录说明。
- [06_cyberdog_ws_details.md](06_cyberdog_ws_details.md)：`/home/cyberdog_ws` 工作区源码包结构和功能。
- [07_lcm_eigen_details.md](07_lcm_eigen_details.md)：`/home/lcm` 与 `/home/eigen-git-mirror` 第三方依赖目录说明。
- [08_home_structure.md](08_home_structure.md)：`/home` 下完整高层目录结构树。

## 快速结论

项目源码主要在：

- `/home/cyberdog_sim/src/cyberdog_locomotion`：运动控制、机器人动力学、状态估计、MPC/WBC/FSM、LCM 类型、仿真桥接和硬件桥接。
- `/home/cyberdog_sim/src/cyberdog_simulator`：Gazebo 插件、world/model 资源、机器人 xacro/mesh 描述、ROS2 消息、RViz 可视化和示例节点。

项目根目录下的 `build/`、`install/`、`log/` 是 colcon 构建生成目录，不是主要手写源码。
