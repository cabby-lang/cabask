# CabAsk: a digital assistant, in Cabby.
#
#   make            cabask, compiled
#   make check      type- and ownership-check it, and its style
#   make test       its tests (tests/run.sh): its parts, and its window run
#                   by a script with no screen
#   make install    into $(PREFIX)/bin, with a .desktop file
#   make uninstall  takes them out again
#   make apk        cabask.apk, an Android app (Cabby's android/README.md
#                   says what that needs)
#
# Needs Cabby 1.132.0 or newer (speech.start_hearing, --app-assist), with its gui and sound
# libraries.

CABBY   ?= cabby
PREFIX  ?= /usr/local
SOURCES := $(wildcard src/*.cby)

all: cabask

cabask: $(SOURCES)
	$(CABBY) -c src/cabask.cby -o $@

apk: $(SOURCES)
	$(CABBY) -c src/cabask.cby --android --app-assist --app-name CabAsk --app-id org.cabby.cabask -o cabask.apk

check:
	$(CABBY) --check src/cabask.cby
	$(CABBY) --style src/cabask.cby src/understand.cby src/brain.cby

test: cabask
	tests/run.sh ./cabask

# CabAsk as a Mac app (CabAsk.app: its icon in Launchpad, the Dock and
# Spotlight), made by Cabby's cabby-mac-app; make install on a Mac puts it
# in /Applications (APPLICATIONS=~/Applications: your own alone)
APPLICATIONS ?= /Applications
# (beside the cabby it's built with, if that's Cabby's own folder; else installed)
CABBY_MAC_APP ?= $(if $(wildcard $(dir $(CABBY))tools/cabby-mac-app),$(dir $(CABBY))tools/cabby-mac-app,cabby-mac-app)
CabAsk.app: cabask data/cabask.svg
	$(CABBY_MAC_APP) CabAsk ./cabask data/cabask.svg --microphone "To hear what you ask."

install: cabask
	install -d $(DESTDIR)$(PREFIX)/bin $(DESTDIR)$(PREFIX)/share/applications $(DESTDIR)$(PREFIX)/share/icons/hicolor/scalable/apps
	install -m 755 cabask $(DESTDIR)$(PREFIX)/bin/cabask
	install -m 644 cabask.desktop $(DESTDIR)$(PREFIX)/share/applications/cabask.desktop
	install -m 644 data/cabask.svg $(DESTDIR)$(PREFIX)/share/icons/hicolor/scalable/apps/cabask.svg
ifeq ($(shell uname -s),Darwin)
	@# (on a Mac: CabAsk.app in Applications, opened from Launchpad and the Dock)
	@# (with a Cabby that has cabby-mac-app, 1.114 or newer: else said, and left)
	@if command -v $(CABBY_MAC_APP) > /dev/null 2>&1; then \
		$(MAKE) CabAsk.app && mkdir -p $(DESTDIR)$(APPLICATIONS) && rm -rf $(DESTDIR)$(APPLICATIONS)/CabAsk.app && \
		cp -R CabAsk.app $(DESTDIR)$(APPLICATIONS)/CabAsk.app && \
		echo "CabAsk is in $(APPLICATIONS): open it from Launchpad or Spotlight (and keep it in the Dock)"; \
	else echo "No CabAsk.app: this Cabby hasn't cabby-mac-app (it's in 1.114 and newer)"; fi
endif

uninstall:
	rm -rf $(DESTDIR)$(APPLICATIONS)/CabAsk.app
	rm -f $(DESTDIR)$(PREFIX)/bin/cabask $(DESTDIR)$(PREFIX)/share/applications/cabask.desktop \
		$(DESTDIR)$(PREFIX)/share/icons/hicolor/scalable/apps/cabask.svg

.PHONY: all apk check test install uninstall clean

clean:
	rm -f cabask cabask.apk
	rm -rf CabAsk.app shots

# A newer Cabby: the programs built again with it. Each carries Cabby's
# runtime inside it, so a fix in Cabby (a library's, the gui's) reaches a
# program only when it's built again, not when only Cabby is.
CABBY_BUILT := $(firstword $(shell command -v $(CABBY) 2>/dev/null))
cabask apk: $(CABBY_BUILT)
