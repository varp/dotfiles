SHELL=/bin/bash

LOCAL_BIN_DIR?=/usr/local/bin

DST_BASE_DIR?=$(HOME)

DST_BIN_DIR?=$(DST_BASE_DIR)/bin

SRC_DOTFILES_DIR=dotfiles
SRC_DOTFILES=$(shell cd ./$(SRC_DOTFILES_DIR) && find . -type f -and -not -name '\.*')
DST_DOTFILES_DIR?=$(DST_BASE_DIR)

SRC_VSCODE_SETTINGS_DIR=vscode
SRC_VSCODE_SETTINGS=$(shell cd ./$(SRC_VSCODE_SETTINGS_DIR) && find . -type f -and -not -name '\.*')
DEST_VSCODE_SETTINGS_DIR?="$(DST_BASE_DIR)/Library/Application Support/Code/User"

FORCE_INSTALL?=false

.PHONY: help bin-folder \
$(SRC_DOTFILES) dotfiles-dotfiles \
$(SRC_VSCODE_SETTINGS) dotfiles-vscode \
dotfiles-claude claude-roles-off claude-roles-on test-claude-guard \
dev-node dev-go dev-php \
editor-micro editor-micro-plugins editor-neovim \
tool-brew tool-powerline-go tool-bat tool-zoxide tool-fzf tool-ripgrep tool-time_ms tool-fd tool-lazygit \
@base @base-tools @dotfiles-group @tools-group \
dotfiles tools editors devs \
all \
clean-dotfiles-dotfiles clean-dotfiles-vscode \
clean

.DEFAULT_GOAL: help
help:
	@grep -B1 -E "^[a-zA-Z0-9_-]+\:([^\=]|$$)" Makefile \
     | grep -v -- -- \
     | sed 'N;s/\n/###/' \
     | sed -n 's/^#: \(.*\)###\(.*\):.*/\2###\1/p' \
     | column -t  -s '###'

bin-folder:
	-@[ ! -d $(DST_BIN_DIR) ] && mkdir -p $(DST_BIN_DIR)
	-@[ ! -d $(LOCAL_BIN_DIR) ] && mkdir -p $(LOCAL_BIN_DIR)

$(SRC_DOTFILES):
	[ -f $(addprefix $(DST_DOTFILES_DIR)/.,$@) ] && unlink $(addprefix $(DST_DOTFILES_DIR)/.,$@) || echo "Skipping file, nothing to unlink"

#: Install dotfiles #dotfiles
dotfiles-dotfiles: $(SRC_DOTFILES)
	@for dotfile in $?; do \
		src=$(addprefix $(realpath $(SRC_DOTFILES_DIR))/, $$dotfile); \
		dst=$(addprefix $(DST_DOTFILES_DIR)/.,$$dotfile); \
		mkdir -p "$$(dirname $$dst)"; \
		ln -vsf "$$src" "$$dst"; \
	done

$(SRC_VSCODE_SETTINGS):
	[ -f $(addprefix $(DEST_VSCODE_SETTINGS_DIR)/,$@) ] && unlink $(addprefix $(DEST_VSCODE_SETTINGS_DIR)/,$@) || echo "Skipping files, nothint to unlink"
	
#: Install VS Code settings #dotfiles
dotfiles-vscode: $(SRC_VSCODE_SETTINGS)
	@mkdir -p $(DEST_VSCODE_SETTINGS_DIR) || ls -la  $(DEST_VSCODE_SETTINGS_DIR)
	@for vscodeDotFile in $?; do \
		src=$(addprefix $(realpath $(SRC_VSCODE_SETTINGS_DIR))/, $$vscodeDotFile); \
		dst=$(addprefix $(DEST_VSCODE_SETTINGS_DIR)/,$$vscodeDotFile); \
		mkdir -p "$$(dirname $$dst)"; \
		ln -vsf "$$src" "$$dst"; \
	done

# dotfiles-dotfiles links dotfiles/claude/* into ~/.claude; this target merges
# the hook fragment, since settings.json itself cannot be a symlink.
#: Merge Claude Code hooks into ~/.claude/settings.json (needs jq) #dotfiles
dotfiles-claude: dotfiles-dotfiles
	@DST_BASE_DIR="$(DST_BASE_DIR)" ./claude/install-settings.sh

#: Switch off the Claude roles and the spec/plan guard (undo: make claude-roles-on) #dotfiles
claude-roles-off:
	@DST_BASE_DIR="$(DST_BASE_DIR)" ./claude/install-settings.sh --remove
	@for f in dotfiles/claude/agents/*.md; do \
		l="$(DST_BASE_DIR)/.claude/agents/$$(basename "$$f")"; \
		if [ -L "$$l" ]; then command rm -f "$$l" && echo "claude: unlinked $$l"; fi; \
	done
	@echo "claude: roles and guard off; start a new Claude session"

#: Switch the Claude roles and the spec/plan guard back on #dotfiles
claude-roles-on: dotfiles-claude
	@echo "claude: roles and guard on; start a new Claude session"

#: Run the scenario tests of the Claude spec/plan guard hook #dotfiles
test-claude-guard:
	@python3 claude/tests/test_spec_guard.py

#: Install Neovim (see: https://github.com/neovim/neovim) #editors
editor-neovim: tool-brew tool-fzf tool-ripgrep tool-fd
	@if [[ "$(FORCE_INSTALL)" != "false" ]] || ! command -v nvim >/dev/null; then \
		if [[ "$$(uname -s)" == "Darwin" ]]; then \
			brew install neovim; \
		else \
			sudo snap install --beta nvim --classic; \
		fi \
	else \
		echo -e "$(@):\n $$(nvim --version)"; \
	fi

#: Install micro (see: https://micro-editor.github.io/) #editors
editor-micro: tool-brew
	@if ! command -v micro >/dev/null; then \
		if [ "$$(uname -s)" == "Darwin" ]; then \
			brew install micro; \
		else \
			cd $(DST_BIN_DIR) && curl https://getmic.ro | bash; \
		fi \
	else \
		echo -e "$(@):\n $$(micro --version)"; \
	fi

#: Install micro plugins: joinLines, detectident, quoter, wc #editors
editor-micro-plugins: editor-micro
	@if command -v micro >/dev/null; then \
		micro -plugin install joinLines detectindent quoter wc; \
	else \
		echo -e "$(@):\n micro editor is not installed"; \
	fi

#: Install Homebrew (see: https://brew.sh) #tools
tool-brew:
	@if [[ "$$(uname -s)" == "Darwin" ]]; then \
		if [[ "$(FORCE_INSTALL)" != "false" ]] || ! brew --version >/dev/null; then \
			/bin/bash -c "$$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; \
		fi \
	fi

#: Install powerline-go (see: https://github.com/justjanne/powerline-go) #tools
tool-powerline-go: dev-go bin-folder
	@platAsset="powerline-go-$$(go env GOOS)-$$(go env GOARCH)"; \
	url="https://github.com/justjanne/powerline-go/releases/latest/download/$$platAsset"; \
	curl -L $$url -o $(DST_BIN_DIR)/powerline-go; \
	chmod a+x $(DST_BIN_DIR)/powerline-go


#: Install oh-my-posh (see: https://ohmyposh.dev/) #tools
tool-oh-my-posh: bin-folder
	curl -s https://ohmyposh.dev/install.sh | bash -s -- -d $(DST_BIN_DIR)

#: Install bat (see: https://github.com/sharkdp/bat) #tools
tool-bat: tool-brew
	@if  [[ "$(FORCE_INSTALL)" != "false" ]] || ! command -v bat >/dev/null; then \
		if [ "$$(uname -s)" == "Darwin" ]; then \
			brew install bat; \
		else \
			sudo apt install -y bat; \
		fi \
	else \
		echo -e "$(@):\n $$(bat --version)"; \
	fi	

#: Install zoxide (see: https://github.com/ajeetdsouza/zoxide) #tools
tool-zoxide: tool-brew
	@if  [[ "$(FORCE_INSTALL)" != "false" ]] || ! command -v zoxide >/dev/null; then \
		if [ "$$(uname -s)" == "Darwin" ]; then \
			brew install zoxide; \
		else \
			sh <(curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh) --bin-dir="$$HOME/bin"; \
		fi \
	else \
		echo -e "$(@):\n $$(zoxide --version)"; \
	fi	

#: Install fzf (see: https://github.com/junegunn/fzf) #tools
tool-fzf: tool-brew
	@if  [[ "$(FORCE_INSTALL)" != "false" ]] || ! command -v fzf >/dev/null; then \
		if [ "$$(uname -s)" == "Darwin" ]; then \
			brew install fzf; \
		else \
			curl -sSfL https://raw.githubusercontent.com/junegunn/fzf/refs/heads/master/install > "$$HOME/fzf-install.sh"; \
			bash "$$HOME/fzf-install.sh" --bin; \
			rm -vf "$$HOME/fzf-install.sh"; \
		fi \
	else \
		echo -e "$(@):\n $$(fzf --version)"; \
	fi	

#: Install ripgrep (see: https://github.com/BurntSushi/ripgrep) #tools
tool-ripgrep: tool-brew
	@if  [[ "$(FORCE_INSTALL)" != "false" ]] || ! command -v ripgrep >/dev/null; then \
		if [ "$$(uname -s)" == "Darwin" ]; then \
			brew install ripgrep; \
		else \
			sudo apt install -y ripgrep; \
		fi \
	else \
		echo -e "$(@):\n $$(rg --version)"; \
	fi	

#: Install fd (see: https://github.com/sharkdp/fd) #tools
tool-fd: tool-brew
	@if  [[ "$(FORCE_INSTALL)" != "false" ]] || ! command -v fd >/dev/null; then \
		if [ "$$(uname -s)" == "Darwin" ]; then \
			brew install fd; \
		else \
			sudo apt install -y fd-find; \
		fi \
	else \
		echo -e "$(@):\n $$(fd --version)"; \
	fi
	
#: Install fd (see: https://github.com/lsd-rs/lsd) #tools
tool-lsd: tool-brew
	@if  [[ "$(FORCE_INSTALL)" != "false" ]] || ! command -v fd >/dev/null; then \
		if [ "$$(uname -s)" == "Darwin" ]; then \
			brew install lsd; \
		else \
			sudo apt install -y lsd; \
		fi \
	else \
		echo -e "$(@):\n $$(lsd --version)"; \
	fi

#: Compile and install tools/time_ms utility #tools
tool-time_ms: bin-folder dev-go
	go build -o $(DST_BIN_DIR)/time_ms tools/time_ms/main.go

#: Install blueutil tool #tools
tool-blueutil:
	@if  [[ "$(FORCE_INSTALL)" != "false" ]] || ! command -v blueutil >/dev/null; then \
		if [ "$$(uname -s)" == "Darwin" ]; then \
			brew install blueutil; \
		else \
			echo -e "$(@):\n blueutil is not available for this OS"; \
		fi \
	else \
		echo -e "$(@):\n $$(blueutil --version)"; \
	fi

# TODO: starting from Ubuntu >= 25.10 and Debian >= 13 use `sudo apt install lazygit
#: Install lasygit (see: https://github.com/jesseduffield/lazygit) tool #tools
tool-lazygit: dev-go
	@if  [[ "$(FORCE_INSTALL)" != "false" ]] || ! command -v lazygit >/dev/null; then \
		if [ "$$(uname -s)" == "Darwin" ]; then \
			brew install lazygit; \
		else \
			go install github.com/jesseduffield/lazygit@latest; \
		fi \
	else \
		echo -e "$(@):\n $$(lazygit --version)"; \
	fi

#: Install delta (see: https://github.com/dandavison/delta) tool #tools
tool-delta: dev-rust
	@if  [[ "$(FORCE_INSTALL)" != "false" ]] || ! command -v delta >/dev/null; then \
		cargo install git-delta; \
	else \
		echo -e "$(@):\n $$(delta --version)"; \
	fi

#: Install bluetooth unpair (btunpair.sh) script #tools
tool-btunpair: bin-folder tool-blueutil
	cp -vf tools/btunpair.sh $(DST_BIN_DIR)/btunpair.sh
	chmod +x $(DST_BIN_DIR)/btunpair.sh


#: Install NodeJs (see: https://nodejs.org) #dev
dev-node: tool-brew
	@if [[ "$(FORCE_INSTALL)" != "false" ]] || ! command -v node >/dev/null; then \
		if [ "$$(uname -s)" == "Darwin" ]; then \
			brew install node; \
		else \
			curl -fsSL https://deb.nodesource.com/setup_current.x | sudo -E bash -; \
			sudo apt install -y nodejs; \
		fi \
	else \
		echo -e "$(@):\n $$(node --version)"; \
	fi	

#: Install nvm (NodeJs version manager)
dev-node-nvm:
	@if [[ "$(FORCE_INSTALL)" != "false" ]] || ! command -v nvm >/dev/null; then \
		PROFILE=/dev/null bash -c "curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.4/install.sh | bash"; \
	else \
		echo -e "$(@):\n $$(nvm --version)"; \
	fi	

#: Install Rust (see: https://rust-lang.org) #dev
dev-rust: 
	@if ! command -v rustc >/dev/null; then \
		curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- --no-modify-path -y; \
	else \
		echo -e "$(@):\n $$(rustc --version)"; \
	fi

#: Install Go (see: https://go.dev) #dev
dev-go: tool-brew
	@if ! command -v go >/dev/null; then \
		if [ "$$(uname -s)" = "Darwin" ]; then \
			brew install go; \
		else \
			sudo apt install -y golang; \
		fi \
	else \
		echo -e "$(@):\n $$(go version)"; \
	fi

#: Install PHP (see: https://php.net) #dev
dev-php: tool-brew
	@if ! command -v php >/dev/null; then \
		if [ "$$(uname -s)" == "Darwin" ]; then \
			brew install php; \
		else \
			sudo apt install -y php; \
		fi \
	else \
		echo -e "$(@):\n $$(php --version)"; \
	fi


release-tag:
	git tag -f v$$(date +%Y%m%d); git push -u origin HEAD; git push --tags --force origin HEAD


@base: dotfiles-dotfiles dotfiles-claude bin-folder
@base-tools: tool-powerline-go tool-oh-my-posh tool-bat tool-zoxide tool-fzf tool-ripgrep \
 tool-time_ms tool-fd tool-lazygit tool-delta tool-lsd

ifeq ($(shell uname -s), Darwin)
@dotfiles-group: @base dotfiles-vscode
@tools-group: @base-tools tool-brew
else
@dotfiles-group: @base
@tools-group: @base-tools
endif

#: Installs dotfiles-dotfiles, dotfiles-claude, bin-folder. On MacOS: additionally installs dotfiles-vscode #group
dotfiles: @dotfiles-group

#: Installs all editor-* targets #group
editors: editor-micro editor-micro-plugins editor-neovim

#: Installs all tool-* targets. On MacOS: additionally install tool-brew #group
tools: @tools-group

#: Installs PHP, Go, NodeJS, Rust #group
devs: dev-php dev-go dev-node dev-rust

#: Installs all groups #group
all: dotfiles editors tools devs


#: Uninstalls dotfiles
clean-dotfiles-dotfiles: $(SRC_DOTFILES)
#: Uninstalls VS Code settings
clean-dotfiles-vscode: $(SRC_VSCODE_SETTINGS)	
#: Uninstalls dotfiles and VS Code settings
clean: clean-dotfiles-dotfiles clean-dotfiles-vscode
