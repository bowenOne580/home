#!/bin/bash
set -e

# gnome-terminal -t "cyberdog_gazebo" -x bash -c "source /opt/ros/galactic/setup.bash;source install/setup.bash;ros2 launch cyberdog_gazebo gazebo.launch.py rname:=l91_p1_1;exec bash;"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_DIR="$(cd "${SCRIPT_DIR}/../../../.." && pwd)"
cd "${WORKSPACE_DIR}"
source /opt/ros/galactic/setup.bash
source install/setup.bash

ros2 launch cyberdog_visual cyberdog_visual.launch.py
