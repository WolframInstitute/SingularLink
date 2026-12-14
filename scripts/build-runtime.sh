#!/usr/bin/env bash
# Build a relocatable Singular from pinned sources without installing into the host.
set -euo pipefail
export COPYFILE_DISABLE=1
root=$(cd "$(dirname "$0")/.." && pwd)
case "$(uname -s)/$(uname -m)" in
    Darwin/arm64) system=MacOSX-ARM64 ;;
    Darwin/x86_64) system=MacOSX-x86-64 ;;
    Linux/aarch64) system=Linux-ARM64 ;;
    Linux/x86_64) system=Linux-x86-64 ;;
    CYGWIN*/x86_64) system=Windows-x86-64 ;;
    *) echo "Unsupported build host: $(uname -sm)" >&2; exit 1 ;;
esac
work=$(mktemp -d /tmp/singularlink-build.XXXXXXXX)
trap 'rm -rf -- "$work"' EXIT
output="$root/build/runtimes/$system"
sources="$root/build/runtime-sources"
mkdir -p "$sources" "$output"
cd "$work"
python3 "$root/scripts/runtime.py" fetch "$system"
while read -r _ url; do
    tar -xf "$sources/${url##*/}"
done < "$root/scripts/runtime-sources.txt"

jobs=${SINGULARLINK_BUILD_JOBS:-4}
prefix="$work/prefix"
export LC_ALL=C CC=cc CXX=c++ CFLAGS=-O2 CXXFLAGS='-O2 -std=c++11'
unset CPATH LIBRARY_PATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH CPPFLAGS LDFLAGS
case "$system" in
    MacOSX-*) export MACOSX_DEPLOYMENT_TARGET=13.0 ;;
    Linux-*) export CXX='g++ -static-libgcc -static-libstdc++' ;;
    Windows-*)
        # Expose strdup and the BSD qsort_r signature used by Singular.
        export CC='gcc -static-libgcc' CXX='g++ -D_DEFAULT_SOURCE -static-libgcc -static-libstdc++'
        (cd singular-*/ && patch -p1 < "$root/scripts/singular-cygwin-headers.patch")
        ;;
esac
case "$system" in
    *-x86-64) baseline=x86_64; export CFLAGS='-O2 -march=x86-64 -mtune=generic' ;;
    *) baseline=aarch64; export CFLAGS='-O2 -march=armv8-a' ;;
esac
export CXXFLAGS="$CFLAGS -std=c++11"
common=(--prefix="$prefix" --disable-shared --enable-static)
# Set the GMP and FLINT configure CPU as well as the compiler flags. Both tune
# their assembly for the build machine otherwise.
gmp=(gmp-*/)
host=$baseline-$("${gmp[0]}config.guess" | cut -d- -f2-)
(
    cd gmp-*/
    if [[ $system == Windows-* ]]; then
        patch -p1 < "$root/scripts/gmp-cygwin-limbs.patch"
    fi
    gmp_options=(--with-pic); if [[ $baseline == x86_64 ]]; then gmp_options+=(--enable-fat); fi
    ./configure "${common[@]}" --build="$host" "${gmp_options[@]}"
    make -j"$jobs" && make install
)
(cd mpfr-*/ && ./configure "${common[@]}" --with-gmp="$prefix" --with-pic && make -j"$jobs" && make install)
(cd flint-*/ && ./configure "${common[@]}" --build="$host" --with-gmp="$prefix" --with-mpfr="$prefix" --without-blas && make -j"$jobs" && make install)
export CPPFLAGS="-I$prefix/include" LDFLAGS="-L$prefix/lib" PKG_CONFIG_LIBDIR="$prefix/lib/pkgconfig"
(cd cddlib-*/ && ./configure "${common[@]}" && make -j"$jobs" && make install)
cd singular-*/
patch -p1 < "$root/scripts/singular-data-path.patch"
patch -p1 < "$root/scripts/singular-library-modules.patch"
./configure "${common[@]}" --with-gmp="$prefix" --with-flint=yes --without-ntl --without-readline --without-python --without-dbm \
    --enable-p-procs-static --disable-p-procs-dynamic --enable-gfanlib \
    --with-builtinmodules=gfanlib,syzextra,customstd,interval,subsets,loctriv,gitfan,freealgebra,cohomo
make -j"$jobs"
make install
runtime="$work/runtime"
mkdir -p "$runtime/bin" "$runtime/share/singular" "$runtime/licenses"
program=Singular
if [[ $system == Windows-* ]]; then program=Singular.exe; fi
install -m 755 "$prefix/bin/$program" "$runtime/bin/$program"
cp -RL "$prefix/share/singular/LIB" "$runtime/share/singular/"
cp -RL "$prefix/share/factory" "$runtime/share/"
for package in "$work"/{singular,gmp,mpfr,flint,cddlib}-*/; do
    name=$(basename "$package")
    mkdir -p "$runtime/licenses/$name"
    (cd "$package" && find . -type f \( -iname 'copying*' -o -iname 'copyright*' -o -iname 'license*' -o -iname 'licence*' -o -name 'GPL[23]' -o -name AUTHORS \) -print0) |
    while IFS= read -r -d '' notice; do
        mkdir -p "$runtime/licenses/$name/$(dirname "$notice")"
        cp "$package/$notice" "$runtime/licenses/$name/$notice"
    done
done
if [[ $system == Linux-* || $system == Windows-* ]]; then
    mkdir -p "$runtime/licenses/GCC"
    cp "$root/scripts/COPYING.RUNTIME" "$runtime/licenses/GCC/"
    cp GPL3 "$runtime/licenses/GCC/COPYING3"
fi
strip "$runtime/bin/$program"
if [[ $system == Windows-* ]]; then
    while read -r _ url; do
        file=${url##*/}
        case "$file" in
            cygwin-*-src.tar.xz) continue ;;
            cygwin-*-x86_64.tar.xz)
                dll=cygwin1.dll
                mkdir -p "$runtime/licenses/Cygwin"
                for notice in COPYING CYGWIN_LICENSE; do
                    tar -xOf "$sources/$file" "usr/share/doc/Cygwin/$notice" > "$runtime/licenses/Cygwin/$notice"
                done ;;
            libintl8-*-x86_64.tar.xz) dll=cygintl-8.dll ;;
            libiconv2-*-x86_64.tar.xz) dll=cygiconv-2.dll ;;
            gettext-*-src.tar.xz|libiconv-*-src.tar.xz)
                package=${file%-src.tar.xz}
                upstream=${package%-*}
                notices=("$upstream/AUTHORS" "$upstream/COPYING")
                if [[ $upstream == gettext-* ]]; then
                    original="$upstream.tar.lz"
                    notices+=("$upstream/gettext-runtime/intl/AUTHORS" "$upstream/gettext-runtime/intl/COPYING.LIB")
                else
                    original="$upstream.tar.gz"
                    notices+=("$upstream/COPYING.LIB")
                fi
                tar -xf "$sources/$file" -C "$work" "$package.src/$original"
                mkdir -p "$runtime/licenses/$upstream"
                tar -xf "$work/$package.src/$original" -C "$runtime/licenses/$upstream" --strip-components=1 "${notices[@]}"
                continue ;;
            *) echo "Unknown Cygwin package: $file" >&2; exit 1 ;;
        esac
        tar -xOf "$sources/$file" "usr/bin/$dll" > "$runtime/bin/$dll"
        chmod 755 "$runtime/bin/$dll"
    done < "$root/scripts/cygwin-runtime.txt"
    for binary in "$runtime/bin/"*; do
        imports=$(objdump -p "$binary")
        while read -r dll; do
            [[ -f "$runtime/bin/$dll" ]] || { echo "$(basename "$binary") needs $dll" >&2; exit 1; }
        done < <(awk '$1 == "DLL" && $2 == "Name:" && tolower($3) ~ /^cyg.*\.dll$/ { print $3 }' <<< "$imports")
    done
fi
case "$system" in
    MacOSX-*)
        while read -r search_path; do
            install_name_tool -delete_rpath "$search_path" "$runtime/bin/$program"
        done < <(otool -l "$runtime/bin/$program" | awk '/cmd LC_RPATH/{getline; getline; print $2}')
        codesign --force --sign - "$runtime/bin/$program" ;;
    Linux-*) patchelf --remove-rpath "$runtime/bin/$program" ;;
esac
cd "$runtime"
tar -czf "$output/runtime.tar.gz.part" .
mv "$output/runtime.tar.gz.part" "$output/runtime.tar.gz"
