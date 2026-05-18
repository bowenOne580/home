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

# ros2 launch cyberdog_gazebo gazebo.launch.py
python3 src/cyberdog_simulator/cyberdog_gazebo/script/gazebolauncher.py ros2 launch cyberdog_gazebo race_gazebo.launch.py
