English | [简体中文](README.md)

## 📁 Project Introduction

> auto_scripts_tools is a collection of application scripts featuring many handy one-click scripts for Linux, Python, and more. For tedious setups and repetitive configurations, you can use the scripts here to get things done directly!



## 📦 Repository Contents

This repository contains the following categories of practical scripts:

#### 1. Notification scripts:

- DingTalk bot: wraps DingTalk robot notifications (webhook)
- Email: wraps 163/126 mailbox (email and attachment sending)

#### 2. Inspection scripts (Server_Patrol_Script):

- Server inspection script: for daily scheduled automatic inspection of Linux servers; supports CentOS/Debian/Ubuntu, with email notifications (requires mail support)

#### 3. Centralized configuration management (ConfigFiles):

- Stores personalized configuration files for software and systems, managed and modified in one place

#### 4. Linux automation scripts (Linux_auto_scripts):

nvidia-container-toolkit-install: install NVIDIA Container Toolkit from a China mirror

Linux_auto_scripts includes: **Linux system initialization script, one-click Linux software installation scripts, common Linux shell scripts**

- Linux system initialization script: for initializing new servers and freshly installed systems, installing software, etc.
- One-click Linux software installation scripts: for installing common and complex software on Linux
- Common Linux shell scripts: common one-click Linux configuration (system and software)

#### 5. ROS related (Ros_Correlation):

- docker_ros_config: configuration files modified when installing ROS in Docker
- fishros_mod: one-click Docker ROS installer extracted from the FishROS one-click install script
- rosdistro: mirror switching, so rosdistro (rosdep update) works in mainland China
- docker ros: install the Docker ROS edition and initialize Docker ROS
- install ros: one-click ROS installation, supports ROS1 kinetic/melodic/noetic and ROS2 foxy/galactic/humble/jazzy
- env init: ROS dependency environment initialization and common dependency package installation

#### 6. Database related (Mysql):

+ MySQL 8.0 installation, supports Debian/Ubuntu
+ MySQL database backup, supports backing up multiple databases

#### 7. Python automation scripts (Python_Correlation):

- file_renamer.py: batch rename tool
- logger.py: wrapped Python logging library
- mqtt_client.py: wrapped MQTT publish/subscribe library
- ups_info.py: UPS information retrieval wrapper
- pip_initialize.sh: pip initialization script

#### 8. CAN (CAN communication related):

+ vcan_manager.sh: simple wrapper for Linux virtual CAN, integrating create, delete, check, send, and receive

#### 9. Windows_platform (Windows one-click scripts)

+ Powershell_Test.ps1: test script
+ System_Info.ps1: view detailed system information
+ MinGW-w64-Builds.ps1: install the MinGW-w64 toolchain

#### 10. Docker_Correlation (Docker-related scripts)

+ create_dockerfile.sh: Dockerfile creation example
+ docker_compose_install.sh: install the docker-compose program



## 💻 Supported Systems

+ **Ubuntu 16.04, 18.04, 20.04, 22.04, 24.04 (x86/Arm)**
+ **Debian 10, 11, 12, 13 (x86/Arm)**
+ **Fedora**
+ **CentOS 7**
+ **Windows 10 (requires PowerShell v7), Windows 11**



## 🖼️ Preview

<img src="./ConfigFiles/assets/main.png" alt="image-20260726191800668" style="zoom: 50%;" />



## 📖 Usage

**1. Clone the repository with git:**

```shell
# Note: if the GitHub link is unreachable, use the Gitee link; both repositories are updated in sync
# GitHub
git clone https://github.com/toluckykoi/auto_scripts_tools.git

# Gitee
git clone https://gitee.com/toluckykoi/auto_scripts_tools.git
```

**2. Run main.sh:**

```shell
cd auto_scripts_tools
./main.sh
```



## 🚀 Quick Commands

One-liner shortcuts for common operations:

```shell
# Quickly switch the system mirror source:
curl -fsSL https://gitee.com/toluckykoi/auto_scripts_tools/raw/main/luckykoi_go.sh \
    -o luckykoi_go.sh \
 && chmod +x luckykoi_go.sh \
 && ./luckykoi_go.sh source
# or
wget -qO luckykoi_go.sh https://gitee.com/toluckykoi/auto_scripts_tools/raw/main/luckykoi_go.sh && \
chmod +x luckykoi_go.sh && \
./luckykoi_go.sh source

# Quickly configure a pip mirror:
curl -fsSL https://gitee.com/toluckykoi/auto_scripts_tools/raw/main/luckykoi_go.sh | bash -s pip
# or
wget -qO- https://gitee.com/toluckykoi/auto_scripts_tools/raw/main/luckykoi_go.sh | bash -s pip
```



## ℹ️ Other Notes

> All tools in this repository are one-shot runs. If you need them to run repeatedly, add the scripts to the system's scheduled tasks (cron); if you use a management panel such as "Baota Panel", add a scheduled task in the panel yourself! (One-click scheduled task setup should be supported in the future).
>
> If you don't run scripts via main.sh, check which files exist in the relevant script directory, `cd` into it, grant execute permission, and then run the script.



#### linux_init_script.sh:

**Notes on using the `linux_init_script.sh` Linux system initialization tool:**

The default Linux account created by initialization is `toluckykoi` with password `toluckykoi.123qwe`; when running the one-click `linux_init_script.sh` script, **remember to change the account and password**. Ways to change them:

**1. Temporary change (passing arguments):**

Pass the account and password as arguments when running the script, for example:

```shell
sudo ./linux_init_script.sh your_account your_password
# Example
sudo ./linux_init_script.sh user password
```

**2. Changing the default account and password:**

1. Open the script with `vim linux_init_script.sh`

2. Change `default_username=toluckykoi` to your own username, and `default_password="toluckykoi.123qwe"` to your own password

3. `:wq` to save and exit

When running via `main.sh` (System Management Tools -> One-click System Initialization, or Server -> Baota Panel + Docker System Initialization), the script asks whether to customize the username/password before starting; pressing Enter uses the default account and password above.



#### db_manager.py:

db_manager.py is a backup and restore tool for MySQL databases. It can be run directly or used as a library. Before using it, prepare your `.env` file!

Command-line usage:

```shell
# Run backup
python db_manager.py backup --dbs you_database --user you_database_user

# Run restore
python db_manager.py restore /path/to/database_file.sql --db you_recover_database --user you_database_user
```

Python usage:

```python
# Back up the database
from db_manager import SecureDatabaseManager

# Initialize the database manager
manager = SecureDatabaseManager(
    db_name="my_database",
    user="my_user",
    password="my_password",  # optional; can be omitted if already set in the .env file
    host="localhost",
    port=3306
)

# Run backup
backup_path = manager.backup()
print(f"Backup saved to: {backup_path}")


# Restore the database
from db_manager import SecureDatabaseManager

# Initialize the database manager
manager = SecureDatabaseManager(
    db_name="my_database",
    user="my_user",
    password="my_password",  # optional; can be omitted if already set in the .env file
    host="localhost",
    port=3306
)

# Run restore
manager.restore("/path/to/your/backup_file.sql")
print("Database restored successfully.")
```



## 📋 Feature List

The project currently implements the following feature modules:

#### CAN related:

- Using virtual CAN interfaces on Linux

#### Environment related:

+ Aggregate Python third-party libraries so dependencies can be installed directly from requirements.txt
+ Provide dependencies for relevant ROS versions

#### Linux related:

+ Server inspection script
+ Software installation: emqx, intranet penetration, jupyter, nodejs, nvm, pm2, virtualenv, nvidia-container-toolkit, RustDesk
+ One-click scripts: change Linux hostname, conda initialization, crontab scheduled tasks, Python virtual environment creation (supports venv, uv, conda, Virtualenv), swap management, system information viewer, virtual serial port creation/management, network priority setup, Debian sudo one-click initialization
+ One-click initialization of Linux system configuration (fresh machine setup)
+ One-click switching of Linux system mirror sources to speed up software installation

#### Python related:

+ Wrapper around the logging library for convenient reuse
+ Secondary wrapper around the mqtt library for convenient reuse
+ Python helper scripts: initialize the pip tool

#### ROS related:

+ One-click ROS installation, with one-click ROS environment setup
+ One-click build and installation of opencv and cJSON from source
+ Use rosdep in mainland China environments
+ One-click Docker ROS installation, with one-click ROS environment setup

#### Windows related:

+ View system configuration information
+ One-click installation of the development environment: MinGW



## 🔄 Updates

+ 2025-01-30 Initializing
+ 2026-07-26 Add interactive entry script execution
