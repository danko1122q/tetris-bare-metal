# Changelog

All notable changes to Bare Metal Tetris are documented here.

Format: [Version] - Date

---

## [1.0.0] - 2024-12-21

### Initial Release

Complete Tetris game implementation in x86 assembly.

**Features**
- All 7 tetrimino types (I, O, T, S, Z, J, L)
- Infinite rotation (4 orientations)
- Piece movement (left/right arrows)
- Fast drop (down arrow)
- Pause/Resume (ESC)
- Restart game (R)
- Line clearing with gravity
- Score tracking (0-99)
- Bootloader with BIOS disk operations
- VGA mode 3 (80×25 text display)
- Full collision detection
- Random piece generation
- QEMU emulator support
- Makefile build automation

**Limitations**
- No wall kick rotation
- No next piece preview
- No piece hold/swap
- No difficulty levels
- No sound effects
- Single player only

---

## [Unreleased]

### Planned Versions

**v1.0.1 (Planned)**
- Bug fixes and minor improvements
- Performance tweaks

**v0.9.0 (Planned - Enhanced Features)**
- Wall kick rotation system
- Next piece preview window
- Piece hold/swap mechanism
- Score persistence via CMOS
- Progressive difficulty levels
- Sound effects (PC speaker)

**v1.1.0 (Planned - Performance)**
- Assembly code optimization
- Faster collision detection
- Reduced frame timing jitter

**v1.5.0+ (Planned - Future)**
- Ghost piece display
- T-spin detection
- Combo counter
- Extended scoring system
- Multiple color schemes

**v2.0.0 (Planned - Major Changes)**
- Protected mode support
- Advanced graphics (VGA 256-color)
- Multiplayer support

---

**Current Status**: v1.0.0 - Stable Release
