LIBDIR := $(shell guile -c "(display (%site-dir))")/
BINDIR ?= ~/.local/bin/
GLOBAL-BINDIR ?= /usr/local/bin/

MODULE-ENTRY = tiny-machine.scm
SOURCES-DIR = tiny-machine/
MODULE-SOURCES = $(SOURCES-DIR)parse-tm.scm \
	$(SOURCES-DIR)memory-tools-tm.scm \
	$(SOURCES-DIR)fetch-execute-tm.scm \
	$(SOURCES-DIR)driver-tm-go.scm \
	$(SOURCES-DIR)driver-tm-interactive.scm \
	$(SOURCES-DIR)time-tm.scm

tm:
	printf '#!/usr/bin/bash\n\n' > tm;
	printf "$(shell pwd)/$(MODULE-ENTRY)" >> tm;
	printf ' $$@\n' >> tm;
	chmod +x tm;

install: tm $(MODULE-ENTRY) $(MODULE-SOURCES)
	install -d $(BINDIR)
	install -m 755 tm $(BINDIR)

global-tm:
	printf '#!/usr/bin/bash\n\n' > tm;
	printf "$(LIBDIR)$(MODULE-ENTRY)" >> tm;
	printf ' $$@\n' >> tm;
	chmod +x tm;

global-install: global-tm $(MODULE-ENTRY) $(MODULE-SOURCES)
	install -d $(GLOBAL-BINDIR)
	install -m 755 tm $(GLOBAL-BINDIR)
	install -d $(LIBDIR)$(SOURCES-DIR)
	install -m 755 $(MODULE-ENTRY) $(LIBDIR)
	install -m 755 $(MODULE-SOURCES) $(LIBDIR)$(SOURCES-DIR)
