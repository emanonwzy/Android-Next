#!/usr/bin/env bash
#
# Cloud Agent install script for the Android-Next component library.
#
# This project is built with an old toolchain (Gradle 4.6 + Android Gradle
# Plugin 3.1.3, compileSdk 27, buildTools 27.0.3). Those versions require a
# JDK 8 runtime and the Android SDK, neither of which is present on the base
# image, so this script provisions both under $HOME and points the Gradle
# build at them. It is idempotent: existing installs are detected and reused.
set -euo pipefail

TOOLCHAINS="$HOME/toolchains"
ANDROID_SDK_ROOT="$HOME/android-sdk"
CMDLINE_TOOLS_URL="https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip"
JDK8_URL="https://api.adoptium.net/v3/binary/latest/8/ga/linux/x64/jdk/hotspot/normal/eclipse?project=jdk"

# 1. JDK 8 -- required by Gradle 4.6 / Android Gradle Plugin 3.1.3.
mkdir -p "$TOOLCHAINS"
JAVA8_HOME="$(ls -d "$TOOLCHAINS"/jdk8u* 2>/dev/null | head -n1 || true)"
if [ -z "$JAVA8_HOME" ] || [ ! -x "$JAVA8_HOME/bin/java" ]; then
  echo "==> Installing Temurin JDK 8..."
  curl -fsSL -o /tmp/jdk8.tar.gz "$JDK8_URL"
  tar -xzf /tmp/jdk8.tar.gz -C "$TOOLCHAINS"
  rm -f /tmp/jdk8.tar.gz
  JAVA8_HOME="$(ls -d "$TOOLCHAINS"/jdk8u* | head -n1)"
fi
echo "==> JDK 8: $JAVA8_HOME"

# 2. Android SDK command-line tools (sdkmanager itself needs JDK 11+, so it is
#    run with the base image's system Java below).
export ANDROID_SDK_ROOT
export ANDROID_HOME="$ANDROID_SDK_ROOT"
SDKMGR="$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/sdkmanager"
if [ ! -x "$SDKMGR" ]; then
  echo "==> Installing Android command-line tools..."
  mkdir -p "$ANDROID_SDK_ROOT/cmdline-tools"
  curl -fsSL -o /tmp/cmdtools.zip "$CMDLINE_TOOLS_URL"
  rm -rf "$ANDROID_SDK_ROOT/cmdline-tools/_tmp" "$ANDROID_SDK_ROOT/cmdline-tools/latest"
  unzip -q /tmp/cmdtools.zip -d "$ANDROID_SDK_ROOT/cmdline-tools/_tmp"
  mv "$ANDROID_SDK_ROOT/cmdline-tools/_tmp/cmdline-tools" "$ANDROID_SDK_ROOT/cmdline-tools/latest"
  rmdir "$ANDROID_SDK_ROOT/cmdline-tools/_tmp"
  rm -f /tmp/cmdtools.zip
fi

# sdkmanager ships as Java 11+ bytecode, so locate the newest system OpenJDK
# rather than relying on PATH (which may point at the JDK 8 installed above).
SYS_JAVA_HOME="$(ls -d /usr/lib/jvm/java-*-openjdk-* 2>/dev/null | sort -V | tail -n1)"
if [ -z "$SYS_JAVA_HOME" ] && [ -d /usr/lib/jvm/default-java ]; then
  SYS_JAVA_HOME="/usr/lib/jvm/default-java"
fi
echo "==> System Java for sdkmanager: $SYS_JAVA_HOME"

# 3. SDK packages this project targets: compileSdk 27 and buildTools 27.0.3.
echo "==> Installing/verifying Android SDK packages..."
yes | JAVA_HOME="$SYS_JAVA_HOME" "$SDKMGR" --licenses >/dev/null 2>&1 || true
JAVA_HOME="$SYS_JAVA_HOME" "$SDKMGR" "platform-tools" "platforms;android-27" "build-tools;27.0.3"

# 4. Make the Gradle build use JDK 8 automatically. Gradle 4.6's launcher does
#    not run under modern JDKs, so JAVA_HOME must point at JDK 8 (the
#    org.gradle.java.home property alone only affects the build daemon, not the
#    launcher). Persist the toolchain env for future shells via a profile snippet
#    sourced from ~/.bashrc and ~/.profile.
mkdir -p "$HOME/.gradle"
GRADLE_PROPS="$HOME/.gradle/gradle.properties"
touch "$GRADLE_PROPS"
if grep -q "^org.gradle.java.home=" "$GRADLE_PROPS"; then
  sed -i "s#^org.gradle.java.home=.*#org.gradle.java.home=$JAVA8_HOME#" "$GRADLE_PROPS"
else
  echo "org.gradle.java.home=$JAVA8_HOME" >> "$GRADLE_PROPS"
fi

ENV_SNIPPET="$HOME/.android-next-env.sh"
cat > "$ENV_SNIPPET" <<EOF
# Toolchain for the Android-Next project (managed by .cursor/setup.sh).
export JAVA_HOME="$JAVA8_HOME"
export ANDROID_SDK_ROOT="$ANDROID_SDK_ROOT"
export ANDROID_HOME="$ANDROID_SDK_ROOT"
export PATH="\$JAVA_HOME/bin:\$ANDROID_SDK_ROOT/platform-tools:\$PATH"
EOF

for rc in "$HOME/.bashrc" "$HOME/.profile"; do
  touch "$rc"
  if ! grep -q "android-next-env.sh" "$rc"; then
    printf '\n[ -f "%s" ] && . "%s"\n' "$ENV_SNIPPET" "$ENV_SNIPPET" >> "$rc"
  fi
done

# 5. Point Gradle at the Android SDK (local.properties is git-ignored).
echo "sdk.dir=$ANDROID_SDK_ROOT" > local.properties

# 6. Warm the Gradle distribution + dependency caches and validate the build.
#    Use JDK 8 explicitly here so this step works regardless of the caller's env.
echo "==> Warming Gradle caches (assembleDebug)..."
JAVA_HOME="$JAVA8_HOME" PATH="$JAVA8_HOME/bin:$PATH" ./gradlew --no-daemon assembleDebug

echo "==> Environment ready. Open a new shell (or 'source $ENV_SNIPPET') to pick up JAVA_HOME."
