WOLFRAMSCRIPT ?= wolframscript

.PHONY: all deps check test test-singular test-native benchmark docs build check-archive
all: check test test-native test-singular build
	$(WOLFRAMSCRIPT) -file scripts/check-archive.wls

check:
	$(WOLFRAMSCRIPT) -file scripts/check.wls

test:
	$(WOLFRAMSCRIPT) -file scripts/test.wls offline

test-singular:
	$(WOLFRAMSCRIPT) -file scripts/test.wls live

test-native:
	python3 scripts/test-native.py --source SingularLink/Resources/bridge.sing

benchmark:
	$(WOLFRAMSCRIPT) -file scripts/benchmark.wls

deps:
	scripts/fetch-deps.sh

docs: deps
	$(WOLFRAMSCRIPT) -file scripts/docs.wls

build: docs
	$(WOLFRAMSCRIPT) -file scripts/pack.wls

check-archive:
	$(WOLFRAMSCRIPT) -file scripts/check-archive.wls
