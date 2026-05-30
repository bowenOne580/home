#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_DIR="$(cd "${SCRIPT_DIR}/../../../.." && pwd)"
cd "${WORKSPACE_DIR}"
source /opt/ros/galactic/setup.bash
source install/setup.bash
chmod +x src/cyberdog_simulator/cyberdog_gazebo/script/gazebolauncher.py

if ! pgrep -x gzserver >/dev/null; then
  rm -f /dev/shm/development-simulator /dev/shm/sem.robot2sim /dev/shm/sem.sim2robot
fi

GAZEBO_WORLD="${CYBERDOG_GAZEBO_WORLD:-race}"
GAZEBO_GUI="${CYBERDOG_GAZEBO_GUI:-0}"

case "${GAZEBO_GUI,,}" in
1|true|yes|on)
  GAZEBO_HEADLESS=false
  GAZEBO_GUI_ARG=true
  GAZEBO_PAUSED="${CYBERDOG_GAZEBO_PAUSED:-true}"
  ;;
*)
  GAZEBO_HEADLESS=true
  GAZEBO_GUI_ARG=false
  GAZEBO_PAUSED="${CYBERDOG_GAZEBO_PAUSED:-false}"
  ;;
esac

python3 src/cyberdog_simulator/cyberdog_gazebo/script/gazebolauncher.py \
  ros2 launch cyberdog_gazebo race_gazebo.launch.py use_lidar:=true \
  wname:="${GAZEBO_WORLD}" \
  headless:="${GAZEBO_HEADLESS}" \
  gui:="${GAZEBO_GUI_ARG}" \
  paused:="${GAZEBO_PAUSED}"
