#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_DIR="$(cd "${SCRIPT_DIR}/../../../.." && pwd)"
cd "${WORKSPACE_DIR}"
source /opt/ros/galactic/setup.bash
source install/setup.bash

ros2 launch cyberdog_gazebo cyberdog_control_launch.py
