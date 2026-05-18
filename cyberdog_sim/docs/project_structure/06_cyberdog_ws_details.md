# cyberdog_ws 工作区说明

`/home/cyberdog_ws` 是另一个 ROS2 工作区，和 `cyberdog_sim` 的仿真目标不同，它更接近 Cyberdog 实机/系统软件工作区。该工作区包含系统启动、协议接口、App 通信、运动管理、设备管理、通用工具和若干第三方库封装。

## 顶层结构

```text
/home/cyberdog_ws
├── src      # 源码
├── build    # colcon/CMake 构建中间目录
├── install  # colcon 安装空间
└── log      # 构建日志
```

重点源码在 `src/`。`build/`、`install/`、`log/` 是生成目录，不建议作为源码维护入口。

## src 顶层目录

```text
src
├── bes_transmit
├── bridges
├── cyberdog_ws
├── manager
├── motion
├── mqttc
└── utils
```

## bes_transmit

包名：`bes_transmit`

`package.xml` 描述为 `back-end transmit data service`。从依赖看，它连接 ROS2、协议包、公共库、MQTT 和 HTTP：

- `rclcpp`、`std_msgs`、`std_srvs`
- `protocol`
- `cyberdog_common`
- `mqttc`
- `cpp_httplib`
- `ament_index_cpp`

目录：

```text
bes_transmit
├── include/file_uploading
└── src
```

可理解为后端/云端数据传输、文件上传或 HTTP/MQTT 相关服务模块。

## bridges

`bridges` 是通信桥接与协议定义集合。

```text
bridges
├── cyberdog_grpc
├── embed_protocol
├── params
└── protocol
```

### cyberdog_grpc

包名：`cyberdog_grpc`

README 说明它是机械狗与手机 App 的通信模块，同时承担：

- gRPC server：接收手机端 App 请求。
- gRPC client：向手机端 App 回传机器人信息。
- ROS2 节点：把 App 请求转换为 ROS2 topic/service/action，并订阅系统内状态。

主要功能：

- App 到机器人：运动模式/步态/速度控制，相机、导航、人脸、音频等请求。
- 机器人到 App：Wi-Fi、电池、机器人状态、导航状态、地图、声纹结果等。

目录：

```text
cyberdog_grpc
├── include
├── protos
└── src
```

### embed_protocol

包名：`cyberdog_embed_protocol`

README 说明它是通用外设抽象与协议解析模块。核心思路是用 TOML 描述外设通信协议，把 CAN 等底层协议的编码、解码、发送、接收封装成统一接口。

目录：

```text
embed_protocol
├── include
│   ├── embed_parser
│   ├── embed_protocol
│   └── protocol
└── test
```

主要用途：

- 外设数据解析。
- 命令发送。
- 根据 TOML 描述文件动态配置协议格式。
- 提供 CAN 协议实现。

### params

包名：`params`

目录：

```text
params
└── toml_config
    ├── bes_transmit
    ├── cyberdog_grpc
    ├── database
    ├── device
    ├── interaction
    ├── manager
    └── sensors
```

这是系统配置集合，主要存放各模块的 TOML 配置。

### protocol

包名：`protocol`

这是 ROS2 接口与 LCM 接口定义包。`package.xml` 使用 `rosidl_default_generators`，说明会生成 ROS2 msg/srv/action 代码。

目录：

```text
protocol
├── lcm
└── ros
    ├── action
    ├── msg
    └── srv
```

当前接口规模：

- `action`：5 个。
- `msg`：69 个。
- `srv`：69 个。

接口覆盖范围包括运动、导航、OTA、语音、BLE/Wi-Fi、地图、相机、人脸、手势、BMS、电机温度、任务管理、账户和设备状态等。

## cyberdog_ws

这是平台主仓库目录。其 README 说明：

- `cyberdog_bringup`：启动脚本及配置。
- `tools`：开发调试工具脚本，不跟随版本发布。
- `third_party`：源码形式引入的第三方库。

目录：

```text
cyberdog_ws
├── cyberdog_bringup
├── third_party
├── tools
└── visions
```

### cyberdog_bringup

包名：`cyberdog_bringup`

README 说明其职责是根据 YAML 配置启动机器人内所有已配置节点，并可动态启动/停止部分节点。它会在编译时根据配置生成各级 ROS2 launch 文件。

目录：

```text
cyberdog_bringup
├── automatic
├── bringup
├── config
└── doc
```

### third_party

封装为 ROS2 包的第三方库：

```text
third_party
├── cpp_httplib
├── filesystem
├── nvinference
├── rapidjson
├── toml
├── xpack
└── zxing
```

这些包为其他 Cyberdog 模块提供 HTTP、文件系统、TensorRT/NVIDIA 推理头文件、JSON、TOML、序列化和二维码/条码识别等能力。

## manager

`manager` 是机器人系统管理模块集合。

```text
manager
├── black_box
├── cyberdog_manager
├── cyberdog_permissions
├── low_power_consumption
├── manager_base
└── user_info_manager
```

- `black_box`：黑匣子/事件记录相关模块，依赖 `protocol`、`cyberdog_common`、`params`。
- `cyberdog_manager`：核心管理器，依赖系统状态、基础管理器、黑匣子、用户信息、机器状态、低功耗和协议包。
- `cyberdog_permissions`：权限管理模块。
- `low_power_consumption`：低功耗管理模块。
- `manager_base`：管理器基础抽象，依赖 `cyberdog_system` 和 `protocol`。
- `user_info_manager`：用户信息管理，依赖 `rapidjson`、`cyberdog_common` 和 `black_box`。

## motion

`motion` 是 L91 主控运动管理相关代码。README 写明：

- `motion_manager`：运动管理单元，所有 L91 软件调用运动能力由该模块管理。
- `motion_action`：运动指令单元，所有运动调用经该模块转发。

目录：

```text
motion
├── elec_skin
├── motion_action
├── motion_bridge
├── motion_manager
├── motion_utils
└── skin_manager
```

- `elec_skin`：电子皮肤底层模块，依赖 `cyberdog_embed_protocol` 和 TOML。
- `skin_manager`：电子皮肤管理器，对外提供电子皮肤能力。
- `motion_action`：运动动作/指令执行模块，含 C++ 与 Python 组件、预置动作和脚本。
- `motion_bridge`：运动桥接，依赖 LCM、导航、grid_map、sensor_msgs 和 `motion_action`，可能用于连接底层运控与 ROS2 运动接口。
- `motion_manager`：运动管理节点，协调动作、机器状态、协议和后端传输。
- `motion_utils`：运动工具包，含配置、launch、脚本和测试。

## mqttc

包名：`mqttc`

目录：

```text
mqttc
├── include/mqttc
└── src
```

这是 MQTT 客户端封装或通信库，供 `bes_transmit` 等模块使用。

## utils

`utils` 是公共基础库集合。

```text
utils
├── cyberdog_common
├── cyberdog_debug
├── cyberdog_machine
├── cyberdog_parameter
└── cyberdog_system
```

- `cyberdog_common`：基础功能 API 封装，README 提到 JSON、TOML、log；依赖 rapidjson、toml、xpack、LCM、protocol。
- `cyberdog_debug`：调试工具/调试接口基础库。
- `cyberdog_machine`：机器状态、设备状态或机器信息相关基础模块，依赖 `protocol` 和 `cyberdog_common`。
- `cyberdog_parameter`：参数解析/动态库参数读取工具，README 给出 TOML 参数读取示例。
- `cyberdog_system`：系统状态、系统枚举和基础系统接口，供 manager/motion 等模块依赖。

## 与仿真项目的关系

`cyberdog_ws` 不是 `cyberdog_sim` 的仿真核心源码，但它包含 Cyberdog 实机系统常见能力：

- 上层 App/gRPC 通信。
- ROS2 协议接口。
- 运动管理与动作接口。
- 系统启动、管理器和状态机。
- 通用 JSON/TOML/log/参数库。

在理解仿真项目时，`cyberdog_ws` 可作为“实机上层系统接口和业务模块”的参考；真正 Gazebo 仿真与底层运动控制仍主要在 `cyberdog_sim/src` 下。

