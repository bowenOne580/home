# WSL2 Ubuntu 20.04 运行 Cyberdog 仿真环境搭建指南

本文说明如何从一个干净的 WSL2 Ubuntu 20.04 系统开始，搭建出可以运行当前 `/home/cyberdog_sim` 仿真环境的开发环境。项目结构和运行链路可配合阅读 `docs/project_structure/` 下的文档。

## 1. 当前 Docker 镜像中的环境基线

当前镜像实测基线如下：

| 项目 | 当前值 |
| --- | --- |
| Ubuntu | 20.04.6 LTS, focal |
| ROS2 | Galactic desktop |
| Gazebo | Gazebo Classic 11.14.0 |
| Eigen | Ubuntu `libeigen3-dev` 3.3.7 |
| LCM | 源码编译安装到 `/usr/local`，启用 Java/Python |
| Java | OpenJDK 11 |
| 主要工作区 | `/home/cyberdog_sim` |
| 旁路目录 | `/home/lcm`, `/home/eigen-git-mirror`, `/home/cyberdog_ws` |

注意：

- ROS2 Galactic 和 Gazebo Classic 都已停止维护。为了兼容当前项目，建议保持 Ubuntu 20.04 + ROS2 Galactic，不要直接升级到 Ubuntu 22.04/24.04 或其他 ROS 发行版。
- 当前 `/home/cyberdog_sim/src` 中有未提交的本地改动和新增赛道资源。如果要复现 Docker 镜像里的完整效果，应该从 Docker 中复制当前工作区；只从 GitHub 重新 clone 会缺少这些本地文件。
- `cyberdog_ws` 更像实机/系统侧工作区，不是运行 Gazebo 仿真的必要条件。仿真主路径是 `/home/cyberdog_sim`、LCM、Eigen、ROS2 和 Gazebo。

## 自动构建和验收脚本

仓库中提供了一个自动脚本，可在干净的 Ubuntu 20.04 WSL2 + WSLg 环境中执行本文步骤 2-9，并自动验证步骤 10-12 中可以非交互判定的部分：

```bash
cd /home/cyberdog_sim
scripts/setup_wsl2_ubuntu20.sh --clean-build
```

脚本会实时输出 `[01/12]` 到 `[12/12]` 的当前进度，并把完整日志写入 `~/cyberdog_wsl2_setup_*.log`。构建完成会输出 `构建完成`，构建产物验收正常会输出 `构建验收正常`，最终测试通过会输出：

```text
[SUCCESS] Cyberdog WSL2 Ubuntu 20.04 环境构建完成，测试正常。
```

如果目标是复现当前 Docker 镜像中的完整本地工作区，先按步骤 8 打包并复制 `cyberdog_home.tgz` 到 WSL，再运行：

```bash
cd /home/cyberdog_sim
scripts/setup_wsl2_ubuntu20.sh \
  --workspace-archive /mnt/c/path/to/cyberdog_home.tgz \
  --clean-build
```

如果运行脚本的当前目录下已经有 `cyberdog_home.tgz`，可以省略 `--workspace-archive`，脚本会自动检测并优先使用该归档：

```bash
cd /home/cyberdog_sim
scripts/setup_wsl2_ubuntu20.sh --clean-build
```

该归档如果包含 `/home/lcm`，第 8 步会优先复用其中的 LCM 源码目录，但仍会检查并安装 LCM 到 `/usr/local`，因为构建和运行依赖的是 `/usr/local/lib/lcm/cmake/lcmConfig.cmake`、`/usr/local/share/java/lcm.jar`、`lcm-spy`、`lcm-logplayer-gui` 等安装产物。只要这些产物不完整，脚本就会重新构建 LCM。`/home/eigen-git-mirror` 只是保留源码目录；当前项目实际使用 Ubuntu 20.04 的 `libeigen3-dev` 3.3.7，所以第 7 步仍会安装并验证系统 Eigen 包。

脚本从 `cyberdog_home.tgz` 解包工作区时也会避免覆盖正在运行的 `/home/cyberdog_sim`：如果已经检测到完整的 `/home/cyberdog_sim/src/cyberdog_simulator` 和 `/home/cyberdog_sim/src/cyberdog_locomotion`，第 9 步会跳过 `cyberdog_sim` 解包，只做布局检查和后续构建。

如果 WSL 内存较小，可以降低构建并发：

```bash
scripts/setup_wsl2_ubuntu20.sh --clean-build --jobs 4
```

如果中途失败或被手动中断，可从失败步骤继续。例如停在 `[08/12]` 时：

```bash
scripts/setup_wsl2_ubuntu20.sh --from-step 8
```

也可以使用同义参数：

```bash
scripts/setup_wsl2_ubuntu20.sh --resume-from 8
```

如果曾遇到 `src/src/cyberdog_*` 导致 colcon 报 `Duplicate package names not supported`，新脚本会在第 9 步和第 10 步自动修正这个误导入目录；可直接从构建步骤继续：

```bash
scripts/setup_wsl2_ubuntu20.sh --from-step 10
```

默认验收会启动 headless Gazebo，等待 `/dev/shm/development-simulator` 就绪，再启动控制器做短时冒烟测试；如果检测到 `DISPLAY`，还会启动 RViz 可视化和 LCM replay 可视化做短时冒烟测试；随后检查 launch 参数、LCM log 回放类型生成和 WSL2 multicast 路由。Gazebo GUI 冒烟测试默认不跑，如需同时测试 Gazebo 图形窗口，可加：

```bash
scripts/setup_wsl2_ubuntu20.sh --with-gui-smoke
```

如果只想完成安装构建，不想启动运行冒烟测试：

```bash
scripts/setup_wsl2_ubuntu20.sh --no-runtime-smoke
```

## 2. WSL2 和图形界面准备

在 Windows 上安装 Ubuntu 20.04 WSL2：

```powershell
wsl --install -d Ubuntu-20.04
wsl -d Ubuntu-20.04
```

进入 WSL 后确认版本：

```bash
cat /etc/os-release
uname -m
```

应为 Ubuntu 20.04/focal，架构通常为 `x86_64`。

Gazebo 和 RViz 需要图形界面：

- Windows 11 推荐使用 WSLg，通常不需要手动设置 `DISPLAY`。进入 WSL 后可用 `echo $DISPLAY` 验证，常见输出为 `:0`。
- Windows 10 或没有 WSLg 时，需要安装并启动 VcXsrv/X410 等 X Server，然后在 WSL 中设置 `DISPLAY`。

如果使用外部 X Server，可在 `~/.bashrc` 中加入：

```bash
export DISPLAY=$(awk '/nameserver/ {print $2; exit}' /etc/resolv.conf):0.0
export LIBGL_ALWAYS_INDIRECT=0
```

如果 RViz 或 Gazebo 的 OpenGL 渲染异常，可临时尝试软件渲染：

```bash
export LIBGL_ALWAYS_SOFTWARE=1
```

## 3. 基础系统包

先安装基础开发工具、图形工具和 LCM 构建依赖：

```bash
sudo apt update
sudo apt install -y \
  software-properties-common ca-certificates curl gnupg lsb-release locales \
  git vim nano build-essential cmake pkg-config \
  net-tools iproute2 iputils-ping \
  libglib2.0-dev python3-dev python3-setuptools \
  openjdk-11-jdk \
  mesa-utils dbus-x11 gnome-terminal x11-apps

sudo locale-gen en_US en_US.UTF-8
sudo update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8
export LANG=en_US.UTF-8

sudo add-apt-repository -y universe
sudo add-apt-repository -y multiverse
sudo apt update
```

说明：

- `gnome-terminal` 是因为项目的一键脚本 `launchsim.py` 会打开 Gazebo、RViz/visual、control 三个 `gnome-terminal` 窗口。
- `dbus-x11` 提供 `dbus-launch`，用于 WSLg 中 `gnome-terminal` 没有可用 D-Bus session 时的兜底。
- 如果不想安装 `gnome-terminal`，可以跳过一键脚本，按本文后面的“三终端启动方式”运行。
- 当前 Docker 镜像里还装了 `xfce4` 和 `xorg`。在 WSLg 下通常不需要完整桌面环境。

## 4. 安装 ROS2 Galactic

添加 ROS2 apt 源并安装 Galactic：

```bash
sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key \
  -o /usr/share/keyrings/ros-archive-keyring.gpg

echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu focal main" | \
  sudo tee /etc/apt/sources.list.d/ros2.list > /dev/null

sudo apt update
sudo apt install -y \
  ros-galactic-desktop \
  ros-galactic-gazebo-ros \
  ros-galactic-gazebo-msgs \
  ros-galactic-gazebo-ros-pkgs \
  ros-galactic-xacro \
  python3-vcstool \
  python3-colcon-common-extensions \
  python3-colcon-mixin \
  python3-rosdep
```

初始化 rosdep：

```bash
sudo rosdep init || true
rosdep update
```

将 ROS 环境加入 shell：

```bash
echo 'source /opt/ros/galactic/setup.bash' >> ~/.bashrc
source /opt/ros/galactic/setup.bash
```

如果 `apt` 找不到 `ros-galactic-*` 包，先确认系统是 Ubuntu 20.04/focal。Galactic 是旧发行版，后续如果主 ROS 源不再提供包，可再考虑使用 `snapshots.ros.org/galactic/final` 的最终快照源；当前镜像中同时配置了该快照源。

## 5. 安装 Gazebo Classic 11

项目使用 Gazebo Classic，不是新版 `gz sim`。当前镜像为 Gazebo 11.14.0，Focal 上 Gazebo 11 的小版本差异通常不影响本项目。

添加 OSRF Gazebo 源：

```bash
sudo curl -sSL https://packages.osrfoundation.org/gazebo.gpg \
  -o /usr/share/keyrings/pkgs-osrf-archive-keyring.gpg

echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/pkgs-osrf-archive-keyring.gpg] http://packages.osrfoundation.org/gazebo/ubuntu-stable focal main" | \
  sudo tee /etc/apt/sources.list.d/gazebo-stable.list > /dev/null

sudo apt update
sudo apt install -y gazebo11 libgazebo11-dev
```

验证：

```bash
gazebo --version
gzserver --version
```

## 6. 安装 Eigen

`cyberdog_locomotion` 的 CMake 要求 `Eigen3 3.3.7 EXACT`。Ubuntu 20.04 的 `libeigen3-dev` 正好是 3.3.7，推荐直接用 apt：

```bash
sudo apt install -y libeigen3-dev
pkg-config --modversion eigen3
```

输出应为：

```text
3.3.7
```

当前镜像中保留了 `/home/eigen-git-mirror` 源码目录，但实际 CMake 查找到的是系统包 `/usr/lib/cmake/eigen3`。除非要保留 Docker 镜像中的目录结构，否则不需要从源码安装 Eigen。

## 7. 从源码安装 LCM

项目需要 `find_package(lcm REQUIRED)`，并且 LCM log 回放脚本需要 `lcm.jar`、`lcm-spy`、`lcm-logplayer-gui` 等工具。推荐按当前镜像方式从源码安装到 `/usr/local`：

```bash
cd /home
sudo mkdir -p /home/lcm
sudo chown -R "$USER:$USER" /home/lcm
git clone https://github.com/lcm-proj/lcm.git /home/lcm
cd /home/lcm

# 可选：对齐当前 Docker 镜像中的提交
git checkout f96c9c30e5745743e1b9594c5a039561d0e1d4ba

cmake -S . -B build \
  -DLCM_ENABLE_JAVA=ON \
  -DLCM_ENABLE_PYTHON=ON
cmake --build build -j"$(nproc)"
sudo cmake --install build
sudo ldconfig
```

验证：

```bash
command -v lcm-gen lcm-spy lcm-logplayer-gui lcm-logger
test -f /usr/local/lib/lcm/cmake/lcmConfig.cmake
test -f /usr/local/share/java/lcm.jar
cmake --find-package -DNAME=lcm -DCOMPILER_ID=GNU -DLANGUAGE=CXX -DMODE=EXIST
```

最后一条应输出 `lcm found.`。

## 8. 获取 `/home/cyberdog_sim` 工作区

### 方式 A：复现当前 Docker 镜像，推荐

如果目标是把当前 Docker 中能运行的环境搬到 WSL2，应从 Docker 复制工作区，而不是只 clone 上游仓库。原因是当前工作区包含这些本地改动：

- `cyberdog_locomotion/CMakeLists.txt` 中 `BUILD_ROS` 已改为 `ON`。
- `cyberdog_simulator` 中新增了 `race_gazebo.launch.py`、`race*.world`、`model/` 下赛道 mesh、Gazebo material 脚本等资源。
- `launchgazebo.sh` 当前默认启动 `race_gazebo.launch.py`，不是上游默认的 `gazebo.launch.py`。
- `simple.world`、`leg.xacro`、`cyberdog_visual.launch.py` 等文件有本地修改。

可在 Docker 宿主机上打包：

```bash
docker exec <container_id_or_name> tar -C /home -czf /tmp/cyberdog_home.tgz \
  cyberdog_sim cyberdog_ws lcm eigen-git-mirror
docker cp <container_id_or_name>:/tmp/cyberdog_home.tgz ./cyberdog_home.tgz
```

然后把 `cyberdog_home.tgz` 放到 WSL 可访问的位置，在 WSL 中解包：

```bash
sudo tar -C /home -xzf /mnt/c/path/to/cyberdog_home.tgz
sudo chown -R "$USER:$USER" \
  /home/cyberdog_sim \
  /home/lcm \
  /home/eigen-git-mirror \
  /home/cyberdog_ws
```

即使复制了 `build/`、`install/`、`log/`，也建议在 WSL 中重新构建一次，避免路径、动态库和图形环境差异导致隐性问题。

### 方式 B：从上游重新 clone

如果只需要上游基础仿真环境：

```bash
cd /home
sudo mkdir -p /home/cyberdog_sim
sudo chown -R "$USER:$USER" /home/cyberdog_sim
git clone https://github.com/MiRoboticsLab/cyberdog_sim.git /home/cyberdog_sim
cd /home/cyberdog_sim
vcs import < cyberdog_sim.repos
```

确保 `BUILD_ROS` 为 `ON`：

```bash
grep 'option(BUILD_ROS' src/cyberdog_locomotion/CMakeLists.txt
```

如果仍是 `OFF`，改为：

```cmake
option(BUILD_ROS "Build cyber dog for ROS2" ON)
```

只 clone 上游时，本文后续启动命令中如果出现 `race_gazebo.launch.py` 找不到，请改用：

```bash
ros2 launch cyberdog_gazebo gazebo.launch.py
```

## 9. 构建仿真工作区

从干净状态构建：

```bash
cd /home/cyberdog_sim
source /opt/ros/galactic/setup.bash

# 可选：如果是从 Docker 复制过来的工作区，建议先清理旧构建产物
rm -rf build install log

colcon build \
  --merge-install \
  --symlink-install \
  --packages-up-to cyberdog_locomotion cyberdog_simulator \
  --parallel-workers "$(nproc)"
```

如果 WSL 内存较小，降低并发：

```bash
colcon build \
  --merge-install \
  --symlink-install \
  --packages-up-to cyberdog_locomotion cyberdog_simulator \
  --parallel-workers 4
```

构建完成后验证安装空间：

```bash
cd /home/cyberdog_sim
source /opt/ros/galactic/setup.bash
source install/setup.bash

ros2 pkg prefix cyberdog_gazebo
ros2 pkg prefix cyberdog_locomotion
ros2 pkg prefix cyberdog_visual

test -x install/lib/cyberdog_locomotion/cyberdog_control
test -f install/lib/liblegged_plugin.so
ldd install/lib/liblegged_plugin.so | grep 'not found' || true
```

`ldd` 不应出现 `not found`。

如果修改了 `cyberdog_gazebo` 的 launch、script、world、model 或 media 资源，需要至少重新安装该包：

```bash
cd /home/cyberdog_sim
source /opt/ros/galactic/setup.bash
colcon build \
  --merge-install \
  --symlink-install \
  --packages-select cyberdog_gazebo \
  --parallel-workers 2
```

## 10. 启动仿真

所有命令都应在 `/home/cyberdog_sim` 下运行，并先 source ROS 和工作区环境：

```bash
cd /home/cyberdog_sim
source /opt/ros/galactic/setup.bash
source install/setup.bash
```

### 三终端启动方式，推荐排错时使用

终端 1：启动 Gazebo。

如果使用从 Docker 复制的当前工作区，可启动 race world：

```bash
ros2 launch cyberdog_gazebo race_gazebo.launch.py
```

如果使用上游基础工作区：

```bash
ros2 launch cyberdog_gazebo gazebo.launch.py
```

也可以指定 world 和参数：

```bash
ros2 launch cyberdog_gazebo gazebo.launch.py wname:=simple use_lidar:=true
```

终端 2：启动控制器。

```bash
ros2 launch cyberdog_gazebo cyberdog_control_launch.py
```

终端 3：启动 RViz 可视化。

```bash
ros2 launch cyberdog_visual cyberdog_visual.launch.py
```

Gazebo launch 默认 `paused:=true`，如果画面加载后机器人不动，需要在 Gazebo GUI 中取消暂停。

### 一键启动方式

当前项目提供一键脚本，WSL2 + WSLg 下实测可打开三个终端并启动 Gazebo server、RViz/visual 和 control：

```bash
cd /home/cyberdog_sim
source /opt/ros/galactic/setup.bash
source install/setup.bash
python3 src/cyberdog_simulator/cyberdog_gazebo/script/launchsim.py
```

在 `fast` 分支，一键脚本默认不打开 Gazebo GUI，只启动 `gzserver`。这是因为 WSLg 下 Gazebo Classic 的 `gzclient` 可能出现画面仍在刷新、但鼠标输入几乎无法响应的卡顿；关闭 `gzclient` 后，RViz 和控制进程通常会恢复流畅。默认 headless 模式下仿真不会暂停。

如果确实需要打开 Gazebo GUI，可显式启用：

```bash
CYBERDOG_GAZEBO_GUI=1 python3 src/cyberdog_simulator/cyberdog_gazebo/script/launchsim.py
```

GUI 模式默认 `paused:=true`，需要在 Gazebo GUI 中取消暂停；也可以手动指定：

```bash
CYBERDOG_GAZEBO_GUI=1 CYBERDOG_GAZEBO_PAUSED=false \
  python3 src/cyberdog_simulator/cyberdog_gazebo/script/launchsim.py
```

可用 `CYBERDOG_GAZEBO_WORLD` 切换 world，默认是 `race`：

```bash
CYBERDOG_GAZEBO_WORLD=simple python3 src/cyberdog_simulator/cyberdog_gazebo/script/launchsim.py
```

该脚本依赖 `gnome-terminal` 和 `dbus-x11`。修正后的脚本会：

- 自动定位 `/home/cyberdog_sim`，不再依赖调用命令时的相对路径。
- 使用 `gnome-terminal -- bash -lc ...`，不再使用已废弃的 `gnome-terminal -e`。
- 如果遇到 `Error constructing proxy for org.gnome.Terminal`，会尝试用 `dbus-launch` 补一个 D-Bus session 后重试。

如果仍没有弹出终端窗口，可手动初始化一次 D-Bus 后再运行：

```bash
eval "$(dbus-launch --sh-syntax)"
python3 src/cyberdog_simulator/cyberdog_gazebo/script/launchsim.py
```

如果要排错，优先改用上面的三终端启动方式。

## 11. LCM log 回放

先启动回放可视化：

```bash
cd /home/cyberdog_sim
source /opt/ros/galactic/setup.bash
source install/setup.bash
ros2 launch cyberdog_visual cyberdog_lcm_repaly.launch.py
```

再生成 LCM 类型并打开 logplayer：

```bash
cd /home/cyberdog_sim/src/cyberdog_locomotion/scripts
./make_types.sh
./launch_lcm_logplayer.sh
```

`make_types.sh` 会使用：

- `/usr/local/bin/lcm-gen`
- `/usr/local/share/java/lcm.jar`
- `javac`
- `jar`

所以 LCM 的 Java 支持和 OpenJDK 11 必须可用。

## 12. WSL2 中的 LCM 多播设置

LCM 默认使用 UDP multicast。仿真、控制器、可视化都在同一个 WSL2 实例里运行时通常可以直接工作；如果 LCM spy/logplayer 看不到数据，可尝试开启多播路由：

```bash
ip link show
sudo ip link set eth0 multicast on
sudo ip route add 224.0.0.0/4 dev eth0 || true
```

也可以临时指定 LCM URL：

```bash
export LCM_DEFAULT_URL='udpm://239.255.76.67:7667?ttl=1'
```

如果要和 Windows 主机、实体机器人或其他机器通信，WSL2 NAT、Windows 防火墙和多播转发都会影响 LCM。先确认同一 WSL2 内三进程可通信，再处理跨主机通信。

## 13. 常见问题

### `Could not find lcm`

检查：

```bash
test -f /usr/local/lib/lcm/cmake/lcmConfig.cmake
sudo ldconfig
cmake --find-package -DNAME=lcm -DCOMPILER_ID=GNU -DLANGUAGE=CXX -DMODE=EXIST
```

必要时：

```bash
export CMAKE_PREFIX_PATH=/usr/local:$CMAKE_PREFIX_PATH
```

然后清理并重新构建 `/home/cyberdog_sim`。

### `Could not find Eigen3 3.3.7 EXACT`

安装 Ubuntu 20.04 的 Eigen：

```bash
sudo apt install -y libeigen3-dev
pkg-config --modversion eigen3
```

如果系统中曾从源码安装其他版本 Eigen 到 `/usr/local`，CMake 可能优先找到错误版本。此时删除或避开 `/usr/local` 中的 Eigen CMake 配置，并清理 `build/` 后重建。

### yaml-cpp 冲突

项目在 ROS 构建路径下使用 Galactic 自带的 `yaml_cpp_vendor`：

```text
/opt/ros/galactic/opt/yaml_cpp_vendor
```

不要主动安装或手动指定其他 `yaml-cpp` 开发包。出现 yaml-cpp 相关编译或链接错误时，先确认已经：

```bash
source /opt/ros/galactic/setup.bash
rm -rf /home/cyberdog_sim/build /home/cyberdog_sim/install /home/cyberdog_sim/log
```

然后重新构建。

### `race_gazebo.launch.py` 找不到

这是当前 Docker 工作区的本地新增文件。解决方式二选一：

- 从 Docker 复制完整 `/home/cyberdog_sim`。
- 使用上游默认 launch：

```bash
ros2 launch cyberdog_gazebo gazebo.launch.py
```

### Gazebo/RViz 无法显示窗口

先验证 WSL 图形环境：

```bash
xeyes
glxinfo -B
rviz2
gazebo
```

Windows 11 WSLg 下通常不需要设置 `DISPLAY`。外部 X Server 下确认 Windows 防火墙允许 X Server 访问，并确认 `DISPLAY` 指向 Windows 主机 IP。

### Gazebo GUI 鼠标输入很卡

如果 Gazebo 画面仍在显示 FPS 或状态更新，但鼠标拖拽、缩放、菜单点击几乎无响应，同时关闭 Gazebo GUI 后 RViz 和其他进程恢复流畅，通常是 WSLg + Gazebo Classic `gzclient` 的图形客户端卡顿，而不是仿真服务端或控制器停住。

在 `fast` 分支的一键脚本中，默认已经改为 headless Gazebo，只启动 `gzserver`：

```bash
python3 src/cyberdog_simulator/cyberdog_gazebo/script/launchsim.py
```

如果手动启动，也可以使用：

```bash
ros2 launch cyberdog_gazebo race_gazebo.launch.py headless:=true gui:=false paused:=false
```

需要 Gazebo GUI 时再显式打开：

```bash
CYBERDOG_GAZEBO_GUI=1 python3 src/cyberdog_simulator/cyberdog_gazebo/script/launchsim.py
```

### `launchsim.py` 没有打开多个窗口

安装 `gnome-terminal`：

```bash
sudo apt install -y gnome-terminal dbus-x11
```

WSLg 下如果出现：

```text
Error constructing proxy for org.gnome.Terminal
```

说明当前 shell 没有可用的 D-Bus session。当前脚本会自动尝试 `dbus-launch` 兜底；如果使用的是旧脚本，可手动执行：

```bash
eval "$(dbus-launch --sh-syntax)"
python3 src/cyberdog_simulator/cyberdog_gazebo/script/launchsim.py
```

如果仍异常，直接使用三终端启动方式。

### `race.world` 能找到但赛道 mesh 或材质缺失

当前 race world 依赖 `cyberdog_gazebo/model` 和 `cyberdog_gazebo/media`。如果 `install/share/cyberdog_gazebo/` 下没有这两个目录，重新构建安装 `cyberdog_gazebo`：

```bash
cd /home/cyberdog_sim
source /opt/ros/galactic/setup.bash
colcon build \
  --merge-install \
  --symlink-install \
  --packages-select cyberdog_gazebo \
  --parallel-workers 2
```

## 14. 推荐的日常 shell 环境

可在 `~/.bashrc` 中保留基础环境：

```bash
source /opt/ros/galactic/setup.bash
export ROS_LOCALHOST_ONLY=0
```

不建议无条件 source `/home/cyberdog_sim/install/setup.bash`，因为你可能同时维护其他 ROS2 工作区。进入项目后手动执行：

```bash
cd /home/cyberdog_sim
source install/setup.bash
```

## 15. 最小验收清单

完成搭建后，以下命令应通过：

```bash
source /opt/ros/galactic/setup.bash
gazebo --version
pkg-config --modversion eigen3
command -v lcm-gen lcm-spy lcm-logplayer-gui

cd /home/cyberdog_sim
source install/setup.bash
ros2 pkg prefix cyberdog_gazebo
ros2 pkg prefix cyberdog_locomotion
ros2 pkg prefix cyberdog_visual
test -x install/lib/cyberdog_locomotion/cyberdog_control
test -f install/lib/liblegged_plugin.so
ldd install/lib/liblegged_plugin.so | grep 'not found' || true
```

最终运行验收：

```bash
cd /home/cyberdog_sim
source /opt/ros/galactic/setup.bash
source install/setup.bash
ros2 launch cyberdog_gazebo gazebo.launch.py
```

另开终端启动控制器和 RViz：

```bash
cd /home/cyberdog_sim
source /opt/ros/galactic/setup.bash
source install/setup.bash
ros2 launch cyberdog_gazebo cyberdog_control_launch.py
```

```bash
cd /home/cyberdog_sim
source /opt/ros/galactic/setup.bash
source install/setup.bash
ros2 launch cyberdog_visual cyberdog_visual.launch.py
```

## 16. 参考资料

- ROS2 Galactic Ubuntu Debian 安装文档：<https://docs.ros.org/en/galactic/Installation/Ubuntu-Install-Debians.html>
- Gazebo Classic Ubuntu 安装文档：<https://classic.gazebosim.org/tutorials?tut=install_ubuntu>
- Cyberdog 仿真项目 README：`/home/cyberdog_sim/README.md`
- 当前项目结构说明：`/home/cyberdog_sim/docs/project_structure/`
