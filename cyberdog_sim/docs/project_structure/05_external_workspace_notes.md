# 外部工作区与生成目录说明

## `/home` 下相关目录

当前 `/home` 下除 `cyberdog_sim` 外，还存在：

```text
/home
├── cyberdog_sim
├── cyberdog_ws
├── eigen-git-mirror
└── lcm
```

## cyberdog_sim

这是本次整理的主要仿真项目。源码集中在：

```text
/home/cyberdog_sim/src
```

构建结果集中在：

```text
/home/cyberdog_sim/build
/home/cyberdog_sim/install
/home/cyberdog_sim/log
```

`install/share` 中可以看到安装后的 ROS2 包资源，例如：

- `cyberdog_description`
- `cyberdog_gazebo`
- `cyberdog_locomotion`
- `cyberdog_msg`
- `cyberdog_visual`

这些是 colcon install space 中的运行时资源副本或符号安装结果。

## cyberdog_ws

`/home/cyberdog_ws` 是另一个 ROS2 工作区，目录结构包含：

```text
cyberdog_ws
├── src
├── build
├── install
└── log
```

其源码包包括：

- `bes_transmit`
- `bridges`
- `cyberdog_ws`
- `manager`
- `motion`
- `mqttc`
- `utils`

从包名和 install 产物看，它更像 Cyberdog 系统/应用工作区，包含协议、管理器、运动动作、MQTT、调试、电子皮肤等模块。它不是本仿真项目的主要源码，但可能提供实机系统侧协议、动作管理或上层业务参考。

## eigen-git-mirror

`/home/eigen-git-mirror` 是 Eigen 源码镜像。Eigen 是项目构建和控制算法大量使用的线性代数依赖。

本项目 README 和 CMake 中都要求 Eigen，`cyberdog_locomotion/common`、`control`、`hardware`、`simbridge` 以及 `cyberdog_gazebo` 都会查找 Eigen。

## lcm

`/home/lcm` 是 LCM 源码。LCM 用于仿真、控制器、可视化和 log 工具之间的通信。

本项目依赖 LCM 的位置：

- `cyberdog_locomotion/common/lcm_type` 定义大量 LCM 消息。
- `cyberdog_locomotion/scripts` 提供 LCM 类型生成、spy、log、logplayer 脚本。
- `cyberdog_gazebo` 链接 LCM 并在插件中处理仿真通信。
- `cyberdog_visual` 订阅 LCM 数据并转为 ROS2 JointState/TF。

## 不建议直接维护的目录

以下目录大多是生成产物或第三方依赖源码，除非明确需要升级依赖或排查构建问题，一般不作为业务源码修改对象：

- `/home/cyberdog_sim/build`
- `/home/cyberdog_sim/install`
- `/home/cyberdog_sim/log`
- `/home/cyberdog_ws/build`
- `/home/cyberdog_ws/install`
- `/home/cyberdog_ws/log`
- `/home/eigen-git-mirror/build`
- `/home/lcm/build`

