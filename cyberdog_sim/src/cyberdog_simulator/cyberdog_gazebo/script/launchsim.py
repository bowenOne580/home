#!/usr/bin/env python3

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

from pathlib import Path
import os
import shutil
import subprocess
import sys
import time


def _workspace_dir():
    return Path(__file__).resolve().parents[4]


def _start_dbus_session():
    if shutil.which('dbus-launch') is None:
        return False

    output = subprocess.check_output(['dbus-launch', '--sh-syntax'], text=True)
    for line in output.splitlines():
        if not line.startswith('DBUS_SESSION_BUS_') or '=' not in line:
            continue
        key, value = line.split('=', 1)
        os.environ[key] = value.strip().strip(';').strip("'")
    return 'DBUS_SESSION_BUS_ADDRESS' in os.environ


def _run_in_terminal(title, script, workspace):
    command = (
        f'cd "{workspace}" && '
        'source /opt/ros/galactic/setup.bash && '
        'source install/setup.bash && '
        f'bash "{script}"; '
        'exec bash'
    )
    terminal_cmd = ['gnome-terminal', '--title', title, '--', 'bash', '-lc', command]
    result = subprocess.run(
        terminal_cmd, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)

    if result.returncode != 0 and _start_dbus_session():
        result = subprocess.run(
            terminal_cmd, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)

    if result.returncode != 0:
        sys.stderr.write(result.stdout)
        sys.stderr.write(result.stderr)
        raise subprocess.CalledProcessError(result.returncode, terminal_cmd)


def launchsim():
    workspace = _workspace_dir()
    script_dir = Path(__file__).resolve().parent

    if shutil.which('gnome-terminal') is None:
        raise RuntimeError(
            'gnome-terminal not found. Install it with: sudo apt install -y gnome-terminal dbus-x11')
    if not (workspace / 'install' / 'setup.bash').is_file():
        raise RuntimeError(
            f'Workspace is not built: {workspace}/install/setup.bash is missing')

    _run_in_terminal('cyberdog_gazebo', script_dir / 'launchgazebo.sh', workspace)
    time.sleep(5)
    _run_in_terminal('cyberdog_visual', script_dir / 'launchvisual.sh', workspace)
    _run_in_terminal('cyberdog_control', script_dir / 'launchcontrol.sh', workspace)

if __name__=="__main__":
    launchsim()
