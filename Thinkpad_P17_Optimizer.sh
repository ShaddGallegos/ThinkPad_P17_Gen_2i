#!/bin/bash
#
# ThinkPad P17 System Optimizer 
# Comprehensive system configuration and optimization for ThinkPad P17 with NVIDIA RTX A5000
#
# Merged from: system_optimizer.sh, kde.sh, kde_manager.sh
# Author: GitHub Copilot
# Date: September 6, 2025
# Version: 1.1
#

set -e

# Color formatting
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
NC='\033[0m' # No Color

# System specific constants
readonly LAPTOP_MODEL="ThinkPad P17 Gen 2i"
readonly PRODUCT_CODE="20YU002KUS"
readonly GPU_MODEL="NVIDIA RTX A5000 Mobile"

# Helper functions
print_header() {
  echo
  echo -e "${MAGENTA}=== $1 ===${NC}"
}

print_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }
print_step() { echo -e "${CYAN}[STEP]${NC} $1"; }

# Function to check if the script is being run with sudo
check_sudo() {
  if [[ $EUID -eq 0 ]]; then
    print_error "This script should not be run directly with sudo"
    print_error "It will prompt for sudo password when required"
    exit 1
  fi
}

# Function to determine desktop environment
get_desktop_session() {
  if [[ -n "$XDG_CURRENT_DESKTOP" ]]; then
    echo "$XDG_CURRENT_DESKTOP"
  elif [[ -n "$DESKTOP_SESSION" ]]; then
    echo "$DESKTOP_SESSION"
  else
    echo "unknown"
  fi
}

# Function to stop KDE services before doing any KDE-related operations
stop_kde_services() {
  print_info "Stopping KDE services..."
  
  # Check if krunner is running
  if pgrep -x "krunner" > /dev/null; then
    print_info "Stopping krunner..."
    kquitapp5 krunner 2>/dev/null || killall krunner 2>/dev/null
  else
    print_info "krunner is not running"
  fi
  
  # Check if plasmashell is running
  if pgrep -x "plasmashell" > /dev/null; then
    print_info "Stopping plasmashell..."
    kquitapp5 plasmashell 2>/dev/null || killall plasmashell 2>/dev/null
  else
    print_info "plasmashell is not running"
  fi
  
  # Kill other KDE services
  services=("kwin_x11" "kwin_wayland" "kded5")
  for service in "${services[@]}"; do
    if pgrep -x "$service" > /dev/null; then
      print_info "Stopping $service..."
      kquitapp5 "$service" 2>/dev/null || killall "$service" 2>/dev/null
    fi
  done
  
  sleep 2
  print_success "KDE services stopped"
}

# Function to backup KDE configuration
backup_kde_config() {
  print_info "Creating backup of KDE configuration..."
  timestamp=$(date +"%Y%m%d_%H%M%S")
  backup_dir="$HOME/kde_backup_$timestamp"
  mkdir -p "$backup_dir"
  
  # Backup key KDE configuration folders
  for dir in ".config/plasma-org.kde.plasma.desktop-appletsrc" \
            ".config/plasmashellrc" \
            ".config/kwinrc" \
            ".config/kdeglobals" \
            ".local/share/plasma"; do
    if [[ -e "$HOME/$dir" ]]; then
      cp -r "$HOME/$dir" "$backup_dir/" 2>/dev/null || :
    fi
  done
  
  print_success "Backup created at $backup_dir"
}

# Function to clean KDE config files
clean_kde_config() {
  print_info "Cleaning KDE configuration files..."
  
  # Remove key configuration files that will be recreated
  rm -rf ~/.config/plasma-org.kde.plasma.desktop-appletsrc 2>/dev/null || :
  rm -rf ~/.config/plasmashellrc 2>/dev/null || :
  rm -rf ~/.config/kwinrc 2>/dev/null || :
  rm -rf ~/.config/plasma-org.kde.plasma.desktop-appletsrc 2>/dev/null || :
  
  print_success "KDE configuration files cleaned"
}

# Function to clean cache files
clean_cache() {
  print_info "Cleaning KDE cache..."
  
  rm -rf ~/.cache/plasma* 2>/dev/null || :
  rm -rf ~/.cache/kioexec/krun 2>/dev/null || :
  rm -rf ~/.cache/kmail2/ 2>/dev/null || :
  
  print_success "Cache cleaned"
}

# Function to clean autostart items
clean_autostart() {
  print_info "Cleaning autostart items..."
  
  backup_dir="$HOME/autostart_backup_$(date +"%Y%m%d_%H%M%S")"
  mkdir -p "$backup_dir"
  
  # Backup autostart folder
  if [[ -d "$HOME/.config/autostart" ]]; then
    cp -r "$HOME/.config/autostart" "$backup_dir/" 2>/dev/null || :
    print_info "Backed up autostart directory to $backup_dir"
    
    # Check for and remove problematic autostart entries
    if ls "$HOME/.config/autostart"/*kdeconnect* &>/dev/null; then
      rm -f "$HOME/.config/autostart"/*kdeconnect* 
      print_info "Removed KDE Connect autostart entries"
    fi
  else
    print_info "No autostart directory found"
    mkdir -p "$HOME/.config/autostart"
  fi
  
  print_success "Autostart directory cleaned"
}

# Function to optimize KDE for ThinkPad P17 laptop
optimize_kde_for_thinkpad() {
  print_header "Optimizing KDE for ThinkPad P17"
  
  # Verify we're in KDE
  desktop=$(get_desktop_session)
  if [[ "$desktop" != *"KDE"* ]] && [[ "$desktop" != *"plasma"* ]]; then
    print_warning "Not running in KDE Plasma environment. Current: $desktop"
    print_warning "Some optimizations may not work correctly."
    read -p "Continue anyway? [y/N] " -r
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
      return
    fi
  else
    print_info "Detected KDE Plasma: $desktop"
  fi
  
  # Backup current KDE config
  backup_kde_config
  
  # Touchpad settings optimized for ThinkPad
  print_step "Configuring touchpad settings..."
  kwriteconfig5 --file kcminputrc --group Libinput --group "1739:0:Synaptics TM3471-020" --key "AccelSpeed" "0.35"
  kwriteconfig5 --file kcminputrc --group Libinput --group "1739:0:Synaptics TM3471-020" --key "NaturalScroll" "true"
  kwriteconfig5 --file kcminputrc --group Libinput --group "1739:0:Synaptics TM3471-020" --key "PointerAcceleration" "0.2"
  kwriteconfig5 --file kcminputrc --group Libinput --group "1739:0:Synaptics TM3471-020" --key "TapToClick" "true"
  
  # TrackPoint settings
  print_step "Configuring TrackPoint settings..."
  if [[ -d "/sys/devices/platform/i8042/serio1/serio2" ]]; then
    # Check if we need sudo for these operations
    if [[ ! -w /sys/devices/platform/i8042/serio1/serio2/sensitivity ]]; then
      # Create udev rule for TrackPoint settings persistence
      sudo tee /etc/udev/rules.d/10-trackpoint.rules > /dev/null <<EOF
ACTION=="add", SUBSYSTEM=="input", ATTR{name}=="TPPS/2 Elan TrackPoint", ATTR{device/sensitivity}="180", ATTR{device/speed}="120"
EOF
      sudo udevadm control --reload-rules
      sudo udevadm trigger
    else
      echo 180 > /sys/devices/platform/i8042/serio1/serio2/sensitivity
      echo 120 > /sys/devices/platform/i8042/serio1/serio2/speed
    fi
  fi
  
  # Power management settings
  print_step "Optimizing power management..."
  kwriteconfig5 --file powermanagementprofilesrc --group AC --group DimDisplay --key idleTime "600000"
  kwriteconfig5 --file powermanagementprofilesrc --group Battery --group DimDisplay --key idleTime "120000"
  kwriteconfig5 --file powermanagementprofilesrc --group AC --group DPMSControl --key idleTime "900000"
  kwriteconfig5 --file powermanagementprofilesrc --group Battery --group DPMSControl --key idleTime "600000"
  kwriteconfig5 --file powermanagementprofilesrc --group Battery --group SuspendSession --key idleTime "900000"
  kwriteconfig5 --file powermanagementprofilesrc --group AC --group SuspendSession --key idleTime "1800000"
  
  # Screen locking and security
  print_step "Configuring screen locking..."
  kwriteconfig5 --file kscreenlockerrc --group Daemon --key Timeout "10"
  kwriteconfig5 --file kscreenlockerrc --group Daemon --key LockGrace "10"
  
  # Desktop effects for better performance
  print_step "Optimizing desktop effects..."
  kwriteconfig5 --file kwinrc --group Compositing --key "GLPreferBufferSwap" "e"
  kwriteconfig5 --file kwinrc --group Compositing --key "GLTextureFilter" "1"
  kwriteconfig5 --file kwinrc --group Compositing --key "HiddenPreviews" "5"
  kwriteconfig5 --file kwinrc --group Compositing --key "WindowsBlockCompositing" "false"
  kwriteconfig5 --file kwinrc --group Compositing --key "XRenderSmoothScale" "false"
  
  # Disable animations for performance
  kwriteconfig5 --file kdeglobals --group KDE --key "AnimationDurationFactor" "0.5"
  
  # Display scaling for high DPI ThinkPad screen
  print_step "Configuring display scaling..."
  kwriteconfig5 --file kdeglobals --group KScreen --key "ScaleFactor" "1.25"
  kwriteconfig5 --file kcmfonts --group General --key "forceFontDPI" "120"
  
  # Theme settings
  print_step "Setting optimized theme..."
  kwriteconfig5 --file kdeglobals --group General --key "ColorScheme" "BreezeDark"
  kwriteconfig5 --file kdeglobals --group KDE --key "LookAndFeelPackage" "org.kde.breezedark.desktop"
  kwriteconfig5 --file kdeglobals --group Icons --key "Theme" "breeze-dark"
  
  # Task manager settings for better ergonomics
  print_step "Configuring taskbar..."
  kwriteconfig5 --file plasma-org.kde.plasma.desktop-appletsrc --group "Containments" --group "1" --group "Applets" --group "3" --group "Configuration" --key "forceStripes" "false"
  kwriteconfig5 --file plasma-org.kde.plasma.desktop-appletsrc --group "Containments" --group "1" --group "Applets" --group "3" --group "Configuration" --key "showOnlyCurrentDesktop" "true"
  kwriteconfig5 --file plasma-org.kde.plasma.desktop-appletsrc --group "Containments" --group "1" --group "Applets" --group "3" --group "Configuration" --key "showOnlyCurrentScreen" "false"
  
  print_success "KDE optimized for ThinkPad P17"
}

# Function to check NVIDIA status
check_nvidia_status() {
  print_header "Checking NVIDIA Status"
  
  # Check if NVIDIA card is present
  if ! lspci | grep -i nvidia > /dev/null; then
    print_error "No NVIDIA GPU found in this system. Exiting NVIDIA configuration."
    return 1
  fi
  
  print_info "Detected NVIDIA GPU:"
  lspci | grep -i nvidia
  
  # Check for NVIDIA driver
  if ! command -v nvidia-smi &> /dev/null; then
    print_warning "NVIDIA drivers not installed or not in PATH"
    return 1
  fi
  
  # Check NVIDIA driver status
  print_info "NVIDIA driver information:"
  nvidia-smi -L
  
  # Check driver version
  print_info "NVIDIA driver version:"
  nvidia_version=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader)
  print_info "Current driver version: $nvidia_version"
  
  # Check GPU model
  gpu_model=$(nvidia-smi --query-gpu=name --format=csv,noheader)
  if [[ "$gpu_model" == *"RTX A5000"* ]]; then
    print_success "Confirmed NVIDIA $gpu_model GPU"
  else
    print_warning "This script is optimized for NVIDIA RTX A5000, but detected: $gpu_model"
    print_warning "Some optimizations may not be optimal for this GPU model"
  fi
  
  # Check PRIME setup in Optimus laptop
  if [ -f /usr/bin/prime-select ]; then
    prime_mode=$(prime-select query 2>/dev/null)
    print_info "PRIME profile: $prime_mode"
  fi
  
  # Check power mode
  if command -v nvidia-smi &> /dev/null; then
    power_mode=$(nvidia-smi --query-gpu=power.management --format=csv,noheader)
    print_info "Power management mode: $power_mode"
  fi
  
  return 0
}

# Function to install NVIDIA drivers
install_nvidia_drivers() {
  print_header "Installing NVIDIA Drivers"
  
  # Check if drivers are already installed
  if command -v nvidia-smi &> /dev/null; then
    current_version=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader)
    print_info "NVIDIA drivers are already installed (version $current_version)"
    
    read -p "Do you want to reinstall/update the NVIDIA drivers? [y/N] " -r
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
      return
    fi
  fi
  
  # Install RPM Fusion if not already done
  if ! rpm -q rpmfusion-nonfree-release > /dev/null; then
    install_rpmfusion
  fi
  
  # Check RHEL version for appropriate driver approach
  if [ -f /etc/redhat-release ]; then
    os_version=$(cat /etc/redhat-release)
    if [[ "$os_version" == *"Red Hat Enterprise Linux 9"* ]]; then
      print_info "Detected RHEL 9, using recommended installation method"
      
      # Install NVIDIA drivers via EPEL and RPM Fusion
      print_step "Installing NVIDIA drivers and dependencies..."
      sudo dnf update -y
      sudo dnf install -y gcc kernel-headers kernel-devel akmod-nvidia xorg-x11-drv-nvidia xorg-x11-drv-nvidia-libs
      sudo dnf install -y xorg-x11-drv-nvidia-cuda nvidia-settings
      
      # Add 32-bit support
      sudo dnf install -y xorg-x11-drv-nvidia-libs.i686
      
      # Update boot configuration for NVIDIA driver
      print_step "Updating boot configuration..."
      if ! grep -q "rd.driver.blacklist=nouveau" /etc/default/grub; then
        sudo sed -i 's/\(GRUB_CMDLINE_LINUX=".*\)"/\1 rd.driver.blacklist=nouveau nouveau.modeset=0"/' /etc/default/grub
        sudo grub2-mkconfig -o /boot/grub2/grub.cfg
      fi
      
      # Create modprobe blacklist file if it doesn't exist
      if [ ! -f /etc/modprobe.d/blacklist-nouveau.conf ]; then
        sudo tee /etc/modprobe.d/blacklist-nouveau.conf > /dev/null << EOF
blacklist nouveau
options nouveau modeset=0
EOF
      fi
      
      # Rebuild initramfs
      print_step "Rebuilding initramfs..."
      sudo dracut --force
      
      print_success "NVIDIA drivers installed successfully"
      print_warning "You must reboot for the changes to take effect"
      print_info "After rebooting, run this script again to optimize NVIDIA settings"
    else
      print_error "This script is optimized for RHEL 9. Your OS: $os_version"
      print_info "Please check NVIDIA's documentation for your OS version."
    fi
  else
    print_error "This script is optimized for RHEL-based systems."
    print_info "Please check NVIDIA's documentation for your OS."
  fi
}

# Function to optimize NVIDIA for ThinkPad
optimize_nvidia_for_thinkpad() {
  print_header "Optimizing NVIDIA Settings for ThinkPad P17"
  
  # Check if NVIDIA drivers are installed
  if ! command -v nvidia-settings &> /dev/null; then
    print_error "NVIDIA drivers are not installed. Install them first."
    return 1
  fi
  
  # Create nvidia-settings configuration file
  print_step "Creating NVIDIA settings configuration..."
  mkdir -p ~/.config/nvidia
  
  cat > ~/.config/nvidia/nvidia-settings-rc << EOF
# NVIDIA settings configuration for ThinkPad P17 with RTX A5000 Mobile
# Generated by ThinkPad P17 System Optimizer

# Power management settings
nvidia-settings -a "[gpu:0]/GPUPowerMizerMode=2" # Prefer optimal power

# Performance settings
nvidia-settings -a "[gpu:0]/GPUMemoryTransferRateOffset[2]=0"
nvidia-settings -a "[gpu:0]/GPUGraphicsClockOffset[2]=0"

# Fan control - ensure proper cooling
nvidia-settings -a "[gpu:0]/GPUFanControlState=1"
nvidia-settings -a "[fan:0]/GPUCurrentFanSpeed=60"

# Application profiles
nvidia-settings -a "IncludeImplicitMetaModes=1"
nvidia-settings -a "CurrentMetaMode=DP-0: nvidia-auto-select +0+0"
EOF
  
  # Setup PowerMizer for optimal power/performance
  if on_battery; then
    print_step "Configuring battery power settings..."
    nvidia-settings -a "[gpu:0]/GPUPowerMizerMode=2" # Power saving mode
  else
    print_step "Configuring AC power settings..."
    nvidia-settings -a "[gpu:0]/GPUPowerMizerMode=1" # Balanced mode
  fi
  
  # Enable PRIME Synchronization for tear-free rendering
  sudo tee /etc/X11/xorg.conf.d/nvidia-prime.conf > /dev/null << EOF
Section "OutputClass"
    Identifier "nvidia"
    MatchDriver "nvidia-drm"
    Driver "nvidia"
    Option "AllowEmptyInitialConfiguration"
    Option "PrimaryGPU" "yes"
    Option "SLI" "Auto"
    Option "BaseMosaic" "on"
    Option "AllowIndirectGLXProtocol" "off"
    Option "TripleBuffer" "on"
EndSection
EOF
  
  # Create X11 Xorg config for NVIDIA settings
  sudo tee /etc/X11/xorg.conf.d/10-nvidia.conf > /dev/null << EOF
Section "Device"
    Identifier "NVIDIA RTX A5000 Mobile"
    Driver "nvidia"
    Option "NoLogo" "1"
    Option "RegistryDwords" "EnableBrightnessControl=1"
    Option "TripleBuffer" "True"
    Option "Coolbits" "4"
EndSection

Section "Screen"
    Identifier "Screen0"
    Device "Device0"
    Option "metamodes" "nvidia-auto-select +0+0 {ForceCompositionPipeline=On, ForceFullCompositionPipeline=On}"
EndSection
EOF
  
  print_success "NVIDIA optimizations applied"
}

# Helper function to check if running on battery
on_battery() {
  if [ -d "/sys/class/power_supply" ]; then
    grep -q 0 /sys/class/power_supply/AC/online 2>/dev/null
    return $?
  fi
  return 1  # Default to "not on battery" if can't determine
}

# Helper function to check if running on AC power
on_ac() {
  if [ -d "/sys/class/power_supply" ]; then
    grep -q 1 /sys/class/power_supply/AC/online 2>/dev/null
    return $?
  fi
  return 0  # Default to "on AC" if can't determine
}

# Function to optimize system performance
optimize_system_performance() {
  print_header "Optimizing System Performance"
  
  # Install tuned if not already installed
  if ! command -v tuned-adm &> /dev/null; then
    print_step "Installing tuned service..."
    sudo dnf install -y tuned
  fi
  
  # Create custom tuned profile for ThinkPad P17
  print_step "Creating custom performance profile..."
  sudo mkdir -p /etc/tuned/thinkpad-p17
  
  sudo tee /etc/tuned/thinkpad-p17/tuned.conf > /dev/null << EOF
# Tuned configuration for ThinkPad P17 with NVIDIA RTX A5000
#
# This profile is designed to balance performance and power efficiency
# for the ThinkPad P17 mobile workstation

[main]
summary=Optimize for ThinkPad P17 mobile workstation
include=balanced

[cpu]
governor=performance
energy_perf_bias=performance
min_perf_pct=25

[gpu]
# NVIDIA-specific settings handled by nvidia-settings

[disk]
readahead=>4096

[sysctl]
vm.dirty_ratio = 10
vm.dirty_background_ratio = 5
vm.swappiness = 10
vm.vfs_cache_pressure = 50
vm.laptop_mode = 5
kernel.nmi_watchdog = 0

# Improve network performance
net.core.rmem_max = 16777216
net.core.wmem_max = 16777216
net.ipv4.tcp_rmem = 4096 87380 16777216
net.ipv4.tcp_wmem = 4096 65536 16777216
net.ipv4.tcp_congestion_control = bbr

[script]
script=${i:PROFILE_DIR}/script.sh
EOF
  
  # Create tuned script to handle power mode switching
  sudo tee /etc/tuned/thinkpad-p17/script.sh > /dev/null << EOF
#!/bin/sh

. /usr/lib/tuned/functions

start() {
    if on_ac_power; then
        # AC power settings
        echo 'balance_performance' > /sys/devices/system/cpu/cpufreq/policy*/energy_performance_preference
        echo 'performance' > /sys/devices/system/cpu/cpufreq/policy*/scaling_governor
        # GPU settings via nvidia-settings handled in separate function
    else
        # Battery settings
        echo 'balance_power' > /sys/devices/system/cpu/cpufreq/policy*/energy_performance_preference
        echo 'powersave' > /sys/devices/system/cpu/cpufreq/policy*/scaling_governor
        # GPU settings via nvidia-settings handled in separate function
    fi
    return 0
}

stop() {
    echo 'balance_performance' > /sys/devices/system/cpu/cpufreq/policy*/energy_performance_preference
    echo 'powersave' > /sys/devices/system/cpu/cpufreq/policy*/scaling_governor
    return 0
}

process \$1
EOF
  
  # Make script executable
  sudo chmod +x /etc/tuned/thinkpad-p17/script.sh
  
  # Apply the profile
  print_step "Applying ThinkPad P17 performance profile..."
  sudo tuned-adm profile thinkpad-p17
  
  # Configure thermald for better thermal management
  if ! command -v thermald &> /dev/null; then
    print_step "Installing thermald for thermal management..."
    sudo dnf install -y thermald
  fi
  
  print_step "Enabling and starting thermald service..."
  sudo systemctl enable --now thermald
  
  # Configure CPU frequency scaling
  if [ -d "/sys/devices/system/cpu/cpufreq" ]; then
    print_step "Configuring CPU frequency scaling..."
    for governor in /sys/devices/system/cpu/cpufreq/policy*/scaling_governor; do
      if on_battery; then
        echo 'powersave' | sudo tee "$governor"
      else
        echo 'performance' | sudo tee "$governor"
      fi
    done
  fi
  
  print_success "System performance optimizations applied"
}

# Function to configure multi-monitor setup
configure_multi_monitor() {
  print_header "Configuring Multi-Monitor Setup"
  
  # Check if we have arandr for GUI configuration
  if ! command -v arandr &> /dev/null; then
    print_step "Installing arandr for display management..."
    sudo dnf install -y arandr
  fi
  
  # Create a script to automatically set up common monitor configurations
  print_step "Creating multi-monitor configuration script..."
  mkdir -p ~/bin
  
  cat > ~/bin/setup-monitors.sh << EOF
#!/bin/bash
#
# Multi-Monitor Configuration for ThinkPad P17
# This script provides quick setup for common monitor configurations
#

# Detect connected monitors
connected_monitors=\$(xrandr | grep " connected" | cut -d ' ' -f1)
monitor_count=\$(echo "\$connected_monitors" | wc -l)

# Get internal display name (usually eDP-1 or eDP1)
internal_display=\$(xrandr | grep " connected" | grep -i edp | cut -d ' ' -f1 | head -n 1)
if [ -z "\$internal_display" ]; then
  internal_display="eDP-1"  # Default fallback
fi

# Function to list connected monitors
list_monitors() {
  echo "Connected monitors:"
  xrandr | grep " connected" | while read -r line; do
    display=\$(echo "\$line" | cut -d ' ' -f1)
    if [ "\$display" = "\$internal_display" ]; then
      echo "  \$display (internal laptop display)"
    else
      echo "  \$display (external monitor)"
    fi
  done
}

# Laptop only mode
laptop_only() {
  echo "Setting up laptop display only..."
  xrandr --output "\$internal_display" --auto
  for monitor in \$connected_monitors; do
    if [ "\$monitor" != "\$internal_display" ]; then
      xrandr --output "\$monitor" --off
    fi
  done
}

# External only mode (first external monitor)
external_only() {
  external=\$(echo "\$connected_monitors" | grep -v "\$internal_display" | head -n 1)
  if [ -n "\$external" ]; then
    echo "Setting up external monitor (\$external) only..."
    xrandr --output "\$external" --auto --primary
    xrandr --output "\$internal_display" --off
  else
    echo "No external monitor detected."
  fi
}

# Dual monitor mode (extend)
dual_extend() {
  external=\$(echo "\$connected_monitors" | grep -v "\$internal_display" | head -n 1)
  if [ -n "\$external" ]; then
    echo "Setting up extended desktop with primary external monitor..."
    xrandr --output "\$internal_display" --auto
    xrandr --output "\$external" --auto --primary --right-of "\$internal_display"
  else
    echo "No external monitor detected."
  fi
}

# Dual monitor mode (mirror)
dual_mirror() {
  external=\$(echo "\$connected_monitors" | grep -v "\$internal_display" | head -n 1)
  if [ -n "\$external" ]; then
    echo "Setting up mirrored displays..."
    xrandr --output "\$internal_display" --auto
    xrandr --output "\$external" --auto --same-as "\$internal_display"
  else
    echo "No external monitor detected."
  fi
}

# Triple monitor setup (if applicable)
triple_monitor() {
  # Get the external monitors (up to 2)
  external1=\$(echo "\$connected_monitors" | grep -v "\$internal_display" | head -n 1)
  external2=\$(echo "\$connected_monitors" | grep -v "\$internal_display" | tail -n 1)
  
  if [ "\$external1" = "\$external2" ]; then
    external2=""
  fi
  
  if [ -n "\$external1" ] && [ -n "\$external2" ]; then
    echo "Setting up triple monitor configuration..."
    xrandr --output "\$internal_display" --auto
    xrandr --output "\$external1" --auto --primary --right-of "\$internal_display"
    xrandr --output "\$external2" --auto --right-of "\$external1"
  else
    echo "Not enough monitors for triple setup."
    dual_extend
  fi
}

# Display usage menu
show_menu() {
  clear
  echo "==== ThinkPad P17 Monitor Configuration ===="
  echo
  list_monitors
  echo
  echo "Select configuration:"
  echo "1) Laptop display only"
  echo "2) External monitor only"
  echo "3) Dual monitor - extended desktop"
  echo "4) Dual monitor - mirrored"
  if [ "\$monitor_count" -gt 2 ]; then
    echo "5) Triple monitor setup"
  fi
  echo "q) Quit"
  echo
  read -p "Enter choice: " choice
  
  case "\$choice" in
    1) laptop_only ;;
    2) external_only ;;
    3) dual_extend ;;
    4) dual_mirror ;;
    5) 
      if [ "\$monitor_count" -gt 2 ]; then
        triple_monitor
      else
        echo "Not enough monitors connected."
      fi
      ;;
    q) exit 0 ;;
    *) echo "Invalid option." ;;
  esac
}

# Show menu if no arguments
if [ \$# -eq 0 ]; then
  show_menu
else
  case "\$1" in
    laptop) laptop_only ;;
    external) external_only ;;
    extend) dual_extend ;;
    mirror) dual_mirror ;;
    triple) triple_monitor ;;
    list) list_monitors ;;
    *) 
      echo "Usage: \$(basename \$0) [laptop|external|extend|mirror|triple|list]"
      echo "Run without arguments for interactive menu."
      ;;
  esac
fi

exit 0
EOF
  
  # Make the script executable
  chmod +x ~/bin/setup-monitors.sh
  
  # Create desktop entry for easy access
  mkdir -p ~/.local/share/applications
  cat > ~/.local/share/applications/monitor-setup.desktop << EOF
[Desktop Entry]
Name=Monitor Setup
Comment=Configure multiple monitors
Exec=$HOME/bin/setup-monitors.sh
Icon=preferences-desktop-display
Terminal=false
Type=Application
Categories=Utility;Settings;
EOF
  
  print_success "Multi-monitor configuration tools installed"
  print_info "You can run ~/bin/setup-monitors.sh to configure your monitors"
}

# Function to configure libvirt/KVM
configure_libvirt() {
  print_header "Configuring Libvirt/KVM"
  
  # Check if virtualization is enabled in BIOS
  if ! grep -q -E 'svm|vmx' /proc/cpuinfo; then
    print_error "Virtualization is not enabled in BIOS. Please enable it first."
    return 1
  fi
  
  print_step "Installing virtualization packages..."
  sudo dnf module install -y virt
  sudo dnf install -y virt-install virt-viewer libvirt-devel virt-top libguestfs-tools python3-libvirt
  
  # Enhanced GUI management
  print_step "Installing virt-manager GUI..."
  sudo dnf install -y virt-manager
  
  # Configure libvirt for user
  print_step "Configuring libvirt for current user..."
  sudo usermod -aG libvirt $(whoami)
  sudo usermod -aG kvm $(whoami)
  
  # Enable and start libvirtd service
  print_step "Enabling libvirt services..."
  sudo systemctl enable --now libvirtd
  sudo systemctl restart libvirtd
  
  # Configure default network if not active
  if ! sudo virsh net-info default &>/dev/null || ! sudo virsh net-info default | grep -q "Active.*yes"; then
    print_step "Configuring default network..."
    sudo virsh net-autostart default || true
    sudo virsh net-start default || true
  fi
  
  # Optimize QEMU settings for performance
  print_step "Optimizing QEMU for performance..."
  sudo mkdir -p /etc/libvirt/qemu.conf.d/
  
  sudo tee /etc/libvirt/qemu.conf.d/performance.conf > /dev/null << EOF
# QEMU performance optimizations for ThinkPad P17
nvram = ["/usr/share/OVMF/OVMF_CODE.fd:/usr/share/OVMF/OVMF_VARS.fd"]
user = "$(whoami)"
group = "kvm"
dynamic_ownership = 1

# CPU and memory allocation
max_processes = 0
max_files = 0

# I/O tuning
max_queues = 4
worker_threads = 4

# Memory settings
max_core = "unlimited"
EOF
  
  # Create optimal KVM configuration
  print_step "Creating optimal KVM configuration..."
  sudo tee /etc/modprobe.d/kvm-optimization.conf > /dev/null << EOF
# KVM optimization for ThinkPad P17 with Intel CPU
options kvm_intel nested=1
options kvm_intel emulate_invalid_guest_state=0
options kvm_intel enable_shadow_vmcs=1
options kvm_intel eptad=1
EOF
  
  # Update initramfs to apply KVM module settings
  print_step "Updating initramfs..."
  sudo dracut -f
  
  print_success "Libvirt/KVM configured and optimized"
  print_info "Log out and back in for group changes to take effect"
  
  # Test libvirt setup
  print_step "Testing libvirt setup..."
  virsh version || print_warning "Virsh not working properly - may need to log out and back in"
  virsh list --all
}

# Function to install RPM Fusion repositories
install_rpmfusion() {
  print_header "Installing RPM Fusion Repositories"
  
  # Check if RPM Fusion is already installed
  if rpm -q rpmfusion-free-release rpmfusion-nonfree-release > /dev/null 2>&1; then
    print_info "RPM Fusion repositories already installed"
    return 0
  fi
  
  # Install RPM Fusion for RHEL
  if [ -f /etc/redhat-release ]; then
    os_version=$(cat /etc/redhat-release)
    if [[ "$os_version" == *"Red Hat Enterprise Linux"* ]]; then
      rhel_version=$(cat /etc/redhat-release | grep -oP '(?<=release )[0-9]+')
      print_info "Detected RHEL $rhel_version, installing RPM Fusion repositories"
      
      # Install EPEL first
      if ! rpm -q epel-release > /dev/null 2>&1; then
        print_step "Installing EPEL repository..."
        sudo dnf install -y https://dl.fedoraproject.org/pub/epel/epel-release-latest-${rhel_version}.noarch.rpm
      fi
      
      # Install RPM Fusion
      print_step "Installing RPM Fusion repositories..."
      sudo dnf install -y \
        https://mirrors.rpmfusion.org/free/el/rpmfusion-free-release-${rhel_version}.noarch.rpm \
        https://mirrors.rpmfusion.org/nonfree/el/rpmfusion-nonfree-release-${rhel_version}.noarch.rpm
    fi
  else
    print_error "This script is optimized for RHEL. Your OS is not recognized as RHEL."
    return 1
  fi
  
  # Update repository metadata
  print_step "Updating repository metadata..."
  sudo dnf check-update
  
  print_success "RPM Fusion repositories installed"
}

# Function to remove and block KDE Connect
remove_kdeconnect() {
  print_header "Removing and Blocking KDE Connect"
  
  print_step "Checking for KDE Connect..."
  
  # Stop KDE Connect if running
  if pgrep -x "kdeconnectd" > /dev/null || pgrep -f "kdeconnect" > /dev/null; then
    print_info "KDE Connect is running. Stopping services..."
    kquitapp5 kdeconnectd 2>/dev/null || killall kdeconnectd 2>/dev/null
    sleep 2
  fi
  
  # Remove KDE Connect packages
  print_step "Removing KDE Connect packages..."
  if rpm -q kdeconnect > /dev/null 2>&1; then
    sudo dnf remove -y kdeconnect kdeconnectd plasma-kdeconnect kdeconnect-kde indicator-kdeconnect
  else
    print_info "KDE Connect packages not found"
  fi
  
  # Remove KDE Connect config and data
  print_step "Removing KDE Connect configuration and data..."
  rm -rf ~/.config/kdeconnect
  rm -rf ~/.local/share/kdeconnect
  
  # Block KDE Connect in dnf
  print_step "Creating dnf exclusion for KDE Connect..."
  if [ -f /etc/dnf/dnf.conf ]; then
    if ! grep -q "exclude=kdeconnect" /etc/dnf/dnf.conf; then
      sudo sh -c "echo 'exclude=kdeconnect kdeconnectd plasma-kdeconnect kdeconnect-kde indicator-kdeconnect' >> /etc/dnf/dnf.conf"
    else
      print_info "KDE Connect already excluded in dnf.conf"
    fi
  fi
  
  # Create blocklist file
  print_step "Creating systemd mask for KDE Connect..."
  sudo ln -sf /dev/null /etc/systemd/user/kdeconnectd.service
  
  # Block network ports typically used by KDE Connect using firewalld
  if command -v firewall-cmd &> /dev/null; then
    print_step "Blocking KDE Connect ports in firewall..."
    
    sudo firewall-cmd --permanent --direct --add-rule ipv4 filter INPUT 0 -p tcp --dport 1714:1764 -j DROP
    sudo firewall-cmd --permanent --direct --add-rule ipv4 filter INPUT 0 -p udp --dport 1714:1764 -j DROP
    sudo firewall-cmd --reload
  fi
  
  # Create systemd hook to prevent starting
  sudo mkdir -p /etc/systemd/system/kdeconnectd.service.d
  sudo tee /etc/systemd/system/kdeconnectd.service.d/disable.conf > /dev/null << EOF
[Unit]
ConditionPathExists=/dev/null/disable_kdeconnect
EOF
  
  print_success "KDE Connect removed and blocked"
}

# Function to update system
update_system() {
  print_header "Updating System Packages"
  
  print_step "Checking for updates..."
  sudo dnf check-update || true
  
  read -p "Do you want to update all packages? [y/N] " -r
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    print_step "Updating all packages..."
    sudo dnf upgrade -y
    print_success "System packages updated"
  else
    print_info "System update skipped"
  fi
  
  # Check for firmware updates
  if command -v fwupdmgr &> /dev/null; then
    print_step "Checking for firmware updates..."
    sudo fwupdmgr refresh
    sudo fwupdmgr get-updates || true
    
    read -p "Do you want to install firmware updates if available? [y/N] " -r
    if [[ $REPLY =~ ^[Yy]$ ]]; then
      sudo fwupdmgr update
    else
      print_info "Firmware update skipped"
    fi
  else
    print_warning "fwupd not installed. Skipping firmware check."
  fi
}

# Function to display system information
display_system_info() {
  print_header "System Information"
  
  echo -e "${CYAN}Laptop Model:${NC} $(sudo dmidecode -s system-product-name)"
  echo -e "${CYAN}System Serial:${NC} $(sudo dmidecode -s system-serial-number)"
  echo -e "${CYAN}BIOS Version:${NC} $(sudo dmidecode -s bios-version)"
  echo -e "${CYAN}BIOS Date:${NC} $(sudo dmidecode -s bios-release-date)"
  echo -e "${CYAN}CPU:${NC} $(grep "model name" /proc/cpuinfo | head -1 | cut -d ':' -f 2 | sed 's/^[ \t]*//')"
  echo -e "${CYAN}Memory:${NC} $(free -h | grep Mem | awk '{print $2}')"
  echo -e "${CYAN}Kernel:${NC} $(uname -r)"
  echo -e "${CYAN}OS:${NC} $(cat /etc/redhat-release)"
  
  if lspci | grep -i nvidia > /dev/null; then
    echo -e "${CYAN}GPU:${NC} $(lspci | grep -i nvidia | head -1 | cut -d ':' -f 3)"
    if command -v nvidia-smi &> /dev/null; then
      echo -e "${CYAN}NVIDIA Driver:${NC} $(nvidia-smi --query-gpu=driver_version --format=csv,noheader)"
    fi
  fi
  
  if [ -d "/sys/class/power_supply/BAT0" ]; then
    capacity=$(cat /sys/class/power_supply/BAT0/capacity)
    status=$(cat /sys/class/power_supply/BAT0/status)
    echo -e "${CYAN}Battery:${NC} $capacity% ($status)"
  fi
  
  echo -e "${CYAN}Desktop Environment:${NC} $(get_desktop_session)"
}

# Function to prompt for reboot
prompt_reboot() {
  print_header "System Reboot Required"
  
  print_warning "Many of the changes require a system reboot to take full effect."
  read -p "Do you want to reboot now? [y/N] " -r
  echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    print_info "Rebooting system in 5 seconds..."
    for i in {5..1}; do
      echo -n "$i... "
      sleep 1
    done
    echo "Rebooting!"
    sudo reboot
  else
    print_info "Please reboot your system later for all changes to take effect"
  fi
}

# Main function that runs the script
main() {
  clear
  print_header "ThinkPad P17 System Optimizer"
  print_info "This script will optimize your ThinkPad P17 system with NVIDIA RTX A5000"
  
  # Check if running as root
  check_sudo
  
  # Display system info
  display_system_info
  
  # Menu for optimization options
  echo
  echo "Select optimization tasks to perform:"
  echo "1) Display system information only"
  echo "2) Update system packages"
  echo "3) Install RPM Fusion repositories"
  echo "4) Optimize KDE Plasma for ThinkPad P17"
  echo "5) Reset KDE Plasma configuration (fix issues)"
  echo "6) Install & optimize NVIDIA drivers"
  echo "7) Configure multi-monitor setup"
  echo "8) Optimize system performance"
  echo "9) Configure Libvirt/KVM"
  echo "10) Remove and block KDE Connect"
  echo "11) Run all optimizations"
  echo "q) Quit"
  echo
  read -p "Enter your choice: " choice
  
  case $choice in
    1)
      display_system_info
      ;;
    2)
      update_system
      ;;
    3)
      install_rpmfusion
      ;;
    4)
      optimize_kde_for_thinkpad
      ;;
    5)
      backup_kde_config
      stop_kde_services
      clean_kde_config
      clean_cache
      clean_autostart
      print_info "KDE configuration has been reset. Please log out and back in."
      ;;
    6)
      install_rpmfusion
      install_nvidia_drivers
      optimize_nvidia_for_thinkpad
      ;;
    7)
      configure_multi_monitor
      ;;
    8)
      optimize_system_performance
      ;;
    9)
      configure_libvirt
      ;;
    10)
      remove_kdeconnect
      ;;
    11)
      update_system
      install_rpmfusion
      install_nvidia_drivers
      optimize_kde_for_thinkpad
      optimize_nvidia_for_thinkpad
      optimize_system_performance
      configure_multi_monitor
      configure_libvirt
      remove_kdeconnect
      prompt_reboot
      ;;
    q|Q)
      print_info "Exiting system optimizer"
      exit 0
      ;;
    *)
      print_error "Invalid option"
      exit 1
      ;;
  esac
  
  # Prompt for reboot if significant changes were made
  if [[ "$choice" =~ ^(4|5|6|8|9|11)$ ]]; then
    prompt_reboot
  fi
}

# Execute main function
main
