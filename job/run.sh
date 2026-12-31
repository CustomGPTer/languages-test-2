#!/bin/bash
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
mkdir -p out; timeout 2400 python3 -I job/walk.py 2>&1 | tee out/walk.txt; true
