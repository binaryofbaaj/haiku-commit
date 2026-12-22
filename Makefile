SWIFTC ?= xcrun swiftc
PREFIX ?= $(HOME)/.local
export MACOSX_DEPLOYMENT_TARGET = 13.0
COMMON = -swift-version 5 -O -parse-as-library -module-cache-path .build/module-cache
SOURCES := $(wildcard Sources/*.swift)

.build/haiku-commit: $(SOURCES) Makefile
	@mkdir -p .build
	$(SWIFTC) -target $(shell uname -m)-apple-macosx$(MACOSX_DEPLOYMENT_TARGET) $(COMMON) $(SOURCES) -o $@

# One binary for Apple Silicon and Intel Macs, packaged as the installer expects.
.PHONY: dist install uninstall
dist: $(SOURCES) Makefile
	@mkdir -p .build/universal
	$(SWIFTC) -target arm64-apple-macosx$(MACOSX_DEPLOYMENT_TARGET) $(COMMON) $(SOURCES) -o .build/universal/haiku-commit-arm64
	$(SWIFTC) -target x86_64-apple-macosx$(MACOSX_DEPLOYMENT_TARGET) $(COMMON) $(SOURCES) -o .build/universal/haiku-commit-x86_64
	lipo -create .build/universal/haiku-commit-arm64 .build/universal/haiku-commit-x86_64 -output .build/universal/haiku-commit
	codesign --force --sign - .build/universal/haiku-commit
	@rm -rf dist && mkdir -p dist/haiku-commit/bin && cp .build/universal/haiku-commit dist/haiku-commit/bin/
	tar -czf dist/haiku-commit-macos.tar.gz -C dist haiku-commit
	@shasum -a 256 dist/haiku-commit-macos.tar.gz

install: .build/haiku-commit
	mkdir -p "$(PREFIX)/bin"
	cp .build/haiku-commit "$(PREFIX)/bin/haiku-commit"
	@echo "Installed: $(PREFIX)/bin/haiku-commit"

uninstall:
	rm -f "$(PREFIX)/bin/haiku-commit"
