#!/usr/bin/env bash
set -Eeuo pipefail

# ----------------------- flags -----------------------
FORCE=0
INSTALL=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --force|-f) FORCE=1 ;;
    --install|-i) INSTALL=1 ;;
    *) echo "Unknown flag: $1" >&2; exit 2 ;;
  esac
  shift
done

# ----------------------- helpers ---------------------
ts() { date +%Y%m%d-%H%M%S; }
is_wsl() { grep -qi 'microsoft' /proc/sys/kernel/osrelease 2>/dev/null || [[ -n "${WSLENV:-}" ]]; }
have() { command -v "$1" >/dev/null 2>&1; }

# ----------------------- backup ----------------------
if [[ -f "$HOME/.bashrc" ]]; then
  cp "$HOME/.bashrc" "$HOME/.bashrc.backup.$(ts)"
  echo "Backup: ~/.bashrc -> ~/.bashrc.backup.$(ts)"
fi
mkdir -p "$HOME/.bashrc.d"

# ----------------------- contents --------------------
read -r -d '' BASHRC_DISPATCHER <<'EOF'
# Interactive shells only; guard against double-sourcing
case $- in *i*) ;; *) return ;; esac
[[ -n "${__BASHRC_ONCE:-}" ]] && return || __BASHRC_ONCE=1

BASHRC_D="$HOME/.bashrc.d"
for f in "$BASHRC_D"/{00-lib,10-path,20-history,30-completion,40-prompt,45-direnv,50-tools-python,60-aliases,70-fzf,90-secrets}.sh; do
  [ -r "$f" ] && . "$f"
done
unset f BASHRC_D
EOF

read -r -d '' LIB_00 <<'EOF'
# Idempotent PATH prepend and one-shot dedupe
addpath() { case ":$PATH:" in *":$1:"*) ;; *) PATH="$1:$PATH";; esac; }
dedup_path() {
  local IFS=: p; declare -A seen; local out=()
  for p in $PATH; do
    [[ -n "$p" && -z "${seen[$p]:-}" ]] && { out+=("$p"); seen[$p]=1; }
  done
  PATH="${out[*]// /:}"
}
EOF

read -r -d '' PATH_10 <<'EOF'
addpath "$HOME/.local/bin"         # pipx / uv
addpath "$HOME/.npm-global/bin"    # npm user prefix (if used)
# brew/cargo may add more later
dedup_path
EOF

read -r -d '' HIST_20 <<'EOF'
HISTCONTROL=ignoreboth:erasedups
shopt -s histappend histverify checkwinsize
HISTSIZE=50000
HISTFILESIZE=500000
# HISTTIMEFORMAT="%F %T "
# PROMPT_COMMAND="history -a; history -c; history -r; ${PROMPT_COMMAND:-}"
# set -o pipefail
EOF

read -r -d '' COMP_30 <<'EOF'
if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi
EOF

read -r -d '' PROMPT_40 <<'EOF'
[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

if [ -z "${debian_chroot:-}" ] && [ -r /etc/debian_chroot ]; then
  debian_chroot=$(cat /etc/debian_chroot)
fi

case "$TERM" in xterm-color|*-256color) color_prompt=yes;; esac
if [ -n "$force_color_prompt" ]; then
  if [ -x /usr/bin/tput ] && tput setaf 1 &>/dev/null; then color_prompt=yes; else color_prompt=; fi
fi

if [ "$color_prompt" = yes ]; then
  PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
else
  PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w\$ '
fi
unset color_prompt force_color_prompt
case "$TERM" in xterm*|rxvt*) PS1="\[\e]0;${debian_chroot:+($debian_chroot)}\u@\h: \w\a\]$PS1" ;; esac

# oh-my-posh if present
if command -v oh-my-posh >/dev/null 2>&1; then
  eval "$(oh-my-posh init bash --config "$HOME/.claude_prompt.omp.json")"
fi
EOF

read -r -d '' DIRENV_45 <<'EOF'
if command -v direnv >/dev/null 2>&1; then
  eval "$(direnv hook bash)"
fi
EOF

read -r -d '' TOOLS_PY_50 <<'EOF'
# dircolors
if command -v dircolors >/dev/null 2>&1; then
  if [ -r "$HOME/.dircolors" ]; then eval "$(dircolors -b "$HOME/.dircolors")"; else eval "$(dircolors -b)"; fi
fi

# bat fallback
command -v bat >/dev/null 2>&1 || { command -v batcat >/dev/null 2>&1 && alias bat=batcat; }

# --- uv helpers ---
pynew() {
  local vdir=".venv"
  uv venv "$vdir" || return $?
  if command -v pyenv >/dev/null 2>&1 && command -v python >/dev/null 2>&1; then
    python -V 2>/dev/null | awk '{print $2}' | cut -d. -f1,2 > .python-version
  fi
  printf "Created %s. Activate: source %s/bin/activate\n" "$vdir" "$vdir"
}
pysync() {
  if [ -f pyproject.toml ]; then
    uv sync
  elif [ -f requirements.txt ]; then
    uv pip install -r requirements.txt
  else
    echo "No pyproject.toml or requirements.txt." >&2; return 1
  fi
}
pyon() { local v=; for d in .venv venv; do [ -d "$d/bin" ] && v="$d" && break; done; [ -n "$v" ] && . "$v/bin/activate" || { echo "No .venv/venv." >&2; return 1; }; }
pyoff() { command -v deactivate >/dev/null 2>&1 && deactivate || true; }

# --- pyenv (optional) ---
if command -v pyenv >/dev/null 2>&1; then
  export PYENV_ROOT="${PYENV_ROOT:-$HOME/.pyenv}"
  addpath "$PYENV_ROOT/bin"
  eval "$(pyenv init -)"
fi

# --- nvm (Node) ---
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && . "$NVM_DIR/bash_completion"

# --- Linuxbrew ---
if [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

# --- Rust ---
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

dedup_path
EOF

read -r -d '' ALIASES_60_WSL <<'EOF'
alias ls='ls --color=auto'
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
alias grep='grep --color=auto'
alias egrep='grep -E --color=auto'
alias fgrep='grep -F --color=auto'
alias py='python3'
alias claude="$HOME/.claude/local/claude"

# WSL-aware alert(): prefer Windows toast via pwsh.exe; else Linux notify-send if usable; else console
alert() {
  local last_cmd
  last_cmd="$(history 1 | sed -e 's/^[[:space:]]*[0-9]\+[[:space:]]*//; s/[;&|][[:space:]]*alert$//')"

  if grep -qi 'microsoft' /proc/sys/kernel/osrelease 2>/dev/null || [ -n "$WSLENV" ]; then
    if command -v pwsh.exe >/dev/null 2>&1; then
      "/mnt/c/Program Files/PowerShell/7/pwsh.exe" -NoProfile -NonInteractive -Command "
        if (-not (Get-Module -ListAvailable -Name BurntToast)) { exit 2 }
        New-BurntToastNotification -Text @'
$last_cmd
'@
      " >/dev/null 2>&1
      case $? in
        0) return 0 ;;
        2) printf '\a[ALERT] %s (Install BurntToast in pwsh to enable Windows toasts)\n' "$last_cmd"; return 0 ;;
        *) printf '\a[ALERT] %s\n' "$last_cmd"; return 0 ;;
      esac
    elif command -v powershell.exe >/dev/null 2>&1; then
      powershell.exe -NoProfile -NonInteractive -Command "
        if (-not (Get-Module -ListAvailable -Name BurntToast)) { exit 2 }
        New-BurntToastNotification -Text @'
$last_cmd
'@
      " >/dev/null 2>&1
      case $? in
        0) return 0 ;;
        2) printf '\a[ALERT] %s (Install BurntToast in Windows PowerShell)\n' "$last_cmd"; return 0 ;;
        *) printf '\a[ALERT] %s\n' "$last_cmd"; return 0 ;;
      esac
    else
      printf '\a[ALERT] %s\n' "$last_cmd"; return 0
    fi
  fi

  if command -v notify-send >/dev/null 2>&1 \
     && command -v gdbus >/dev/null 2>&1 \
     && gdbus introspect --session --dest org.freedesktop.Notifications \
                         --object-path /org/freedesktop/Notifications >/dev/null 2>&1; then
    notify-send --urgency=low -i terminal "$last_cmd" 2>/dev/null || printf '\a[ALERT] %s\n' "$last_cmd"
  else
    printf '\a[ALERT] %s\n' "$last_cmd"
  fi
}
EOF

read -r -d '' ALIASES_60_LINUX <<'EOF'
alias ls='ls --color=auto'
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
alias grep='grep --color=auto'
alias egrep='grep -E --color=auto'
alias fgrep='grep -F --color=auto'
alias py='python3'
alias claude="$HOME/.claude/local/claude"

alert() {
  local last_cmd
  last_cmd="$(history 1 | sed -e 's/^[[:space:]]*[0-9]\+[[:space:]]*//; s/[;&|][[:space:]]*alert$//')"
  if command -v notify-send >/dev/null 2>&1 \
     && command -v gdbus >/dev/null 2>&1 \
     && gdbus introspect --session --dest org.freedesktop.Notifications \
                         --object-path /org/freedesktop/Notifications >/dev/null 2>&1; then
    notify-send --urgency=low -i terminal "$last_cmd" 2>/dev/null || printf '\a[ALERT] %s\n' "$last_cmd"
  else
    printf '\a[ALERT] %s\n' "$last_cmd"
  fi
}
EOF

read -r -d '' FZF_70 <<'EOF'
export FZF_DEFAULT_OPTS="
  --height=60%
  --layout=reverse
  --border=rounded
  --margin=1,2
  --preview='bat --style=numbers --color=always --line-range :200 {} || cat {}'
  --preview-window=right:55%:wrap
  --color=dark,hl:underline,hl+:reverse
  --prompt='?? '
  --pointer='?'
  --marker='?'
  --info=inline
  --cycle
  --bind=ctrl-j:down,ctrl-k:up,ctrl-u:preview-up,ctrl-d:preview-down,ctrl-q:abort,tab:toggle+down,shift-tab:toggle+up,?:toggle-preview
  --header='TAB to select • Enter to confirm • Ctrl-J/K to move • ? to toggle preview'
  --multi
"
EOF

read -r -d '' SECRETS_90 <<'EOF'
[ -f "$HOME/.secrets" ] && . "$HOME/.secrets"
EOF

# ----------------------- writer ----------------------
write_file() {
  local path="$1" content="$2"
  if [[ -f "$path" && $FORCE -ne 1 ]]; then
    echo "Skip existing (use --force to overwrite): $path"
    return 0
  fi
  printf "%s\n" "$content" > "$path"
  echo "Wrote: $path"
}

# ----------------------- write files -----------------
write_file "$HOME/.bashrc" "$BASHRC_DISPATCHER"
write_file "$HOME/.bashrc.d/00-lib.sh" "$LIB_00"
write_file "$HOME/.bashrc.d/10-path.sh" "$PATH_10"
write_file "$HOME/.bashrc.d/20-history.sh" "$HIST_20"
write_file "$HOME/.bashrc.d/30-completion.sh" "$COMP_30"
write_file "$HOME/.bashrc.d/40-prompt.sh" "$PROMPT_40"
write_file "$HOME/.bashrc.d/45-direnv.sh" "$DIRENV_45"
write_file "$HOME/.bashrc.d/50-tools-python.sh" "$TOOLS_PY_50"
if is_wsl; then
  write_file "$HOME/.bashrc.d/60-aliases.sh" "$ALIASES_60_WSL"
else
  write_file "$HOME/.bashrc.d/60-aliases.sh" "$ALIASES_60_LINUX"
fi
write_file "$HOME/.bashrc.d/70-fzf.sh" "$FZF_70"
write_file "$HOME/.bashrc.d/90-secrets.sh" "$SECRETS_90"

# ------------------ normalize CRLF -------------------
if have dos2unix; then
  dos2unix -q "$HOME/.bashrc" "$HOME"/.bashrc.d/*.sh || true
else
  sed -i 's/\r$//' "$HOME/.bashrc" || true
  for f in "$HOME"/.bashrc.d/*.sh; do sed -i 's/\r$//' "$f" || true; done
fi

# -------------- optional installs --------------------
if [[ $INSTALL -eq 1 ]]; then
  echo "== Installing missing tools =="

  if have apt; then
    sudo apt update -y
  fi

  # direnv
  if ! have direnv && have apt; then
    echo "Installing direnv..."
    sudo apt install -y direnv || true
  fi

  # pipx (needed for uv if we choose pipx route)
  if ! have pipx && have apt; then
    echo "Installing pipx..."
    sudo apt install -y python3-pip || true
    python3 -m pip install --user pipx || true
    export PATH="$HOME/.local/bin:$PATH"
  fi

  # uv (prefer official installer if available)
  if ! have uv; then
    if curl --version >/dev/null 2>&1; then
      echo "Installing uv via official script..."
      curl -fsSL https://astral.sh/uv/install.sh | sh || true
      # installer usually drops into ~/.local/bin
      export PATH="$HOME/.local/bin:$PATH"
    elif have pipx; then
      echo "Installing uv via pipx..."
      python3 -m pipx install uv || true
    fi
  fi

  # pyenv (optional, skip if you don't want it)
  if ! have pyenv && have apt; then
    echo "Installing pyenv deps (build tools)..."
    sudo apt install -y make build-essential libssl-dev zlib1g-dev \
      libbz2-dev libreadline-dev libsqlite3-dev curl llvm libncursesw5-dev \
      xz-utils tk-dev libxml2-dev libxmlsec1-dev libffi-dev liblzma-dev || true
    if [[ ! -d "$HOME/.pyenv" ]]; then
      git clone https://github.com/pyenv/pyenv.git "$HOME/.pyenv" || true
    fi
  fi

  # libnotify/gdbus for native Linux toasts (harmless on WSL)
  if have apt; then
    sudo apt install -y libnotify-bin dbus-x11 || true
  fi

  echo "== Install step complete =="
fi

# ---------------------- source & msg -----------------
# shellcheck source=/dev/null
. "$HOME/.bashrc"

echo
echo "✅ Modular Bash environment installed."
echo "   Re-run with --force to overwrite, --install to auto-install common tools."
echo "   WSL detected: $(is_wsl && echo yes || echo no)"
echo
echo "Quick checks:"
echo "  type -a uv uvx python pipx nvm | sed -n '1,10p'"
echo "  pynew && pyon && python -V && pyoff"
echo "  sleep 1; alert   # WSL -> Windows toast if BurntToast installed; else bell+text"
echo
echo "Optional (Windows PowerShell 7):"
echo "  Install-Module -Name BurntToast -Scope CurrentUser -Force"
