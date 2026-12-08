# Build the bundled Singular program

Use a 64-bit Linux or macOS compiler toolchain, or GCC in 64-bit Cygwin on Windows. The build uses Bash, GNU Make, a C and C++ compiler, Python 3, curl, tar, patch, m4, flex, bison and pkg-config. Linux also needs patchelf. Windows uses lzip to read the gettext source archive. Run `scripts/build-runtime.sh` from the checkout or the extracted source kit. `SINGULARLINK_BUILD_JOBS` sets the number of parallel compiler jobs.

The script checks every download against `scripts/runtime-sources.txt` and, on Windows, `scripts/cygwin-runtime.txt`. The source kit includes these exact downloads so it can be rebuilt offline. Each build produces `build/runtimes/<SystemID>/runtime.tar.gz` with Singular, its standard libraries, finite-field tables and license notices. The Windows paclet includes the Cygwin, gettext and libiconv DLLs used by the interpreter. It installs the data in `usr/share` so Singular can find its libraries and finite-field tables from Cygwin’s `/usr/bin` mount. Tools invoked separately by specialized Singular libraries retain their own installation requirements.

The Singular patch lets the interpreter find its libraries and finite-field tables when the installation directory contains a search-path separator. The Windows build also patches GMP to use Cygwin’s 64-bit `unsigned long` for its limbs. FLINT then uses the same type as the Cygwin system headers.

`make all` builds and tests the local platform paclet. `make test-singular` runs the Wolfram integration suites. `make benchmark` measures calls against a real interpreter. For a source checkout, `PacletDirectoryLoad[ExpandFileName["SingularLink"]]` loads the Wolfram code. Set `SINGULARLINK_EXECUTABLE` or the session's `"Executable"` option to test another installation.
