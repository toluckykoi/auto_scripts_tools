# -*- coding: utf-8 -*-
from base import BaseTool
from base import PrintUtils, CmdTask, FileUtils, AptUtils, ChooseTask
from base import osversion, osarch
from base import run_tool_file
import os as _os
import sys as _sys
_p = _os.path.dirname(_os.path.abspath(__file__))
while _p != _os.path.dirname(_p) and not _os.path.isdir(_os.path.join(_p, 'Common_Lib')):
    _p = _os.path.dirname(_p)
_sys.path.insert(0, _os.path.join(_p, 'Common_Lib'))
from i18n import t


class Tool(BaseTool):
    def __init__(self):
        self.name = t("一键安装Docker，支持amd64和arm64架构系统", "One-click Docker installation, supports amd64 and arm64 systems")
        self.type = BaseTool.TYPE_INSTALL
        self.author = 'alyssa'

        self.run()

    def install_docker(self):
        """
        Executing Docker install script with updated commands for new installation steps.
        """
        PrintUtils.print_info(t("开始根据系统架构,为你下载对应版本的docker~", "Downloading the Docker package for your system architecture..."))

        # Check if apt is available
        if not AptUtils.checkapt():
            return False

        # Pre-installation steps
        CmdTask('sudo apt-get update', 120, os_command=True).run()
        CmdTask('DEBIAN_FRONTEND=noninteractive sudo apt-get install -y ca-certificates curl gnupg ', 120, os_command=True).run()
        CmdTask('sudo install -m 0755 -d /etc/apt/keyrings', 10, os_command=True).run()

        # Add Docker GPG key
        CmdTask('curl -fsSL https://mirrors.aliyun.com/docker-ce/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg', 10, os_command=True).run()
        CmdTask('sudo chmod a+r /etc/apt/keyrings/docker.gpg', 10,os_command=True).run()

        # Add Docker repository
        if osarch == 'amd64':
            CmdTask('echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.gpg] https://mirrors.tuna.tsinghua.edu.cn/docker-ce/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list ', os_command=True).run()
        elif osarch == 'arm64':
            CmdTask('echo "deb [arch=arm64 signed-by=/etc/apt/keyrings/docker.gpg] https://mirrors.tuna.tsinghua.edu.cn/docker-ce/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list ', os_command=True).run()
        else:
            return False

        # Update apt index and install Docker
        PrintUtils.print_info(t("下载完成,接下来升级apt索引~", "Download complete; updating apt index..."))
        CmdTask('sudo apt-get update ', 10,os_command=True).run()
        PrintUtils.print_info(t("开始安装最新版本docker CE~", "Installing the latest Docker CE..."))
        CmdTask('DEBIAN_FRONTEND=noninteractive sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin docker-ce-rootless-extras docker-buildx-plugin', 120,os_command=True).run()

        # Post-installation steps
        CmdTask('sudo groupadd docker', 10,os_command=True).run()
        users = input(t("请输入需要添加到Docker组的用户名,多个用户用空格分隔: ", "Enter usernames to add to the Docker group (separate multiple users with spaces): "))
        CmdTask('sudo gpasswd -a {} docker'.format(users), 10,os_command=True).run()
        # CmdTask('newgrp docker', 10,os_command=True).run()

        PrintUtils.print_info(t("安装完成,接下来你可以尝试使用docker --version指令测试是有正常回显~", "Installation complete. You can now run 'docker --version' to verify it works."))

    def run(self):
        self.install_docker()
