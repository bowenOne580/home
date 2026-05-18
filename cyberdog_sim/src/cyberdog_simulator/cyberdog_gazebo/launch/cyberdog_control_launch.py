#!/usr/bin/python3
#
# Copyright (c) 2023-2023 Beijing Xiaomi Mobile Software Co., Ltd. All rights reserved.

# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at

#      http://www.apache.org/licenses/LICENSE-2.0

# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

import os

import launch
from ament_index_python.packages import get_package_share_directory


def generate_launch_description():
    library_dir = get_package_share_directory('cyberdog_locomotion')
    cmd_path = os.path.join(library_dir, "../../lib/cyberdog_locomotion")
    open_cmd = (
        "echo 'Waiting for Gazebo shared memory...' && "
        "for i in $(seq 1 120); do "
        "  if pgrep -x gzserver >/dev/null && [ -e /dev/shm/development-simulator ]; then break; fi; "
        "  sleep 0.5; "
        "done; "
        "if ! pgrep -x gzserver >/dev/null || [ ! -e /dev/shm/development-simulator ]; then "
        "  echo 'Timed out waiting for gzserver and /dev/shm/development-simulator. Is Gazebo running and has the robot spawned?' >&2; "
        "  exit 1; "
        "fi; "
        "cd " + cmd_path + " && ./cyberdog_control m s"
    )

    return launch.LaunchDescription([
        launch.actions.ExecuteProcess(
            cmd=['bash', '-lc', open_cmd],
            output='screen'
        )
    ])

if __name__ == '__main__':
    generate_launch_description()
