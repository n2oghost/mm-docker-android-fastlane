FROM eclipse-temurin:21-jdk-noble

ARG TARGETARCH

LABEL maintainer="n2oghost <w0lfw1ng911@gmail.com>"

ENV JAVA_HOME=/opt/java/openjdk
ENV JBR_HOME=/opt/jbr
ENV GRADLE_OPTS="-Dorg.gradle.java.installations.paths=${JBR_HOME}"
ENV ANDROID_SDK_URL=https://dl.google.com/android/repository/commandlinetools-linux-14742923_latest.zip \
    ANDROID_API_LEVEL=android-37.0 \
    ANDROID_BUILD_TOOLS_VERSION=37.0.0 \
    ANDROID_HOME=/usr/local/android-sdk-linux \
    ANDROID_SDK_ROOT=/usr/local/android-sdk-linux \
    ANDROID_NDK_VERSION=28.2.13676358 \
    ANDROID_VERSION=37.0
ENV PATH=${JAVA_HOME}/bin:${PATH}:${ANDROID_HOME}/platform-tools:${ANDROID_HOME}/cmdline-tools/latest/bin:${ANDROID_HOME}/build-tools/${ANDROID_BUILD_TOOLS_VERSION}

RUN if [ "$TARGETARCH" = "arm64" ]; then \
        dpkg --add-architecture amd64 && \
        sed -i 's/^Types: deb$/Types: deb\nArchitectures: arm64/' /etc/apt/sources.list.d/ubuntu.sources 2>/dev/null || true && \
        printf 'Types: deb\nURIs: http://archive.ubuntu.com/ubuntu\nSuites: noble noble-updates noble-backports noble-security\nComponents: main universe restricted multiverse\nArchitectures: amd64\n' \
            > /etc/apt/sources.list.d/amd64.sources; \
    fi && \
    apt-get update && \
    apt-get install --no-install-recommends -y build-essential curl git ruby-full unzip && \
    if [ "$TARGETARCH" = "arm64" ]; then apt-get install --no-install-recommends -y libc6:amd64 libgcc-s1:amd64; fi && \
# Install JetBrains Runtime 21 (required by Android Gradle toolchain vendor=JETBRAINS)
    JBR_ARCH=$([ "$TARGETARCH" = "arm64" ] && echo "linuxarm64" || echo "linux64") && \
    mkdir -p "$JBR_HOME" && \
    curl -fsSL "https://api.sdkman.io/2/broker/download/java/21.0.11-jbr/${JBR_ARCH}" -o /tmp/jbr.tar.gz && \
    tar -xzf /tmp/jbr.tar.gz -C "$JBR_HOME" --strip-components=1 && \
    rm /tmp/jbr.tar.gz && \
    mkdir -p "$ANDROID_HOME/cmdline-tools" /root/.android && \
    printf '%s\n' \
    'export JAVA_HOME="${JAVA_HOME:-/opt/java/openjdk}"' \
    'export ANDROID_HOME="${ANDROID_HOME:-/usr/local/android-sdk-linux}"' \
    'export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-$ANDROID_HOME}"' \
    'export ANDROID_BUILD_TOOLS_VERSION="${ANDROID_BUILD_TOOLS_VERSION:-37.0.0}"' \
    'export PATH="$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/build-tools/$ANDROID_BUILD_TOOLS_VERSION:$PATH"' \
    > /etc/profile.d/android-sdk-java.sh && \
    cd "$ANDROID_HOME" && \
    curl -fsSL -o sdk.zip "$ANDROID_SDK_URL" && \
    unzip -q sdk.zip -d "$ANDROID_HOME/cmdline-tools" && \
    mv "$ANDROID_HOME/cmdline-tools/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest" && \
    rm sdk.zip && \
# Download Android SDK
    yes | sdkmanager --licenses --sdk_root=$ANDROID_HOME && \
    sdkmanager --sdk_root=$ANDROID_HOME "build-tools;${ANDROID_BUILD_TOOLS_VERSION}" \
    "platforms;android-${ANDROID_VERSION}" \
    "platform-tools" \
    "ndk;${ANDROID_NDK_VERSION}" && \
# Install Fastlane
    gem install rake fastlane bundler --no-document && \
# Clean up
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/* && \
    apt-get autoremove -y && \
    apt-get clean
