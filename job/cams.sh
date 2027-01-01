#!/bin/bash
# Starts the pretend cameras on the test machine.
mkdir -p out /tmp/cams; sudo apt-get install -y -q ffmpeg > out/apt.log 2>&1; cp job/camsim.py /tmp/cams; cd /tmp/cams
curl -sL -o go2rtc https://github.com/AlexxIT/go2rtc/releases/latest/download/go2rtc_linux_amd64; chmod +x go2rtc
F=/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf
ffmpeg -v error -y -f lavfi -i testsrc2=size=1280x720:rate=15 -f lavfi -i "sine=frequency=440:sample_rate=8000" -t 20 -c:v libx264 -preset veryfast -g 30 -bf 0 -pix_fmt yuv420p -c:a pcm_alaw -ac 1 v1.mov
ffmpeg -v error -y -f lavfi -i "testsrc2=size=640x360:rate=10,hue=h=120" -f lavfi -i "sine=frequency=330:sample_rate=8000" -t 20 -c:v libx264 -preset veryfast -g 20 -bf 0 -pix_fmt yuv420p -c:a pcm_alaw -ac 1 v2.mov
ffmpeg -v error -y -f lavfi -i mandelbrot=size=960x540:rate=10 -t 10 -c:v libx265 -preset ultrafast -x265-params log-level=none:keyint=20:bframes=0 -pix_fmt yuv420p -an v3.mov
cp $GITHUB_WORKSPACE/job/yard*.mov .
cat > sim.yaml <<'Y'
api: {listen: ":1984"}
rtsp: {listen: ":8554", username: admin, password: secret1, default_query: "video&audio"}
webrtc: {listen: ""}
streams:
  front: "exec:ffmpeg -v error -re -stream_loop -1 -i /tmp/cams/v1.mov -c copy -rtsp_transport tcp -f rtsp {output}"
  front_sub: "exec:ffmpeg -v error -re -stream_loop -1 -i /tmp/cams/v2.mov -c copy -rtsp_transport tcp -f rtsp {output}"
  h265: "exec:ffmpeg -v error -re -stream_loop -1 -i /tmp/cams/v3.mov -c copy -rtsp_transport tcp -f rtsp {output}"
  yard: "exec:ffmpeg -v error -re -stream_loop -1 -i /tmp/cams/yard.mov -c copy -rtsp_transport tcp -f rtsp {output}"
  yard_sub: "exec:ffmpeg -v error -re -stream_loop -1 -i /tmp/cams/yard_sub.mov -c copy -rtsp_transport tcp -f rtsp {output}"
  mjpeg: "exec:ffmpeg -v error -re -stream_loop -1 -i /tmp/cams/v2.mov -an -c:v mjpeg -q:v 6 -f mjpeg -#killsignal=2"
Y
nohup ./go2rtc -c sim.yaml > sim.log 2>&1 &
sudo nohup python3 camsim.py 0.0.0.0 > camsim.log 2>&1 &
(cd $GITHUB_WORKSPACE; chmod +x job/pretend; NC_SERVE=10.0.2.2 nohup job/pretend -test.run 'TestEufy$' -test.timeout 0 -test.v > out/pretend.log 2>&1 &)
sleep 20; grep -a . $GITHUB_WORKSPACE/out/pretend.log | tail -3; cat camsim.log; curl -s -o /dev/null -w "camera site %{http_code}\n" http://127.0.0.1:1984/api/streams; ls -la
