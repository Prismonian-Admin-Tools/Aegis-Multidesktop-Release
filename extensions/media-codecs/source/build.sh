#!/bin/sh
# Builds the "Media Codecs" add-on for Windhawk: FFmpeg's H.264 and AAC decoders
# and nothing else, as a module (endpoint/lib/module.c) in an .aip package.
# Aegis's images do not have it: these formats are patented in some countries.
#   WORK holds ffmpeg-7.1.2, unpacked (ffmpeg.org/releases/ffmpeg-7.1.2.tar.xz);
#   Windhawk knows this version's libavcodec (61). Needs clang, nasm and make.
#   usage: tools/windhawk/codecs/build.sh WORK OUTPUT.aip
set -eu
here=$(cd "$(dirname "$0")" && pwd)
R=$(cd "$here/../../.." && pwd)
work=$(cd "$1" && pwd)
out=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
version=7.1.2
mkdir -p "$work"/obj
cd "$work"/obj

# clang for Aegis: configured as for Linux, compiled with Aegis's headers.
cat > ../cc.sh <<EOF
#!/bin/sh
exec clang --target=x86_64-unknown-linux-gnu "\$@" -U__linux__ -U__linux -Ulinux -U__gnu_linux__ -D__aegis__ \\
    -fno-stack-protector -w -nostdinc -isystem $R/endpoint/lib/include/compat -isystem $R/third_party/musl-math/include \\
    -isystem $(clang -print-resource-dir)/include -isystem $R/endpoint/lib/include -idirafter $R/kernel/head
EOF
chmod +x ../cc.sh
if [ ! -f config.h ]; then
    ../ffmpeg-$version/configure --cc=clang --disable-everything --disable-autodetect --disable-programs --disable-doc \
        --disable-network --disable-avformat --disable-avdevice --disable-avfilter --disable-swscale \
        --disable-swresample --disable-postproc --disable-iconv --enable-pic --disable-debug \
        --enable-decoder=h264,aac,aac_latm --enable-parser=h264,aac,aac_latm --disable-static --enable-shared > ../configure.log
    # What configure found on Linux and Aegis has not.
    sed -i -E 's/^#define (HAVE_(SYSCTL|SYSCTLBYNAME|PRCTL|LINUX_[A-Z_0-9]+|GETAUXVAL|SCHED_GETAFFINITY|GMTIME_R|LOCALTIME_R|MMAP|DIRENT_H|MALLOC_H|PTHREAD_CANCEL|SEM_TIMEDWAIT|TERMIOS_H|PTHREAD_SETNAME_NP|ARC4RANDOM_BUF|GETENV)) 1/#define \1 0/' config.h
fi
make -s -j"$(nproc)" CC="$work"/cc.sh libavcodec/libavcodec.a libavutil/libavutil.a

# One module, giving out only what Firefox asks for, without other libraries.
{ echo '{ global:'; sed 's/$/;/' "$here"/exports.txt; echo 'local: *; };'; } > ../exports.map
rm -rf ../package
mkdir ../package
# shellcheck disable=SC2046
ld -shared -Bsymbolic -z max-page-size=0x1000 -z noexecstack --gc-sections --hash-style=sysv \
    --version-script=../exports.map -soname aegis-codecs $(sed 's/^/-u /' "$here"/exports.txt) -o ../package/codecs.so \
    --start-group libavcodec/libavcodec.a libavutil/libavutil.a "$(gcc -print-libgcc-file-name)" --end-group
strip ../package/codecs.so
missing=$(nm -D --undefined-only ../package/codecs.so | awk '{print $2}' | while read -r n; do
    grep -q "^IMPORT($n)\$" "$here"/imports.h || echo "$n"; done)
if [ -n "$missing" ]; then
    echo "The decoders use functions Windhawk does not give them (imports.h): $missing" >&2
    exit 1
fi
cp ../ffmpeg-$version/COPYING.LGPLv2.1 ../package/COPYING.LGPLv2.1.txt
cp "$here"/README.txt "$here"/manifest ../package/
"$R"/tools/mkaip.py ../package "$out"
