WOLFRAMSCRIPT ?= wolframscript

.PHONY: all check test test-singular docs build check-archive
all: check test test-singular build
	$(WOLFRAMSCRIPT) -file scripts/check-archive.wls

check:
	$(WOLFRAMSCRIPT) -file scripts/check.wls

test:
	$(WOLFRAMSCRIPT) -file scripts/test.wls offline

test-singular:
	$(WOLFRAMSCRIPT) -file scripts/test.wls live

docs:
	$(WOLFRAMSCRIPT) -file scripts/docs.wls

build: docs
	$(WOLFRAMSCRIPT) -file scripts/pack.wls

check-archive:
	$(WOLFRAMSCRIPT) -file scripts/check-archive.wls
