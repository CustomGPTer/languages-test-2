#!/bin/bash
set -x; mkdir -p out; ls $ANDROID_HOME/ndk; N=$(ls -d $ANDROID_HOME/ndk/29* 2>/dev/null | tail -1)
[ -z "$N" ] && { yes | $ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager "ndk;29.0.14206865" > /dev/null; N=$(ls -d $ANDROID_HOME/ndk/29* | tail -1); }
export ANDROID_NDK_HOME=$N; cat $N/source.properties; cmake --version | head -1
time bash job/native/build-arm64.sh > out/build.txt 2>&1; echo "exit $?" >> out/build.txt; tail -15 out/build.txt
cp job/app/src/main/jniLibs/arm64-v8a/libtorrent4j.so out/ 2>/dev/null; ls -la out; mkdir -p out/shots
