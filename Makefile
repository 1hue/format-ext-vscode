# Development commands in containers
.PHONY: compile build install format sh setup up audit clean clean-npm

# Colours when run in terminal
TTY := $(shell [ -t 0 ] && echo -t)
RUN = podman run --rm -i $(TTY) -e TERM --userns=keep-id -e HOME=/tmp
# No network
RUN_OFFLINE = $(RUN) --network=none
NODE_IMAGE = docker.io/library/node:latest
# Node image with project mount
NODE = -v .:/app:z -w /app $(NODE_IMAGE)

# Installed deps, rebuilt when lockfile changes
DEPS = node_modules/.package-lock.json
AUDIT = npm audit --audit-level=moderate

# VS Code CLI
VSCODE ?= codium

VSIX = build/format-ext.vsix

# Compile TS into out/
compile: $(DEPS)
	$(RUN_OFFLINE) $(NODE) npm run compile

# Package extension as .vsix
build: compile
	$(RUN_OFFLINE) $(NODE) node_modules/.bin/vsce package --out $(VSIX)

install: build
	$(VSCODE) --install-extension $(VSIX) --force

# Format TS, JSON and YAML
format: $(DEPS)
	$(RUN_OFFLINE) $(NODE) node_modules/.bin/prettier --write .

# Shell with Debian prompt colours
sh:
	$(RUN) $(NODE) bash --rcfile /etc/skel/.bashrc

# Update image, install deps and audit
setup:
	podman pull $(NODE_IMAGE)
	$(RUN) $(NODE) sh -c 'npm ci --ignore-scripts && $(AUDIT)'

$(DEPS): package-lock.json
	$(MAKE) setup

# Update deps to latest minor and patch versions
up:
	$(RUN) $(NODE) sh -c 'npm update --save --ignore-scripts && $(AUDIT)'

# Fix vulnerable deps
audit: $(DEPS)
	$(RUN) $(NODE) sh -c 'npm audit fix --ignore-scripts && $(AUDIT)'

clean:
	rm -rf out build

clean-npm: clean
	rm -rf node_modules
