# Bare Metal Tetris BIOS-based

A classic Tetris game implementation in pure x86 assembly language that runs directly on bare metal hardware without an operating system.

## Features

- **Classic Tetris Gameplay**: All 7 standard tetrimino types (I, O, T, S, Z, J, L)
- **Infinite Rotation**: All pieces can rotate continuously in all 4 orientations
- **Smooth Movement**: Left/right arrow keys for piece movement
- **Fast Drop**: Down arrow to accelerate piece falling
- **Pause/Resume**: ESC key to pause and resume game
- **Line Clearing**: Automatic line detection and clearing with gravity
- **Score Tracking**: Real-time score display (0-99)
- **Color-Coded Pieces**: Each tetrimino type has its own color
- **Bootable**: Raw disk image format for QEMU or USB

## Controls

| Key | Action |
|-----|--------|
| **←** | Move piece left |
| **→** | Move piece right |
| **↑** | Rotate piece clockwise |
| **↓** | Fast drop (accelerate falling) |
| **ESC** | Pause/Resume game |
| **R** | Restart game |

## Requirements

### Build Tools
- **NASM** - Netwide Assembler
- **dd** - Disk utility (usually pre-installed)

### Runtime
- **QEMU** - x86 emulator for testing
- **x86 compatible hardware** - For bare metal execution (optional)

## Installation

### Ubuntu/Debian
```bash
sudo apt-get update
sudo apt-get install nasm qemu-system-x86
```

### Fedora
```bash
sudo dnf install nasm qemu-system-x86
```

### Arch Linux
```bash
sudo pacman -S nasm qemu-system-x86
```

### macOS
```bash
brew install nasm qemu
```

## Building

### Quick Start
```bash
cd tetris
make && make run
```

### Build Commands
```bash
make              # Build tetris.img
make run          # Run in QEMU
make clean        # Remove build artifacts
make check-deps   # Verify dependencies
make help         # Show all commands
```

## Running

### In QEMU
```bash
make run
# or
qemu-system-i386 -drive file=tetris.img,format=raw,index=0,media=disk
```

**QEMU Controls:**
- Arrow Keys: Move and rotate pieces
- ESC: Pause/Resume
- R: Restart game
- Ctrl+Alt+G: Release mouse
- Ctrl+C: Quit QEMU

