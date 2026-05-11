# Development Environment Setup

Complete setup guide for the BT Switch project on a fresh Linux machine (Debian/Ubuntu based).
Covers Python server, Flutter SDK, Android SDK, Android Studio, and Dart.

---

## 1. Python Server

```bash
# Install pip — Python's package manager, needed to install Python libraries
sudo apt install python3-pip

# Install the gRPC runtime, code generation tools, and zeroconf (mDNS discovery).
# --break-system-packages is required on newer Debian/Ubuntu that protect
# the system Python installation by default.
pip install grpcio grpcio-tools zeroconf --break-system-packages

# Give your user ownership of the server script so you can run it without sudo.
# ${USER} expands to your current username.
sudo chown ${USER}:${USER} server1.py

# Run the server. It generates its own proto stubs on first run,
# then starts advertising via UDP beacon and listening for gRPC connections.
python3 ./server1.py
```

---

## 2. Android SDK environment variable

```bash
# Set ANDROID_SDK_ROOT to point at where you will install the Android SDK.
# Appending to ~/.bashrc makes this permanent across terminal sessions.
echo 'export ANDROID_SDK_ROOT="$HOME/android_sdk"' >> ~/.bashrc

# Reload ~/.bashrc so the variable is available in the current session
# without having to open a new terminal.
source ~/.bashrc
```

---

## 3. System packages

```bash
# Refresh package lists and apply all available upgrades first.
sudo apt update && sudo apt upgrade -y

# Install all required build tools and libraries in one shot.
sudo apt install \
    git \
    curl \
    unzip \
    wget \
    xz-utils \
    mesa-utils \
    libglu1-mesa \
    libx11-xcb1 \
    libxkbcommon0 \
    lib32stdc++6 \
    clang \
    cmake \
    ninja-build \
    pkg-config \
    libgtk-3-dev \
    liblzma-dev \
    libstdc++6 \
    lib32stdc++6 \
    openjdk-17-jdk \
    protobuf-compiler \
    flatpak \
    -y


# git                version control — needed to clone Flutter SDK
# curl               HTTP client used by various install scripts
# unzip              needed to extract Android SDK zip archives
# wget               downloads files from the internet (SDK, tools)
# xz-utils           xz/tar extraction — Flutter SDK uses .tar.xz
# mesa-utils         OpenGL utilities — needed for Android emulator GPU
# libglu1-mesa       OpenGL utility library — emulator dependency
# libx11-xcb1        X11/XCB bridge — required by Android Studio
# libxkbcommon0      keyboard handling library — Android Studio dependency
# lib32stdc++6       32-bit C++ standard library — required by Android build tools
# clang              C/C++ compiler — Flutter's Linux desktop target needs it
# cmake              build system — Flutter Linux plugins use CMake
# ninja-build        fast build tool — Flutter uses Ninja as its build backend
# pkg-config         helps CMake find installed libraries
# libgtk-3-dev       GTK3 development headers — Flutter Linux desktop dependency
# liblzma-dev        LZMA compression dev headers — Flutter build dependency
# libstdc++6         64-bit C++ standard library runtime
# lib32stdc++6       32-bit C++ standard library runtime (duplicated for clarity)
# openjdk-17-jdk     Java 17 — required by Android Gradle build system
# protobuf-compiler  protoc binary — compiles .proto files into Dart/Python stubs
# flatpak            universal package manager — used to install Android Studio
# -y                 auto-confirm all prompts
```

---

## 4. Flatpak (for Android Studio)

```bash
# Add the Flathub repository — the main source of Flatpak applications.
# --if-not-exists prevents an error if the remote is already registered.
sudo flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

# Verify Flathub was added successfully.
flatpak remotes
```

---

## 5. Flutter SDK

```bash
# Move to home directory as the base for the Flutter installation.
cd ~

# Clone the Flutter SDK from the official Google repository.
# -b stable pins to the stable release channel (recommended for production).
git clone https://github.com/flutter/flutter.git -b stable

# Add Flutter's bin directory to PATH permanently.
# This makes the 'flutter' and 'dart' commands available globally.
echo 'export PATH="$HOME/flutter/bin:$PATH"' >> ~/.bashrc

# Reload ~/.bashrc to activate the new PATH in the current session.
source ~/.bashrc

# Verify Flutter is installed and check the version.
# This also triggers the first-run download of the Dart SDK.
flutter --version
```

---

## 6. Android SDK (command-line tools)

```bash
# Create the Android SDK directory defined in step 2.
cd ~
mkdir -p "$ANDROID_SDK_ROOT"
cd "$ANDROID_SDK_ROOT"

# Download the Android command-line tools package from Google.
# This is the minimal toolset needed to install SDK components without Android Studio.
wget https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip

# Extract the zip. The archive contains a folder called 'cmdline-tools'.
unzip commandlinetools-linux-11076708_latest.zip -d cmdline-tools

# The extracted folder is named 'cmdline-tools' inside 'cmdline-tools/'.
# sdkmanager requires the inner folder to be named 'latest' to work correctly.
mv cmdline-tools/cmdline-tools cmdline-tools/latest

# Remove the zip — no longer needed.
rm commandlinetools-linux-11076708_latest.zip

# Set ANDROID_HOME as an alias for ANDROID_SDK_ROOT.
# Many tools (Gradle, Flutter) check ANDROID_HOME specifically.
echo 'export ANDROID_HOME="$ANDROID_SDK_ROOT"' >> ~/.bashrc

# Add sdkmanager and adb (platform-tools) to PATH.
# cmdline-tools/latest/bin — contains sdkmanager, avdmanager
# platform-tools           — contains adb, fastboot
echo 'export PATH="$PATH:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools"' >> ~/.bashrc

# Reload to activate the new PATH entries.
source ~/.bashrc

# Confirm Java 17 is installed and active — Gradle requires it.
java --version
```

---

## 7. Android SDK components

```bash
# Install the Android platform for API level 36 (Android 16).
# This provides the android.jar used to compile Android apps.
"$ANDROID_SDK_ROOT"/cmdline-tools/latest/bin/sdkmanager "platforms;android-36" --sdk_root="$ANDROID_SDK_ROOT"

# Install the build tools for API 36 — contains aapt2, dx, zipalign, apksigner.
"$ANDROID_SDK_ROOT"/cmdline-tools/latest/bin/sdkmanager "build-tools;36.0.0" --sdk_root="$ANDROID_SDK_ROOT"

# Install platform-tools — provides adb for device communication.
"$ANDROID_SDK_ROOT"/cmdline-tools/latest/bin/sdkmanager "platform-tools" --sdk_root="$ANDROID_SDK_ROOT"

# Tell Flutter where the Android SDK lives.
flutter config --android-sdk "$ANDROID_HOME"

# Accept all Android SDK licenses. Required before Flutter can build Android apps.
# Type 'y' and press Enter for each prompt.
flutter doctor --android-licenses
```

---

## 8. Chrome (for Flutter web target)

```bash
# Set the CHROME_EXECUTABLE env var so Flutter can find Chrome for web builds/testing.
echo 'export CHROME_EXECUTABLE=/usr/bin/chromium-browser' >> ~/.bashrc
source ~/.bashrc

# Install Chromium — the open-source base of Chrome.
sudo apt install chromium-browser -y

# Run Flutter's self-check. All items relevant to Android should now be green.
# Any remaining warnings about other targets (web, Linux) can be addressed separately.
flutter doctor
```

---

## 9. Android Studio

```bash
# Install Android Studio from Flathub via Flatpak.
# This is the recommended install method on Linux without a dedicated package manager.
sudo flatpak install flathub com.google.AndroidStudio -y

# Launch Android Studio.
# On first launch it will download additional SDK components and set up emulators.
flatpak run com.google.AndroidStudio

# click "next" to start download sdk, and close the Adroid Studio for now.
```

---

## 10. Dart SDK (standalone)

> **Note:** Flutter already includes its own Dart SDK at `~/flutter/bin/cache/dart-sdk`.
> Install the standalone Dart SDK only if you need `dart` available system-wide
> outside of the Flutter toolchain.

```bash
# Install HTTPS transport support for apt — required to add Google's apt repo.
sudo apt-get update && sudo apt-get install apt-transport-https

# Download Google's Linux signing key and store it in the trusted keyring.
# This authenticates packages from Google's apt repository.
wget -qO- https://dl-ssl.google.com/linux/linux_signing_key.pub \
  | sudo gpg --dearmor -o /usr/share/keyrings/dart.gpg

# Add the Dart stable apt repository, signed by the key above.
echo 'deb [signed-by=/usr/share/keyrings/dart.gpg arch=amd64] https://storage.googleapis.com/download.dartlang.org/linux/debian stable main' \
  | sudo tee /etc/apt/sources.list.d/dart_stable.list

# Refresh apt and install Dart.
sudo apt-get update && sudo apt-get install dart
```

After installing, point your IDE or PATH at Flutter's bundled Dart SDK to keep versions in sync:

```bash
# Add Flutter's bundled Dart SDK to PATH.
# This ensures 'dart' resolves to the same version Flutter uses.
echo 'export PATH="$PATH:$HOME/flutter/bin/cache/dart-sdk/bin"' >> ~/.bashrc
source ~/.bashrc

# Verify
dart --version
```

---

## 11. Verify everything

```bash
flutter doctor -v

![](IMG1.png)
```

Expected green checkmarks:
- Flutter SDK
- Android toolchain (SDK, build-tools, licenses)
- Android Studio (if launched at least once)
- Connected device (plug in phone with USB debugging enabled)

---

## 12. Generate Flutter proto stubs and run the app

```bash
cd flutter_app/

# Generates Dart gRPC stubs from switch.proto and runs flutter pub get.
bash setup.sh

# Build and deploy to connected Android device.
flutter run

# choose option with Browser for the browser app to get build.

# Run the python server from step 1.
```
