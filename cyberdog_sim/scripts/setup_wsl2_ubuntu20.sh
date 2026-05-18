#!/usr/bin/env bash

set -Eeuo pipefail

TOTAL_STEPS=12
STEP_NO=0
FROM_STEP=1
INVOCATION_DIR="$(pwd -P)"

WORKSPACE="/home/cyberdog_sim"
REPO_URL="https://github.com/MiRoboticsLab/cyberdog_sim.git"
WORKSPACE_ARCHIVE=""
LCM_DIR="/home/lcm"
LCM_REF="f96c9c30e5745743e1b9594c5a039561d0e1d4ba"
JOBS="$(nproc)"
SMOKE_SECONDS=20
CLEAN_BUILD=0
SKIP_APT=0
SKIP_BUILD=0
NO_RUNTIME_SMOKE=0
WITH_GUI_SMOKE=0
LOG_FILE="${HOME}/cyberdog_wsl2_setup_$(date +%Y%m%d_%H%M%S).log"

usage() {
  cat <<'EOF'
Usage: setup_wsl2_ubuntu20.sh [options]

Build Cyberdog simulation on a clean Ubuntu 20.04 WSL2 + WSLg system.

Options:
  --workspace PATH          Cyberdog workspace path. Default: /home/cyberdog_sim
  --repo-url URL            Repository used when the workspace does not exist.
  --workspace-archive PATH  Extract a Docker-exported cyberdog_home.tgz before build.
                            If omitted, ./cyberdog_home.tgz in the invocation
                            directory is detected automatically.
  --lcm-dir PATH            LCM source/build directory. Default: /home/lcm
  --jobs N                  Build parallelism. Default: nproc
  --smoke-seconds N         Seconds to keep launch smoke tests alive. Default: 20
  --from-step N             Resume from step N, keeping the original step numbers.
  --resume-from N           Alias of --from-step.
  --clean-build             Remove build/install/log before colcon build.
  --skip-apt                Skip apt repository setup and package installation.
  --skip-build              Skip colcon build, only run checks.
  --no-runtime-smoke        Skip ROS launch smoke tests for steps 10-11.
  --with-gui-smoke          Also try Gazebo GUI; RViz checks run when DISPLAY exists.
  -h, --help                Show this help.

Step numbers:
  1  Check Ubuntu 20.04, WSL2/WSLg and basic environment.
  2  Install base system packages.
  3  Configure ROS2 and Gazebo apt repositories.
  4  Install ROS2 Galactic.
  5  Initialize rosdep and shell environment.
  6  Install Gazebo Classic 11.
  7  Install and verify Eigen 3.3.7.
  8  Build and install LCM from source.
  9  Prepare /home/cyberdog_sim workspace.
  10 Build Cyberdog simulation workspace.
  11 Verify build artifacts and core dependencies.
  12 Verify launch, LCM replay and WSL2 multicast.

Examples:
  scripts/setup_wsl2_ubuntu20.sh --clean-build
  scripts/setup_wsl2_ubuntu20.sh --clean-build  # Uses ./cyberdog_home.tgz if present.
  scripts/setup_wsl2_ubuntu20.sh --workspace-archive /mnt/c/tmp/cyberdog_home.tgz
  scripts/setup_wsl2_ubuntu20.sh --from-step 7
  scripts/setup_wsl2_ubuntu20.sh --no-runtime-smoke --jobs 4
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --workspace)
      WORKSPACE="$2"
      shift 2
      ;;
    --repo-url)
      REPO_URL="$2"
      shift 2
      ;;
    --workspace-archive)
      WORKSPACE_ARCHIVE="$2"
      shift 2
      ;;
    --lcm-dir)
      LCM_DIR="$2"
      shift 2
      ;;
    --jobs)
      JOBS="$2"
      shift 2
      ;;
    --smoke-seconds)
      SMOKE_SECONDS="$2"
      shift 2
      ;;
    --from-step|--resume-from)
      FROM_STEP="$2"
      shift 2
      ;;
    --clean-build)
      CLEAN_BUILD=1
      shift
      ;;
    --skip-apt)
      SKIP_APT=1
      shift
      ;;
    --skip-build)
      SKIP_BUILD=1
      shift
      ;;
    --no-runtime-smoke)
      NO_RUNTIME_SMOKE=1
      shift
      ;;
    --with-gui-smoke)
      WITH_GUI_SMOKE=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

mkdir -p "$(dirname "$LOG_FILE")"
exec > >(tee -a "$LOG_FILE") 2>&1

info() {
  printf '\n[%s] %s\n' "$(date '+%H:%M:%S')" "$*"
}

die() {
  printf '\n[ERROR] %s\n' "$*" >&2
  printf '[ERROR] 详细日志: %s\n' "$LOG_FILE" >&2
  exit 1
}

begin_step() {
  local step="$1"
  shift

  if (( step < FROM_STEP )); then
    return 1
  fi

  STEP_NO="$step"
  printf '\n========== [%02d/%02d] %s ==========\n' "$STEP_NO" "$TOTAL_STEPS" "$*"
  return 0
}

run() {
  printf '+ %s\n' "$*"
  "$@"
}

run_probe() {
  local status
  printf '+ %s\n' "$*"
  set +e
  "$@"
  status=$?
  set -e
  if [[ "$status" -ne 0 ]]; then
    info "探针命令返回非 0 退出码 $status，继续执行。"
  fi
}

append_once() {
  local line="$1"
  local file="$2"
  touch "$file"
  grep -Fqx "$line" "$file" || printf '%s\n' "$line" >> "$file"
}

source_with_nounset_disabled() {
  set +u
  # shellcheck disable=SC1090
  source "$1"
  set -u
}

source_ros() {
  source_with_nounset_disabled /opt/ros/galactic/setup.bash
}

source_workspace() {
  source_with_nounset_disabled "$WORKSPACE/install/setup.bash"
}

require_normal_user() {
  [[ "${EUID}" -ne 0 ]] || die "请用普通用户运行脚本，不要使用 sudo 直接运行。脚本内部会在需要时调用 sudo。"
  command -v sudo >/dev/null 2>&1 || die "缺少 sudo，请先安装 sudo 或切换到有 sudo 权限的普通用户。"
  sudo -v
}

validate_options() {
  if [[ -z "$WORKSPACE_ARCHIVE" && -f "$INVOCATION_DIR/cyberdog_home.tgz" ]]; then
    WORKSPACE_ARCHIVE="$INVOCATION_DIR/cyberdog_home.tgz"
    info "检测到当前目录的 cyberdog_home.tgz，将优先使用: $WORKSPACE_ARCHIVE"
  fi

  [[ "$FROM_STEP" =~ ^[0-9]+$ ]] || die "--from-step/--resume-from 必须是 1 到 $TOTAL_STEPS 之间的数字。"
  (( FROM_STEP >= 1 && FROM_STEP <= TOTAL_STEPS )) || {
    die "--from-step/--resume-from 必须是 1 到 $TOTAL_STEPS 之间的数字，当前为 $FROM_STEP。"
  }
  [[ "$JOBS" =~ ^[0-9]+$ && "$JOBS" -ge 1 ]] || die "--jobs 必须是大于 0 的数字。"
  [[ "$SMOKE_SECONDS" =~ ^[0-9]+$ && "$SMOKE_SECONDS" -ge 1 ]] || die "--smoke-seconds 必须是大于 0 的数字。"
  [[ -z "$WORKSPACE_ARCHIVE" || -f "$WORKSPACE_ARCHIVE" ]] || die "找不到 workspace archive: $WORKSPACE_ARCHIVE"
}

apt_install() {
  sudo DEBIAN_FRONTEND=noninteractive apt install -y "$@"
}

ensure_ubuntu_focal() {
  source /etc/os-release
  [[ "${ID:-}" == "ubuntu" && "${VERSION_CODENAME:-}" == "focal" ]] || {
    die "当前系统是 ${PRETTY_NAME:-unknown}，本脚本只面向 Ubuntu 20.04/focal。"
  }
  [[ "$(uname -m)" == "x86_64" || "$(uname -m)" == "amd64" ]] || {
    die "当前架构是 $(uname -m)，脚本按 x86_64 WSL2 环境准备。"
  }
}

setup_apt_sources() {
  sudo install -d -m 0755 /usr/share/keyrings

  run sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key \
    -o /usr/share/keyrings/ros-archive-keyring.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu focal main" | \
    sudo tee /etc/apt/sources.list.d/ros2.list >/dev/null

  run sudo curl -sSL https://packages.osrfoundation.org/gazebo.gpg \
    -o /usr/share/keyrings/pkgs-osrf-archive-keyring.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/pkgs-osrf-archive-keyring.gpg] http://packages.osrfoundation.org/gazebo/ubuntu-stable focal main" | \
    sudo tee /etc/apt/sources.list.d/gazebo-stable.list >/dev/null
}

install_ros_packages() {
  if ! apt-cache show ros-galactic-desktop >/dev/null 2>&1; then
    info "主 ROS2 apt 源未找到 Galactic 包，尝试切换到 Galactic final snapshot 源。"
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://snapshots.ros.org/galactic/final/ubuntu focal main" | \
      sudo tee /etc/apt/sources.list.d/ros2.list >/dev/null
    run sudo apt update
  fi

  apt-cache show ros-galactic-desktop >/dev/null 2>&1 || {
    die "apt 中仍找不到 ros-galactic-desktop，请检查网络、ROS apt 源或 snapshots.ros.org 可用性。"
  }

  apt_install \
    ros-galactic-desktop \
    ros-galactic-gazebo-ros \
    ros-galactic-gazebo-msgs \
    ros-galactic-gazebo-ros-pkgs \
    ros-galactic-xacro \
    python3-vcstool \
    python3-colcon-common-extensions \
    python3-colcon-mixin \
    python3-rosdep
}

ensure_rosdep() {
  if [[ -f /etc/ros/rosdep/sources.list.d/20-default.list ]]; then
    info "rosdep 默认 sources list 已存在，跳过 rosdep init。"
  else
    sudo rosdep init
  fi
  rosdep update
}

archive_contains_path() {
  local path="$1"
  [[ -n "$WORKSPACE_ARCHIVE" ]] || return 1
  tar -tzf "$WORKSPACE_ARCHIVE" | grep -E "^\\./${path%/}/|^${path%/}/" >/dev/null
}

extract_archive_path_to_home() {
  local path="$1"
  [[ -n "$WORKSPACE_ARCHIVE" ]] || return 1
  info "从 $WORKSPACE_ARCHIVE 解包 $path 到 /home。"
  if tar -tzf "$WORKSPACE_ARCHIVE" | grep "^\\./${path%/}/" >/dev/null; then
    run sudo tar -C /home -xzf "$WORKSPACE_ARCHIVE" "./${path%/}"
  else
    run sudo tar -C /home -xzf "$WORKSPACE_ARCHIVE" "${path%/}"
  fi
  sudo chown -R "$USER:$USER" "/home/${path%/}" 2>/dev/null || true
}

extract_workspace_from_archive_if_needed() {
  [[ -n "$WORKSPACE_ARCHIVE" ]] || return

  if [[ -f "$WORKSPACE/cyberdog_sim.repos" && -d "$WORKSPACE/src/cyberdog_simulator" && -d "$WORKSPACE/src/cyberdog_locomotion" ]]; then
    info "检测到已有完整工作区 $WORKSPACE，跳过 cyberdog_home.tgz 中的 cyberdog_sim 解包。"
    return
  fi

  if [[ "$WORKSPACE" != "/home/cyberdog_sim" ]]; then
    info "当前 workspace 不是 /home/cyberdog_sim，跳过自动解包 cyberdog_sim；必要时请显式准备该目录。"
    return
  fi

  if archive_contains_path "cyberdog_sim"; then
    extract_archive_path_to_home "cyberdog_sim"
  else
    info "$WORKSPACE_ARCHIVE 中未找到 cyberdog_sim，后续将尝试从 Git 仓库获取。"
  fi
}

repair_nested_src_layout() {
  local nested_src="$WORKSPACE/src/src"
  [[ -d "$nested_src" ]] || return 0

  info "检测到误导入目录 $nested_src，正在修正工作区布局。"
  mkdir -p "$WORKSPACE/src"

  local repo
  for repo in cyberdog_simulator cyberdog_locomotion; do
    if [[ -e "$nested_src/$repo" && ! -e "$WORKSPACE/src/$repo" ]]; then
      info "移动 $nested_src/$repo 到 $WORKSPACE/src/$repo。"
      run mv "$nested_src/$repo" "$WORKSPACE/src/$repo"
    fi
  done

  if rmdir "$nested_src" 2>/dev/null; then
    info "已移除空目录 $nested_src。"
    return
  fi

  local backup_dir="$WORKSPACE/_setup_backup/src_src_$(date +%Y%m%d_%H%M%S)"
  mkdir -p "$(dirname "$backup_dir")"
  info "$nested_src 中仍有内容，移动到 $backup_dir，避免 colcon 发现重复包。"
  run mv "$nested_src" "$backup_dir"
}

run_cmake_find_lcm() {
  local probe_dir
  local status
  probe_dir="$(mktemp -d)"
  set +e
  (
    cd "$probe_dir"
    cmake --find-package -DNAME=lcm -DCOMPILER_ID=GNU -DLANGUAGE=CXX -DMODE=EXIST
  ) | grep -q 'lcm found'
  status=$?
  set -e
  rm -rf "$probe_dir"
  return "$status"
}

lcm_installation_ok() {
  command -v lcm-gen >/dev/null 2>&1 &&
    command -v lcm-spy >/dev/null 2>&1 &&
    command -v lcm-logplayer-gui >/dev/null 2>&1 &&
    command -v lcm-logger >/dev/null 2>&1 &&
    [[ -f /usr/local/lib/lcm/cmake/lcmConfig.cmake ]] &&
    [[ -f /usr/local/share/java/lcm.jar ]] &&
    run_cmake_find_lcm
}

prepare_lcm() {
  if lcm_installation_ok; then
    info "LCM 已安装到 /usr/local，跳过源码安装。"
    return
  fi

  info "LCM 未完整安装，将从源码构建并安装到 /usr/local。"

  sudo mkdir -p "$LCM_DIR"
  sudo chown -R "$USER:$USER" "$LCM_DIR"

  if [[ ! -d "$LCM_DIR/.git" && "$LCM_DIR" == "/home/lcm" ]] && archive_contains_path "lcm"; then
    rmdir "$LCM_DIR" 2>/dev/null || true
    extract_archive_path_to_home "lcm"
  fi

  if [[ ! -d "$LCM_DIR/.git" ]]; then
    rmdir "$LCM_DIR" 2>/dev/null || true
    run git clone https://github.com/lcm-proj/lcm.git "$LCM_DIR"
  fi

  if ! git -C "$LCM_DIR" cat-file -e "${LCM_REF}^{commit}" 2>/dev/null; then
    run git -C "$LCM_DIR" fetch --tags origin
  fi
  run git -C "$LCM_DIR" checkout "$LCM_REF"
  run cmake -S "$LCM_DIR" -B "$LCM_DIR/build" \
    -DLCM_ENABLE_JAVA=ON \
    -DLCM_ENABLE_PYTHON=ON
  run cmake --build "$LCM_DIR/build" -j"$JOBS"
  run sudo cmake --install "$LCM_DIR/build"
  run sudo ldconfig
  lcm_installation_ok || die "LCM 安装后健康检查仍未通过，请查看上方 cmake/install 输出。"
}

prepare_workspace() {
  if [[ -n "$WORKSPACE_ARCHIVE" ]]; then
    extract_workspace_from_archive_if_needed
    sudo chown -R "$USER:$USER" "$WORKSPACE" /home/lcm /home/eigen-git-mirror /home/cyberdog_ws 2>/dev/null || true
  fi

  if [[ ! -f "$WORKSPACE/cyberdog_sim.repos" ]]; then
    sudo mkdir -p "$WORKSPACE"
    sudo chown -R "$USER:$USER" "$WORKSPACE"
    run git clone "$REPO_URL" "$WORKSPACE"
  fi

  [[ -f "$WORKSPACE/cyberdog_sim.repos" ]] || die "工作区缺少 cyberdog_sim.repos: $WORKSPACE"

  cd "$WORKSPACE"
  mkdir -p src
  repair_nested_src_layout
  if [[ ! -d src/cyberdog_simulator || ! -d src/cyberdog_locomotion ]]; then
    run vcs import < cyberdog_sim.repos
    repair_nested_src_layout
  else
    info "检测到 src/cyberdog_simulator 和 src/cyberdog_locomotion，跳过 vcs import。"
  fi

  local cmake_file="$WORKSPACE/src/cyberdog_locomotion/CMakeLists.txt"
  [[ -f "$cmake_file" ]] || die "找不到 $cmake_file"
  if grep -q 'option(BUILD_ROS.*OFF)' "$cmake_file"; then
    info "将 cyberdog_locomotion 的 BUILD_ROS 切换为 ON。"
    perl -0pi -e 's/option\(BUILD_ROS\s+"Build cyber dog for ROS2"\s+OFF\)/option(BUILD_ROS "Build cyber dog for ROS2" ON)/' "$cmake_file"
  fi
}

build_workspace() {
  cd "$WORKSPACE"
  repair_nested_src_layout
  source_ros

  if [[ "$CLEAN_BUILD" -eq 1 ]]; then
    info "清理旧的 build/install/log。"
    rm -rf build install log
  fi

  run colcon build \
    --merge-install \
    --symlink-install \
    --packages-up-to cyberdog_locomotion cyberdog_simulator \
    --parallel-workers "$JOBS"
}

check_command() {
  command -v "$1" >/dev/null 2>&1 || die "命令不可用: $1"
}

verify_installation() {
  cd "$WORKSPACE"
  source_ros
  source_workspace

  check_command gazebo
  check_command gzserver
  run_probe gazebo --version
  run_probe gzserver --version

  local eigen_version
  eigen_version="$(pkg-config --modversion eigen3)"
  [[ "$eigen_version" == "3.3.7" ]] || die "Eigen 版本应为 3.3.7，当前为 $eigen_version"
  info "Eigen 版本正常: $eigen_version"

  check_command lcm-gen
  check_command lcm-spy
  check_command lcm-logplayer-gui
  check_command lcm-logger
  [[ -f /usr/local/lib/lcm/cmake/lcmConfig.cmake ]] || die "缺少 /usr/local/lib/lcm/cmake/lcmConfig.cmake"
  [[ -f /usr/local/share/java/lcm.jar ]] || die "缺少 /usr/local/share/java/lcm.jar"
  run_cmake_find_lcm || {
    die "CMake 无法找到 LCM。"
  }
  info "LCM 安装检查正常。"

  run ros2 pkg prefix cyberdog_gazebo
  run ros2 pkg prefix cyberdog_locomotion
  run ros2 pkg prefix cyberdog_visual
  [[ -x install/lib/cyberdog_locomotion/cyberdog_control ]] || die "缺少 cyberdog_control 可执行文件。"
  [[ -f install/lib/liblegged_plugin.so ]] || die "缺少 liblegged_plugin.so。"
  if ldd install/lib/liblegged_plugin.so | grep 'not found'; then
    die "liblegged_plugin.so 存在未解析动态库。"
  fi
  info "构建产物检查正常。"
}

launch_for_seconds() {
  local name="$1"
  local seconds="$2"
  shift 2

  info "启动冒烟测试: $name (${seconds}s)"
  set +e
  timeout --signal=INT --kill-after=8s "${seconds}s" "$@"
  local status=$?
  set -e

  case "$status" in
    0|124|130)
      info "$name 冒烟测试正常。"
      ;;
    *)
      die "$name 冒烟测试失败，退出码 $status。"
      ;;
  esac
}

wait_for_gazebo_ready() {
  local timeout_seconds="$1"
  local waited=0

  while [[ "$waited" -lt "$timeout_seconds" ]]; do
    if pgrep -x gzserver >/dev/null && [[ -e /dev/shm/development-simulator ]]; then
      return 0
    fi
    sleep 1
    waited=$((waited + 1))
  done

  return 1
}

stop_process_group() {
  local pid="$1"
  if kill -0 "$pid" >/dev/null 2>&1; then
    kill -INT "-$pid" >/dev/null 2>&1 || kill -INT "$pid" >/dev/null 2>&1 || true
    sleep 3
  fi
  if kill -0 "$pid" >/dev/null 2>&1; then
    kill -TERM "-$pid" >/dev/null 2>&1 || kill -TERM "$pid" >/dev/null 2>&1 || true
  fi
  wait "$pid" >/dev/null 2>&1 || true
}

run_gazebo_control_smoke() {
  local gazebo_launch="$1"
  local log_dir
  log_dir="$(mktemp -d)"

  info "启动 Gazebo headless 后台验收，日志目录: $log_dir"
  setsid ros2 launch cyberdog_gazebo "$gazebo_launch" headless:=True gui:=False paused:=False \
    >"$log_dir/gazebo.log" 2>&1 &
  local gazebo_pid=$!

  if ! wait_for_gazebo_ready 90; then
    tail -n 80 "$log_dir/gazebo.log" || true
    stop_process_group "$gazebo_pid"
    die "Gazebo 未在 90 秒内就绪，未检测到 gzserver 和 /dev/shm/development-simulator。"
  fi
  info "Gazebo headless 已就绪。"

  info "启动冒烟测试: Control launch with Gazebo (${SMOKE_SECONDS}s)"
  set +e
  timeout --signal=INT --kill-after=8s "${SMOKE_SECONDS}s" \
    ros2 launch cyberdog_gazebo cyberdog_control_launch.py
  local control_status=$?
  set -e
  stop_process_group "$gazebo_pid"

  case "$control_status" in
    0|124|130)
      info "Control launch with Gazebo 冒烟测试正常。"
      ;;
    *)
      die "Control launch with Gazebo 冒烟测试失败，退出码 $control_status。"
      ;;
  esac

  info "Gazebo + control 联合冒烟测试正常。"
}

verify_runtime_steps() {
  cd "$WORKSPACE"
  source_ros
  source_workspace

  local gazebo_launch="gazebo.launch.py"
  if [[ -f "$WORKSPACE/src/cyberdog_simulator/cyberdog_gazebo/launch/race_gazebo.launch.py" ]]; then
    gazebo_launch="race_gazebo.launch.py"
  fi

  if [[ "$NO_RUNTIME_SMOKE" -eq 0 ]]; then
    run_gazebo_control_smoke "$gazebo_launch"
    if [[ -n "${DISPLAY:-}" ]]; then
      launch_for_seconds "RViz visual launch" "$SMOKE_SECONDS" \
        ros2 launch cyberdog_visual cyberdog_visual.launch.py
      launch_for_seconds "LCM replay visual launch" "$SMOKE_SECONDS" \
        ros2 launch cyberdog_visual cyberdog_lcm_repaly.launch.py
    else
      info "未检测到 DISPLAY，跳过 RViz/LCM replay 图形冒烟测试。"
    fi
    if [[ "$WITH_GUI_SMOKE" -eq 1 ]]; then
      launch_for_seconds "Gazebo GUI launch" "$SMOKE_SECONDS" \
        ros2 launch cyberdog_gazebo "$gazebo_launch" headless:=False gui:=True paused:=False
    else
      info "Gazebo GUI 冒烟测试默认跳过；需要时可加 --with-gui-smoke。"
    fi
  else
    info "已按参数跳过 ROS launch 冒烟测试。"
  fi

  run ros2 launch cyberdog_gazebo "$gazebo_launch" --show-args
  run ros2 launch cyberdog_gazebo cyberdog_control_launch.py --show-args
  run ros2 launch cyberdog_visual cyberdog_visual.launch.py --show-args
  run ros2 launch cyberdog_visual cyberdog_lcm_repaly.launch.py --show-args

  local lcm_scripts="$WORKSPACE/src/cyberdog_locomotion/scripts"
  [[ -x "$lcm_scripts/make_types.sh" ]] || die "缺少可执行脚本: $lcm_scripts/make_types.sh"
  [[ -x "$lcm_scripts/launch_lcm_logplayer.sh" ]] || die "缺少可执行脚本: $lcm_scripts/launch_lcm_logplayer.sh"
  (
    cd "$lcm_scripts"
    run ./make_types.sh
  )
  info "LCM log 回放类型生成检查正常。"

  ip link show >/dev/null
  if ip link show eth0 >/dev/null 2>&1; then
    sudo ip link set eth0 multicast on || true
    sudo ip route add 224.0.0.0/4 dev eth0 || true
    info "WSL2 LCM multicast 路由检查/配置完成。"
  else
    info "未找到 eth0，跳过 multicast 路由配置。"
  fi

  info "步骤 10-12 的自动验收检查正常。"
}

main() {
  require_normal_user
  validate_options
  if (( FROM_STEP > 1 )); then
    info "从第 $FROM_STEP/$TOTAL_STEPS 步继续，前面的步骤将跳过。"
  fi

  if begin_step 1 "检查 Ubuntu 20.04、WSL2/WSLg 和基础环境"; then
    ensure_ubuntu_focal
    info "系统: $(source /etc/os-release && printf '%s' "$PRETTY_NAME"), 架构: $(uname -m)"
    info "DISPLAY=${DISPLAY:-<empty>}, WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-<empty>}"
    if [[ -z "${DISPLAY:-}" ]]; then
      info "未检测到 DISPLAY。若需要 Gazebo/RViz GUI，请确认 WSLg 或外部 X Server 已启动。"
    fi
  fi

  if begin_step 2 "安装基础系统包"; then
    if [[ "$SKIP_APT" -eq 0 ]]; then
      run sudo apt update
      apt_install \
        software-properties-common ca-certificates curl gnupg lsb-release locales \
        git vim nano build-essential cmake pkg-config \
        net-tools iproute2 iputils-ping \
        libglib2.0-dev python3-dev python3-setuptools \
        openjdk-11-jdk \
        mesa-utils dbus-x11 gnome-terminal x11-apps
      run sudo locale-gen en_US en_US.UTF-8
      run sudo update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8
      export LANG=en_US.UTF-8
      run sudo add-apt-repository -y universe
      run sudo add-apt-repository -y multiverse
    else
      info "已按参数跳过 apt 基础包安装。"
    fi
  fi

  if begin_step 3 "配置 ROS2 和 Gazebo apt 源"; then
    if [[ "$SKIP_APT" -eq 0 ]]; then
      setup_apt_sources
      run sudo apt update
    else
      info "已按参数跳过 apt 源配置。"
    fi
  fi

  if begin_step 4 "安装 ROS2 Galactic"; then
    if [[ "$SKIP_APT" -eq 0 ]]; then
      install_ros_packages
    else
      info "已按参数跳过 ROS2 包安装。"
    fi
  fi

  if begin_step 5 "初始化 rosdep 并写入 shell 环境"; then
    source_ros
    ensure_rosdep
    append_once "source /opt/ros/galactic/setup.bash" "$HOME/.bashrc"
    append_once "export ROS_LOCALHOST_ONLY=0" "$HOME/.bashrc"
  fi

  if begin_step 6 "安装 Gazebo Classic 11"; then
    if [[ "$SKIP_APT" -eq 0 ]]; then
      apt_install gazebo11 libgazebo11-dev
    else
      info "已按参数跳过 Gazebo 包安装。"
    fi
  fi

  if begin_step 7 "安装并验证 Eigen 3.3.7"; then
    if [[ "$SKIP_APT" -eq 0 ]]; then
      apt_install libeigen3-dev
    fi
    [[ "$(pkg-config --modversion eigen3)" == "3.3.7" ]] || die "Eigen 版本不是 3.3.7。"
  fi

  if begin_step 8 "从源码安装 LCM"; then
    prepare_lcm
  fi

  if begin_step 9 "获取或准备 /home/cyberdog_sim 工作区"; then
    prepare_workspace
  fi

  if begin_step 10 "构建 Cyberdog 仿真工作区"; then
    if [[ "$SKIP_BUILD" -eq 0 ]]; then
      build_workspace
      info "构建完成。"
    else
      info "已按参数跳过 colcon build。"
    fi
  fi

  if begin_step 11 "验证构建产物和核心依赖"; then
    verify_installation
    info "构建验收正常。"
  fi

  if begin_step 12 "验证启动、LCM log 回放和 WSL2 multicast"; then
    verify_runtime_steps
  fi

  printf '\n[SUCCESS] Cyberdog WSL2 Ubuntu 20.04 环境构建完成，测试正常。\n'
  printf '[SUCCESS] 详细日志: %s\n' "$LOG_FILE"
}

main "$@"
