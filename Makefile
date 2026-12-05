#!/not/executable
#
# Copyright (c) 2000-2026 Matthew Pearson <matthewpearson@gmail.com>.
#
# These scripts are free. There is no warranty; your mileage may vary.
# Visit http://creativecommons.org/licenses/by-nc-sa/4.0/ for more details.
#
# filter and install env dotfiles in their appropriate locations
#

# location of configuration file
CONF = env.conf

# where to place dotfiles that have been replaced
GRAVEYARD = $(HOME)/replaced_dotfiles

SHELL = /bin/bash

include $(CONF)

DOTFILES = \
  .ackrc \
  .bash_profile \
  .common.ksh \
  .cvsrc \
  .dbxrc \
  .dircolors \
  .emacs \
  .gitconfig \
  .gitconfig_signers \
  .hgrc \
  .inputrc \
  .isinstalled \
  .kshrc \
  .profile \
  .profile_custom \
  .ripgreprc \
  .sh_aliases \
  .tcshrc \
  .MacOSX/environment.plist \
  venv/postactivate \
  venv/predeactivate

# install .ssh/config only if this machine's ssh can parse it
ifeq ($(shell ssh -T -F base.ssh_config -G github.com >/dev/null && echo yes),yes)
DOTFILES += .ssh/config
endif

OVERRIDDEN_DOTFILES = .bash_login .bash_logout .bashrc .login

SCRIPTS = aws_mfa.bash ccv cleanup ctags.py iline lwho stub tap xping uniq_history Darwin/bat Darwin/macname

VSCODE_EXTENSIONS_JSON = $(HOME)/.vscode/extensions/extensions.json

VSCODE_THEME_DIR = extensions/personal-themes

VSCODE_THEMES = package.json \
  themes/tokyo-night-light-stripped-color-theme.json

XDOTFILES = .Xdefaults .dtprofile .fvwm/.fvwm2rc .dt/sessionetc .dt/sessions/dtperf

XSCRIPTS = clust_fvwmenu fvbutton heir_fvwmenu hpcv ot_fvwmenu sdtp

MOSTFILES = $(shell find * \( -name CVS -o -name "\.*" \) -prune -o -type f -print | sort)

ifeq ($(G_DOTFILES_BEGIN_WITH_MY),yes)
ALLDOTFILES = $(addprefix .my,$(OVERRIDDEN_DOTFILES)) $(DOTFILES)
else
ALLDOTFILES = $(OVERRIDDEN_DOTFILES) $(DOTFILES)
endif

ifeq ($(G_USE_FVWM),yes)
TARGETS = $(addprefix bin/exec/,$(SCRIPTS) $(XSCRIPTS)) $(ALLDOTFILES) $(addprefix .vscode/$(VSCODE_THEME_DIR)/,$(VSCODE_THEMES)) $(XDOTFILES)
else
TARGETS = $(addprefix bin/exec/,$(SCRIPTS)) $(ALLDOTFILES) $(addprefix .vscode/$(VSCODE_THEME_DIR)/,$(VSCODE_THEMES))
endif

default: $(addprefix $(HOME)/,$(TARGETS)) vscode-register
	@ for cmd in $(G_POST_MAKE); do \
		cmd=`echo "$$cmd" | sed 's/___/ /g'`; \
		if [ -x "$${cmd%% *}" ]; \
		then \
			$$cmd || exit 1; \
		fi; \
	done
	@ echo "<done>"

PREPARE = "mkdir -p $(@D); \
	[ ! -f $@ ] && exit 0; \
	chmod u+w $@; \
	if [ \`grep -c 'EOF __TAGGED__' $@\` -ne 1 ]; \
	then \
		mkdir -p $(GRAVEYARD) && mv -f $@ $(GRAVEYARD)/backup,$(@F); \
	fi"

# simple rule for .profile_custom is only run if basefile exists
ifeq (base,$(findstring base,$(shell ls base.profile_custom 2>/dev/null)))
$(HOME)/.profile_custom: \
$(HOME)/.%: base.%
	cp $< $@
	chmod 444 $@
else
$(HOME)/.profile_custom:
endif

# just copy vscode themes, no filtering
$(addprefix $(HOME)/.vscode/$(VSCODE_THEME_DIR)/,$(VSCODE_THEMES)): \
$(HOME)/.vscode/$(VSCODE_THEME_DIR)/%: vscode/$(VSCODE_THEME_DIR)/%
	-$(SHELL) -c $(PREPARE)
	cp $< $@
	chmod 444 $@

# messy rule for x dotfiles that need substantial pattern substitution
$(HOME)/.Xdefaults: TSRC=base.Xdefaults
$(HOME)/.Xdefaults: TMODE=444
$(HOME)/.Xdefaults: base.Xdefaults
$(HOME)/.fvwm/.fvwm2rc: TSRC=base.fvwm2rc
$(HOME)/.fvwm/.fvwm2rc: TMODE=444
$(HOME)/.fvwm/.fvwm2rc: base.fvwm2rc
$(HOME)/bin/exec/fvbutton: TSRC=scripts/fvbutton
$(HOME)/bin/exec/fvbutton: TMODE=544
$(HOME)/bin/exec/fvbutton: scripts/fvbutton
$(HOME)/.MacOSX/environment.plist: TSRC=environment.plist
$(HOME)/.MacOSX/environment.plist: TMODE=444
$(HOME)/.MacOSX/environment.plist: environment.plist
$(HOME)/.Xdefaults $(HOME)/.fvwm/.fvwm2rc $(HOME)/bin/exec/fvbutton \
$(HOME)/.MacOSX/environment.plist: \
%: filter.sh $(CONF) schemes/$(G_SCHEME).cs $(TSRC) Makefile
	-$(SHELL) -c $(PREPARE)
	$(SHELL) $< $(CONF) schemes/$(G_SCHEME).cs $(TSRC) > $@
	chmod $(TMODE) $@

# rule for files in .dt subdirectory
$(HOME)/.dt/sessionetc: base.sessionetc
$(HOME)/.dt/sessions/dtperf: base.dtperf
$(HOME)/.dt/%: filter.sh $(CONF)
	-$(SHELL) -c $(PREPARE)
	$(SHELL) $< $(CONF) base.$(@F) > $@
	chmod 544 $@

# rule for files in virtualenv subdirectory
$(G_WORKON_HOME)/postactivate: base.postactivate
$(G_WORKON_HOME)/predeactivate: base.predeactivate
$(G_WORKON_HOME)/%: filter.sh $(CONF)
	-$(SHELL) -c $(PREPARE)
	$(SHELL) $< $(CONF) base.$(@F) > $@
	chmod 444 $@

# the common case would look for base.ssh/config
$(HOME)/.ssh/config: filter.sh $(CONF) base.ssh_config
	-$(SHELL) -c $(PREPARE)
	$(SHELL) $< $(CONF) base.ssh_config > $@
	chmod 644 $@

# general dotfiles: prefixed with ".my"
$(HOME)/.my.%: filter.sh $(CONF) base.%
	-$(SHELL) -c $(PREPARE)
	$(SHELL) $< $(CONF) $(patsubst .my%,base%,$(@F)) > $@
	chmod 444 $@

# general dotfiles: common case
$(HOME)/.%: filter.sh $(CONF) base.%
	-$(SHELL) -c $(PREPARE)
	$(SHELL) $< $(CONF) base$(@F) > $@
	chmod 644 $@

# generate a simple script to run this makefile
$(HOME)/bin/exec/stub: Makefile $(CONF)
	@[ -d $(@D) ] || mkdir -p $(@D)
	-rm -f $@
	echo "#!/bin/sh" > $@
	echo "cd $(G_BASE)" >> $@
	echo "type gmake >/dev/null 2>&1" >> $@
	echo '[ $$? -eq 0 ] && prefix=g' >> $@
	echo '$${prefix}make' >> $@
	chmod 544 $@

# install needed utility scripts in ~/bin/exec
$(HOME)/bin/exec/%: filter.sh $(CONF) scripts/%
	-$(SHELL) -c $(PREPARE)
	$(SHELL) $< $(CONF) scripts/$* > $@
	chmod 555 $@

tarball: env.tar
env.tar:
	tar cf env.tar $(MOSTFILES)

ident:
	@ident $(MOSTFILES) | fgrep 'Id'

status:
	@cvs status 2>/dev/null | grep Status | fgrep -v "Up-to"

wc: linecount
linecount:
	@wc $(MOSTFILES)

clean:
	-rm -f env.tar

envclean:
	for file in $(TARGETS); do \
		rm -f $(HOME)/$$file; done
clobber: clean envclean

# to sideload themes into vscode these days you need to edit extensions.json
.PHONY: vscode-register
vscode-register: $(addprefix $(HOME)/.vscode/$(VSCODE_THEME_DIR)/,$(VSCODE_THEMES)) \
                 vscode/$(VSCODE_THEME_DIR)/package.json
	id="$$(jq -r '.publisher + "." + .name' vscode/$(VSCODE_THEME_DIR)/package.json)"; \
	ver="$$(jq -r '.version' vscode/$(VSCODE_THEME_DIR)/package.json)"; \
	tmp=$$(mktemp); \
	jq --arg id "$$id" --arg ver "$$ver" \
	   --arg path "$(HOME)/.vscode/$(VSCODE_THEME_DIR)" \
	   --arg rel "$(notdir $(VSCODE_THEME_DIR))" \
	   'map(select(.identifier.id != $$id)) + [{identifier:{id:$$id},version:$$ver,location:{"$$mid":1,path:$$path,scheme:"file"},relativeLocation:$$rel}]' \
	   $(VSCODE_EXTENSIONS_JSON) > $$tmp && mv $$tmp $(VSCODE_EXTENSIONS_JSON)

#EOF __TAGGED__
