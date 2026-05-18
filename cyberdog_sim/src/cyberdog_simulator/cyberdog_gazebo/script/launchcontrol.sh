#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_DIR="$(cd "${SCRIPT_DIR}/../../../.." && pwd)"
cd "${WORKSPACE_DIR}"
source /opt/ros/galactic/setup.bash
source install/setup.bash

echo "Waiting for Gazebo shared memory..."
for _ in $(seq 1 120); do
  if pgrep -x gzserver >/dev/null && [[ -e /dev/shm/development-simulator ]]; then
    break
  fi
  sleep 0.5
done

if ! pgrep -x gzserver >/dev/null || [[ ! -e /dev/shm/development-simulator ]]; then
  echo "Timed out waiting for gzserver and /dev/shm/development-simulator. Is Gazebo running and has the robot spawned?" >&2
  exit 1
fi

ros2 launch cyberdog_gazebo cyberdog_control_launch.py
