Media Codecs for Windhawk
=========================

The H.264 (AVC) video and AAC sound decoders of FFmpeg 7.1.2, unmodified, built
for Aegis. Windhawk uses them from the next time it starts.

FFmpeg is licensed under the GNU Lesser General Public License, version 2.1 or
later (COPYING.LGPLv2.1.txt). Its source: https://ffmpeg.org/releases/ffmpeg-7.1.2.tar.xz
How it was built: tools/windhawk/codecs/build.sh in Aegis's source. You may
replace codecs.so with your own build of it.

H.264 and AAC are covered by patents in some countries. That licence is about
FFmpeg's code and gives no rights to those patents.
