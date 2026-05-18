# /home 整体目录结构

以下结构按当前 `/home` 实际内容整理，跳过了 `.git` 内部对象、构建中间文件的深层展开，以及大量生成的 `install/`/`log/` 内容。完整源码入口和高层目录已列出。

## 顶层结构

```text
/home
├── cyberdog_sim
├── cyberdog_ws
├── eigen-git-mirror
└── lcm
```

## cyberdog_sim

机械狗 Gazebo 仿真主项目。源码由 `cyberdog_locomotion` 和 `cyberdog_simulator` 两个仓库组成。

```text
/home/cyberdog_sim
├── README.md
├── LICENSE
├── cyberdog_sim.repos
├── docs
│   └── project_structure
├── src
│   ├── cyberdog_locomotion
│   │   ├── common
│   │   │   ├── config
│   │   │   ├── include
│   │   │   ├── lcm_type
│   │   │   ├── src
│   │   │   └── third_party
│   │   ├── control
│   │   │   ├── include
│   │   │   ├── motion_list
│   │   │   ├── offline_trajectory
│   │   │   ├── rl_models
│   │   │   ├── src
│   │   │   ├── third_party
│   │   │   └── user
│   │   ├── docker
│   │   ├── document
│   │   ├── hardware
│   │   │   ├── include
│   │   │   ├── json
│   │   │   └── src
│   │   ├── scripts
│   │   └── simbridge
│   │       ├── include
│   │       └── src
│   └── cyberdog_simulator
│       ├── cyberdog_example
│       │   ├── include
│       │   └── src
│       ├── cyberdog_gazebo
│       │   ├── include
│       │   ├── launch
│       │   ├── media
│       │   ├── model
│       │   ├── script
│       │   ├── src
│       │   ├── third-party
│       │   └── world
│       ├── cyberdog_msg
│       │   └── msg
│       ├── cyberdog_robot
│       │   └── cyberdog_description
│       │       ├── launch
│       │       ├── meshes
│       │       ├── rviz
│       │       └── xacro
│       ├── cyberdog_simulator
│       └── cyberdog_visual
│           ├── include
│           ├── launch
│           ├── lcm_type
│           ├── rviz
│           └── src
├── build
├── install
└── log
```

## cyberdog_ws

Cyberdog 系统/实机侧 ROS2 工作区，包含上层通信、协议、系统启动、管理器、运动管理和通用工具。

```text
/home/cyberdog_ws
├── src
│   ├── bes_transmit
│   │   ├── include
│   │   └── src
│   ├── bridges
│   │   ├── cyberdog_grpc
│   │   │   ├── include
│   │   │   ├── protos
│   │   │   └── src
│   │   ├── embed_protocol
│   │   │   ├── include
│   │   │   └── test
│   │   ├── params
│   │   │   └── toml_config
│   │   └── protocol
│   │       ├── lcm
│   │       └── ros
│   │           ├── action
│   │           ├── msg
│   │           └── srv
│   ├── cyberdog_ws
│   │   ├── cyberdog_bringup
│   │   │   ├── automatic
│   │   │   ├── bringup
│   │   │   ├── config
│   │   │   └── doc
│   │   ├── third_party
│   │   │   ├── cpp_httplib
│   │   │   ├── filesystem
│   │   │   ├── nvinference
│   │   │   ├── rapidjson
│   │   │   ├── toml
│   │   │   ├── xpack
│   │   │   └── zxing
│   │   ├── tools
│   │   └── visions
│   ├── manager
│   │   ├── black_box
│   │   ├── cyberdog_manager
│   │   ├── cyberdog_permissions
│   │   ├── low_power_consumption
│   │   ├── manager_base
│   │   └── user_info_manager
│   ├── motion
│   │   ├── elec_skin
│   │   ├── motion_action
│   │   ├── motion_bridge
│   │   ├── motion_manager
│   │   ├── motion_utils
│   │   └── skin_manager
│   ├── mqttc
│   │   ├── include
│   │   └── src
│   └── utils
│       ├── cyberdog_common
│       ├── cyberdog_debug
│       ├── cyberdog_machine
│       ├── cyberdog_parameter
│       └── cyberdog_system
├── build
├── install
└── log
```

## eigen-git-mirror

Eigen 第三方线性代数库源码镜像。

```text
/home/eigen-git-mirror
├── Eigen
│   └── src
│       ├── Cholesky
│       ├── Core
│       ├── Eigenvalues
│       ├── Geometry
│       ├── LU
│       ├── QR
│       ├── SVD
│       ├── SparseCore
│       └── ...
├── unsupported
│   ├── Eigen
│   ├── bench
│   ├── doc
│   └── test
├── bench
├── blas
├── cmake
├── debug
├── demos
├── doc
├── failtest
├── lapack
├── scripts
├── test
└── build
```

## lcm

LCM 第三方通信库源码。

```text
/home/lcm
├── lcm
├── lcmgen
├── lcm-logger
├── lcm-python
├── lcm-java
├── lcm-lua
├── lcm-go
├── lcm-dotnet
├── lcm-lite
├── lcm-cmake
├── lcm-pkgconfig
├── examples
│   ├── c
│   ├── cpp
│   ├── csharp
│   ├── go
│   ├── java
│   ├── lcm-spy
│   ├── lua
│   ├── matlab
│   ├── python
│   └── types
├── test
│   ├── c
│   ├── cpp
│   ├── go
│   ├── gtest
│   ├── java
│   ├── lua
│   ├── python
│   └── types
├── docs
├── cmake
├── docker
├── WinSpecific
├── m4macros
└── build
```

## 生成目录说明

以下目录是构建、安装或日志产物，不是主要源码入口：

```text
/home/cyberdog_sim/build
/home/cyberdog_sim/install
/home/cyberdog_sim/log
/home/cyberdog_ws/build
/home/cyberdog_ws/install
/home/cyberdog_ws/log
/home/eigen-git-mirror/build
/home/lcm/build
```

`.git/` 目录记录仓库元数据，通常不用于功能阅读。

