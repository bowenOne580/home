# LCM 与 Eigen 目录说明

`/home/lcm` 与 `/home/eigen-git-mirror` 是当前环境中的第三方依赖源码目录。它们不是 Cyberdog 业务代码，但被 `cyberdog_sim` 和 `cyberdog_ws` 多个模块依赖。

## /home/lcm

LCM 全称 Lightweight Communications and Marshalling。README 说明它面向实时系统，提供低延迟、高带宽的发布/订阅通信、消息序列化、类型安全代码生成、日志记录和回放能力。

Cyberdog 项目中 LCM 的用途：

- 运控、仿真和可视化之间传递高频状态/控制数据。
- 支持 LCM spy、log、logplayer 等调试/回放工具。
- 生成 C/C++/Python/Java 等语言绑定。

### 目录结构

```text
/home/lcm
├── lcm              # LCM 核心库
├── lcmgen           # LCM 类型代码生成器
├── lcm-logger       # 日志记录/回放相关工具
├── lcm-python       # Python 绑定
├── lcm-java         # Java 绑定与 lcm-spy 相关代码
├── lcm-lua          # Lua 绑定
├── lcm-go           # Go 绑定，README 中标为未维护语言之一
├── lcm-dotnet       # .NET/C# 绑定
├── lcm-lite         # 轻量实现
├── lcm-cmake        # CMake 支持
├── lcm-pkgconfig    # pkg-config 支持
├── examples         # 多语言示例
├── test             # 测试用例
├── docs             # 文档和 Doxygen 输出
├── cmake            # CMake 辅助模块
├── docker           # Docker 相关文件
├── WinSpecific      # Windows 平台特定代码
├── m4macros         # autotools/m4 宏
└── build            # 本地构建产物
```

### 与 Cyberdog 的连接点

`cyberdog_sim` 中：

- `src/cyberdog_locomotion/common/lcm_type/lcm`：定义控制、状态估计、仿真和可视化 LCM 类型。
- `src/cyberdog_locomotion/scripts`：提供 LCM 类型生成、spy、log、logplayer 脚本。
- `src/cyberdog_simulator/cyberdog_gazebo`：Gazebo 插件链接 LCM。
- `src/cyberdog_simulator/cyberdog_visual`：订阅 LCM 并转成 ROS2 JointState/TF。

`cyberdog_ws` 中：

- `bridges/protocol/lcm`：系统协议相关 LCM 类型。
- `motion/motion_bridge`：依赖 LCM，用于运动桥接。
- `utils/cyberdog_common`：依赖 LCM。

## /home/eigen-git-mirror

Eigen 是 C++ 线性代数库。当前目录是旧的 GitHub 镜像，README 提示官方仓库已迁移到 `https://gitlab.com/libeigen/eigen`，该镜像已废弃。

Cyberdog 项目中 Eigen 的用途：

- 四足机器人动力学计算。
- 姿态、坐标变换、矩阵/向量运算。
- MPC/WBC、状态估计、轨迹计算等控制算法。
- Gazebo 插件中处理力、关节和姿态数据。

### 目录结构

```text
/home/eigen-git-mirror
├── Eigen             # Eigen 主头文件入口和核心模块
│   └── src           # Core、Geometry、LU、QR、SVD、Sparse 等实现
├── unsupported       # Eigen unsupported 模块
├── bench             # 性能测试
├── blas              # BLAS 兼容相关代码
├── lapack            # LAPACK 兼容相关代码
├── demos             # 示例程序
├── doc               # 文档、示例、片段
├── test              # 测试
├── failtest          # 编译失败预期测试
├── debug             # 调试辅助
├── cmake             # CMake 配置
├── scripts           # 维护脚本
└── build             # 本地构建产物
```

### 与 Cyberdog 的连接点

`cyberdog_sim` 中多处 `CMakeLists.txt` 查找 Eigen：

- `cyberdog_locomotion/common`
- `cyberdog_locomotion/control`
- `cyberdog_locomotion/hardware`
- `cyberdog_locomotion/simbridge`
- `cyberdog_simulator/cyberdog_gazebo`

这些模块都直接参与机器人动力学、控制或仿真物理数据处理，因此 Eigen 是核心数学依赖。

## 维护建议

- `/home/lcm/build` 和 `/home/eigen-git-mirror/build` 是构建目录，不是源码。
- 如果只是阅读 Cyberdog 代码，一般只需知道 LCM 和 Eigen 的职责，不需要修改这两个第三方源码。
- 如果需要升级 Eigen，优先考虑官方 GitLab 仓库，而不是当前旧镜像。

