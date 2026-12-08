WOLFRAMSCRIPT ?= wolframscript
SYSTEM := $(shell python3 scripts/runtime.py host)
RUNTIME := build/runtimes/$(SYSTEM)
PROGRAM := $(abspath $(RUNTIME)/unpacked/bin/Singular)$(if $(filter Windows-x86-64,$(SYSTEM)),.exe,)
WITH_RUNTIME = SINGULARLINK_EXECUTABLE="$${SINGULARLINK_EXECUTABLE:-$(PROGRAM)}"
PLATFORMS ?= $(SYSTEM)

.PHONY: all deps runtime check test test-singular test-native benchmark docs build check-archive
all: check test test-native test-singular build
	$(WOLFRAMSCRIPT) -file scripts/check-archive.wls

runtime: $(RUNTIME)/unpacked/.ready

$(RUNTIME)/runtime.tar.gz: scripts/build-runtime.sh scripts/runtime.py scripts/runtime-sources.txt scripts/cygwin-runtime.txt scripts/singular-data-path.patch scripts/COPYING.RUNTIME $(if $(filter Windows-x86-64,$(SYSTEM)),scripts/gmp-cygwin-limbs.patch)
	scripts/build-runtime.sh

$(RUNTIME)/unpacked/.ready: $(RUNTIME)/runtime.tar.gz
	python3 scripts/runtime.py prepare $(SYSTEM) "$(RUNTIME)/unpacked"

check:
	$(WOLFRAMSCRIPT) -file scripts/check.wls

test:
	$(WOLFRAMSCRIPT) -file scripts/test.wls offline

test-singular: runtime
	$(WITH_RUNTIME) $(WOLFRAMSCRIPT) -file scripts/test.wls live

test-native: runtime
	$(WITH_RUNTIME) python3 scripts/test-native.py --source SingularLink/Resources/bridge.sing

benchmark: runtime
	$(WITH_RUNTIME) $(WOLFRAMSCRIPT) -file scripts/benchmark.wls

deps:
	scripts/fetch-deps.sh

docs: deps runtime
	$(WITH_RUNTIME) $(WOLFRAMSCRIPT) -file scripts/docs.wls

build: docs
	$(WITH_RUNTIME) $(WOLFRAMSCRIPT) -file scripts/pack.wls
	$(WOLFRAMSCRIPT) -file scripts/bundle.wls $(PLATFORMS)

check-archive:
	$(WOLFRAMSCRIPT) -file scripts/check-archive.wls
