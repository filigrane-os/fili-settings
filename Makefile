# Réglages (fili-settings): build, test and install.
#
#   make                build the release binary
#   make test           unit tests, the commands against fake programs, translations, bar menu, ctl catalog
#   make check          formatting, then make test
#   make dev run        quick build without link-time optimisation, then the window with the QML read from the sources
#   make dev demo       the same window, every command replaced by the fake programs of tests/bin (nothing changes)
#   sudo make install   install under /usr/local (PREFIX=/usr for a system package)
#   make install-data   everything but the program (launcher, icon, licences, what the shell reads)
PREFIX ?= /usr/local
DESTDIR ?=
BINDIR ?= $(PREFIX)/bin
DATADIR ?= $(PREFIX)/share
CARGO ?= cargo
TARGET_DIR ?= $(if $(CARGO_TARGET_DIR),$(CARGO_TARGET_DIR),target)
# cxx-qt finds Qt through qmake (Qt 6 only)
QMAKE ?= $(firstword $(wildcard /usr/lib/qt6/bin/qmake6 /usr/lib64/qt6/bin/qmake6 /usr/lib/qt6/bin/qmake /usr/lib64/qt6/bin/qmake) $(shell command -v qmake6 qmake-qt6 2>/dev/null))
export QMAKE

.PHONY: all build dev run demo test check install install-data uninstall

all: build

build:
	$(CARGO) build --release --locked

test: build
	$(CARGO) test --release --locked
	sh tests/commands.sh $(TARGET_DIR)/release/fili-settings
	sh tests/displays.sh $(TARGET_DIR)/release/fili-settings
	python3 -I scripts/check-i18n.py
	python3 -I scripts/check-shell-menu.py
	python3 -I scripts/check-header-icon.py
	python3 -I scripts/fili-api-lint --app .
	python3 -I scripts/fili-settings-lint tests/manifests/good/*.toml
	for f in tests/manifests/bad/*.toml; do if python3 -I scripts/fili-settings-lint $$f 2>/dev/null; then echo "fili-settings-lint accepted $$f"; exit 1; fi; done

check:
	$(CARGO) fmt --check
	$(MAKE) test

install: build install-data
	install -Dm755 $(TARGET_DIR)/release/fili-settings $(DESTDIR)$(BINDIR)/fili-settings
	ln -sf fili-settings $(DESTDIR)$(BINDIR)/reglages

install-data:
	install -Dm644 data/fili-settings.desktop $(DESTDIR)$(DATADIR)/applications/fili-settings.desktop
	install -Dm644 icons/fili-settings.svg $(DESTDIR)$(DATADIR)/icons/hicolor/scalable/apps/fili-settings.svg
	install -Dm644 LICENSE $(DESTDIR)$(DATADIR)/licenses/fili-settings/LICENSE
	for f in licenses/*; do install -Dm644 $$f $(DESTDIR)$(DATADIR)/licenses/fili-settings/$$(basename $$f); done
	mkdir -p $(DESTDIR)$(DATADIR)/filigrane/shell
	cp -r shell/. $(DESTDIR)$(DATADIR)/filigrane/shell/

uninstall:
	rm -f $(DESTDIR)$(BINDIR)/fili-settings $(DESTDIR)$(BINDIR)/reglages
	rm -f $(DESTDIR)$(DATADIR)/applications/fili-settings.desktop $(DESTDIR)$(DATADIR)/icons/hicolor/scalable/apps/fili-settings.svg
	rm -f $(DESTDIR)$(DATADIR)/filigrane/shell/ctl/fili-settings.json $(DESTDIR)$(DATADIR)/filigrane/shell/appmenu/fili-settings.json $(DESTDIR)$(DATADIR)/filigrane/shell/lia/fili-settings.md $(DESTDIR)$(DATADIR)/filigrane/shell/firewall/fili-settings.toml
	for f in LICENSE licenses/*; do rm -f $(DESTDIR)$(DATADIR)/licenses/fili-settings/$$(basename $$f); done
	-rmdir $(DESTDIR)$(DATADIR)/licenses/fili-settings

# Development: after a change of a .qml file just run again, no build (the kit stays the one pinned in Cargo.toml)
dev:
	$(CARGO) build --profile fast

run:
	@test -x $(TARGET_DIR)/fast/fili-settings || { echo "build first (make dev)" >&2; exit 1; }
	FILI_QML_DIR=$(CURDIR)/qml QT_QUICK_BACKEND=software $(TARGET_DIR)/fast/fili-settings $(ARGS)

# The fake programs keep what they were told in a scratch folder: the real settings are only read by `run`
demo:
	@test -x $(TARGET_DIR)/fast/fili-settings || { echo "build first (make dev)" >&2; exit 1; }
	FAKE_STATE=$${FAKE_STATE:-$$(mktemp -d)} PATH=$(CURDIR)/tests/bin:$$PATH FILI_SETTINGS_POWER_SUPPLY=$(CURDIR)/tests/power_supply \
	  FILI_QML_DIR=$(CURDIR)/qml QT_QUICK_BACKEND=software $(TARGET_DIR)/fast/fili-settings $(ARGS)
