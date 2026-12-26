# Linux (Debian/Ubuntu) shortcuts to run, build and install Alethe from this checkout.

.DEFAULT_GOAL := help
.PHONY: help dev deps build install reinstall uninstall clean

export PATH := $(HOME)/.cargo/bin:$(PATH)

# Older versions stay in the bundle folder, so the package is picked by the current version.
VERSION = $(shell node -p "require('./src-tauri/tauri.conf.json').version")
ARCH = $(shell dpkg --print-architecture)
DEB = src-tauri/target/release/bundle/deb/Alethe_$(VERSION)_$(ARCH).deb

help: ## Show this help
	@echo "Usage: make <command>"
	@echo
	@awk -F ':.*## ' '/^[a-z-]+:.*## / { printf "  %-12s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

dev: node_modules/.package-lock.json ## Run Alethe in development mode with hot reload
	npm run app

deps: ## Install the npm dependencies from scratch
	npm ci

build: node_modules/.package-lock.json ## Build the .deb package of the current branch
	@git status -sb
	npm run tauri build -- --bundles deb --config '{"bundle":{"createUpdaterArtifacts":false}}'
	@echo "Built $(DEB)"

install: ## Install the .deb already built, replacing the installed version
	@test -f "$(DEB)" || { echo "$(DEB) not found. Run 'make build' first."; exit 1; }
	sudo apt install --reinstall --allow-downgrades "./$(DEB)"
	@echo "Alethe $(VERSION) installed. Restart it if it was open."

reinstall: ## Build the current branch and install it
	@$(MAKE) --no-print-directory build
	@$(MAKE) --no-print-directory install

uninstall: ## Remove the installed Alethe (keeps your data)
	sudo apt remove alethe

clean: ## Delete the Rust build files, keeping the .deb packages
	@if [ -d src-tauri/target ]; then find src-tauri/target -depth \( -type f -o -type l \) ! -path '*/release/bundle/deb/*.deb' -delete; fi
	@if [ -d src-tauri/target ]; then find src-tauri/target -depth -type d -empty -delete; fi
	rm -rf src-tauri/target-e2e
	@echo "Build files deleted. The next build compiles everything again."

# Runs npm ci only when the lockfile is newer than the installed packages.
node_modules/.package-lock.json: package-lock.json
	npm ci
	@touch $@
