# cb018 dotfiles

My modular Bash environment, WSL-aware alerts, and Python (uv-first) helpers.

## What you get
- Modular `~/.bashrc.d` with idempotent PATH + double-source guard
- WSL-aware `alert()` (Windows toast via pwsh/BurntToast; Linux notify-send; console fallback)
- Python workflow: uv helpers (`pynew`, `pysync`, `pyon`, `pyoff`)
- Optional: direnv, pyenv, nvm, Linuxbrew, cargo—safely guarded
- CRLF normalization to avoid Windows paste issues

## Install (fresh machine)
```bash
git clone <YOUR_URL> ~/dotfiles
cd ~/dotfiles
./install.sh --force --install
# open a NEW shell, then:
type alert; sleep 1; alert
pynew && pyon && python -V && pyoff
