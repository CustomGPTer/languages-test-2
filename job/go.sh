#!/bin/bash
IFS=- read what a b <<< "$1"
mkdir -p out; case $what in far*) python3 job/far.py $a; exit;; *) bash job/cams.sh;; esac
case $what in
  run) bash job/boot.sh $a google_apis && bash job/run.sh;;
  pair) bash job/boot2.sh $a $b && bash job/pair.sh;;
  more) sudo apt-get update -q > out/apt1.log 2>&1; sudo apt-get install -y -q samba age > out/apt2.log 2>&1; sudo mkdir -p /srv/clips; sudo chmod 777 /srv/clips; sudo useradd -M cam 2>/dev/null; printf 'naspass1\nnaspass1\n' | sudo smbpasswd -s -a cam; printf '\n[clips]\npath = /srv/clips\nwritable = yes\nvalid users = cam\n' | sudo tee -a /etc/samba/smb.conf >/dev/null; sudo systemctl restart smbd; sudo ss -ltnp | grep 445
    bash job/boot.sh $a google_apis && { export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools; cd job; export OUT=../out; mkdir -p $OUT/shots; bash more.sh; };;
esac
