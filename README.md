# 🧠 Dotfiles

A **modular Bash environment** tailored for development across **Linux and WSL**, designed for clean reproducibility, idempotent PATH management, and seamless integration with modern dev tools like **uv**, **pyenv**, **nvm**, and **direnv**.

---

## 🚀 Features

### 🏗️ Modular `.bashrc`
- Structured into logical layers under `~/.bashrc.d/` for clarity and maintainability
- Guarded against double-sourcing and CRLF line-ending issues
- Clean, colorized prompt with optional [oh-my-posh](https://ohmyposh.dev) integration

### 🛤️ Smart PATH Management
- No duplicates or reordering side effects
- Automatically includes `brew`, `cargo`, `nvm`, and `uv` when available

### 🐍 Python Workflow (uv-first)
- `pynew` — Create a `.venv` with uv
- `pysync` — Sync from `pyproject.toml` or `requirements.txt`
- `pyon` / `pyoff` — Quickly activate/deactivate environments
- Optional `pyenv` and `pipx` integration

### 🔔 Cross-Platform Notifications
- `alert` works everywhere:
  - ✅ **WSL** → Windows toast via PowerShell 7 + BurntToast module
  - ✅ **Linux desktop** → native `notify-send` toasts
  - ✅ **Headless** → terminal bell + `[ALERT]` message
- Automatically detects environment and uses the best available notifier

### 🔒 Secure Secrets Handling
- Loads keys (like `OPENAI_API_KEY`) from `~/.secrets`, not `.bashrc`
- `.secrets` is ignored by Git by default

### 🔧 Optional Tool Integration
- `direnv`, `pyenv`, `nvm`, `brew`, `cargo`, `fzf` — all safely checked and loaded if present
- Compatible with WSL, Ubuntu, Debian, and most developer Linux environments

---

## 📦 Installation

### 🆕 Fresh Install

```bash
git clone https://github.com/pl018/dotfiles.git ~/dotfiles
cd ~/dotfiles
make reinstall
```

### ✅ Verify Installation

```bash
# Test core functionality
type alert; sleep 1; alert
pynew && pyon && python -V && pyoff
```

### 🔄 Update Existing Installation

```bash
cd ~/dotfiles
make update
```

### 🗑️ Uninstall

```bash
rm -rf ~/dotfiles
```

---

## 🧪 Quick Checks

```bash
# Check tool availability
type -a uv uvx python pipx nvm | sed -n '1,10p'

# Test Python workflow
pynew && pyon && python -V && pyoff

# Test notifications
sleep 1; alert   # WSL → Windows toast if BurntToast installed; else bell+text
```

### Make targets

```bash
make install        # apply config
make reinstall      # apply + install missing tools
make update         # git pull + force apply
make lint           # shellcheck all scripts
make check-eol      # verify LF line endings
make fix-eol        # convert CRLF->LF
make deps           # install shellcheck + dos2unix
make bootstrap      # clone + install dotfiles
```

### 🔧 Development Setup

The repository includes automated quality checks:

- **Pre-commit hook**: Automatically runs shellcheck on staged `.sh` files
- **CI/CD**: GitHub Actions runs shellcheck on all pushes and PRs
- **Make targets**: Local automation for common tasks

To set up the pre-commit hook in a new repository:
```bash
cp hooks/pre-commit .git/hooks/pre-commit
chmod +x .git/hooks/pre-commit
```

### 📁 Project Structure

```
dotfiles/
├── .github/workflows/lint.yml    # CI/CD automation
├── hooks/pre-commit              # Pre-commit hook template
├── scripts/setup_mod_bash.sh     # Main setup script
├── install.sh                    # Installation entry point
├── update.sh                     # Update script
├── Makefile                      # Development automation
├── .gitattributes                # Git configuration
├── .editorconfig                 # Editor configuration
└── README.md                     # This documentation
```

---

## 🔧 Optional Setup

### 🪟 Windows PowerShell 7 (for WSL notifications)

```powershell
Install-Module -Name BurntToast -Scope CurrentUser -Force
```

### 🔐 Secrets Configuration

Create `~/.secrets` for keys and private exports:

```bash
# ~/.secrets
export OPENAI_API_KEY="sk-..."
export GOOGLE_API_KEY="..."

# Set proper permissions
chmod 600 ~/.secrets
```

---

## 📚 What's Included

- **Modular bash configuration** with clean separation of concerns
- **WSL-aware notifications** that work across Windows and Linux
- **Python development workflow** optimized for `uv`
- **Smart PATH management** without duplicates or side effects
- **Secure secrets handling** with proper file permissions
- **Optional tool integration** for modern development environments
- **Automated quality checks** with pre-commit hooks and CI/CD
- **Development automation** with comprehensive Make targets
- **Cross-platform compatibility** with support for Linux, WSL, and macOS
