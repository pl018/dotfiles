# Makefile — cb018 dotfiles
SHELL := /bin/bash
.ONESHELL:

DOTFILES_DIR ?= $(HOME)/dotfiles
INSTALL_FLAGS ?= --force
SETUP := scripts/setup_mod_bash.sh

SH_SOURCES := \
  install.sh \
  update.sh \
  $(SETUP) \
  $(wildcard .bashrc.d/*.sh)

.PHONY: help install reinstall update lint lint-ci check-eol fix-eol deps bootstrap

help:
	@echo "Targets:"
	@echo "  make install        - Run installer with $(INSTALL_FLAGS)"
	@echo "  make reinstall      - Reinstall and auto-install missing tools"
	@echo "  make update         - Git pull + reapply config"
	@echo "  make lint           - Run shellcheck locally"
	@echo "  make lint-ci        - Run shellcheck for CI"
	@echo "  make check-eol      - Verify LF endings"
	@echo "  make fix-eol        - Convert CRLF to LF"
	@echo "  make deps           - Ensure shellcheck + dos2unix"
	@echo "  make bootstrap      - Clone + install dotfiles"

install:
	chmod +x $(SETUP)
	bash $(SETUP) $(INSTALL_FLAGS)

reinstall:
	chmod +x $(SETUP)
	bash $(SETUP) --force --install

update:
	chmod +x update.sh
	./update.sh

lint: deps
	@echo "== shellcheck =="
	shellcheck -x $(SH_SOURCES)

lint-ci:
	shellcheck -x $(SH_SOURCES)

check-eol:
	@echo "== checking LF endings =="
	@bad=0; \
	for f in $(SH_SOURCES) .gitattributes .editorconfig README.md; do \
	  [ -f "$$f" ] || continue; \
	  if file "$$f" | grep -q "CRLF"; then \
	    echo "CRLF detected: $$f"; bad=1; \
	  fi; \
	done; \
	exit $$bad

fix-eol:
	@echo "== converting CRLF->LF =="
	@if command -v dos2unix >/dev/null 2>&1; then \
	  dos2unix -q $(SH_SOURCES) .gitattributes .editorconfig README.md || true; \
	else \
	  for f in $(SH_SOURCES) .gitattributes .editorconfig README.md; do \
	    [ -f "$$f" ] && sed -i 's/\r$$//' "$$f"; \
	  done; \
	fi

deps:
	@echo "== ensuring local deps =="
	@if command -v apt >/dev/null 2>&1; then \
	  sudo apt update -y && sudo apt install -y shellcheck dos2unix || true; \
	elif command -v brew >/dev/null 2>&1; then \
	  brew install shellcheck dos2unix || true; \
	else \
	  echo "Install shellcheck + dos2unix manually."; \
	fi

bootstrap:
	@if [ -d "$(DOTFILES_DIR)/.git" ]; then \
	  echo "$(DOTFILES_DIR) already exists; skip clone."; \
	else \
	  git clone "$$(git config --get remote.origin.url)" "$(DOTFILES_DIR)"; \
	fi
	cd "$(DOTFILES_DIR)" && ./install.sh --force --install
