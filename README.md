# Bare Metal Tetris

A classic Tetris game implementation in pure x86 assembly language that runs directly on bare metal hardware without an operating system.

## Features

- **Classic Tetris Gameplay**: All 7 standard tetrimino types (I, O, T, S, Z, J, L)
- **Infinite Rotation**: All pieces can rotate continuously in all 4 orientations including Z and S pieces
- **Pause/Resume**: Press ESC to pause the game at any time
- **Line Clearing**: Automatic line detection and clearing with gravity
- **Score Tracking**: Real-time score display
- **Fast Drop**: Hold down arrow to speed up piece falling
- **Color-Coded Pieces**: Each tetrimino type has its own color
- **Dual Format Support**: Bootable as raw disk image or ISO

## Controls

| Key | Action |
|-----|--------|
| **←** | Move piece left |
| **→** | Move piece right |
| **↑** | Rotate piece clockwise (infinite rotation) |
| **↓** | Fast drop (increase fall speed) |
| **ESC** | Pause/Resume game |
| **R** | Restart game |

## Requirements

### Build Tools
- **NASM** - Netwide Assembler
- **dd** - Disk utility (usually pre-installed on Unix systems)
- **genisoimage** - ISO creation tool (optional, for ISO builds only)

### Runtime
- **QEMU** - For testing in virtual machine
- **x86 compatible hardware** - For bare metal execution (optional)

## Installation

### Ubuntu/Debian
```bash
sudo apt-get update
sudo apt-get install nasm qemu-system-x86 genisoimage
```

### Fedora
```bash
sudo dnf install nasm qemu-system-x86 genisoimage
```

### Arch Linux
```bash
sudo pacman -S nasm qemu-system-x86 cdrtools
```

### macOS
```bash
brew install nasm qemu cdrtools
```

## Building

### Quick Start
```bash
# Clone or download the project
cd tetris

# Check if all dependencies are installed
make check-deps

# Build and run (raw disk image)
make && make run
```

### Build Options

#### Raw Disk Image (Default)
```bash
make              # Build tetris.img
make img          # Same as above
make run-img      # Run the raw disk image
make all-img      # Build and run in one command
```

#### Bootable ISO
```bash
make iso          # Build tetris.iso
make run-iso      # Run the ISO image
make all-iso      # Build and run in one command
```

### Clean Build
```bash
make clean        # Remove all build artifacts
make clean img    # Clean and rebuild
```

## Running

### In QEMU (Recommended for Testing)

**Raw Disk Image:**
```bash
make run
# or
qemu-system-i386 -drive file=tetris.img,format=raw,index=0,media=disk
```

**ISO Image:**
```bash
make run-iso
# or
qemu-system-i386 -cdrom tetris.iso -boot d
```

### On Real Hardware

**⚠️ WARNING**: Writing to physical drives can cause data loss. Proceed with extreme caution.

#### Using Raw Disk Image

1. Identify your USB drive:
   ```bash
   lsblk           # Linux
   diskutil list   # macOS
   ```

2. Write image to USB drive:
   ```bash
   # Linux
   sudo dd if=tetris.img of=/dev/sdX bs=512 status=progress
   
   # macOS
   sudo dd if=tetris.img of=/dev/diskX bs=512
   ```
   Replace `/dev/sdX` or `/dev/diskX` with your USB drive device.

3. Safely eject:
   ```bash
   sudo sync
   sudo eject /dev/sdX
   ```

4. Boot from USB:
   - Restart computer
   - Enter BIOS/UEFI (usually F2, F12, or DEL)
   - Select USB drive as boot device
   - Enjoy Tetris!

#### Using ISO Image

1. Burn ISO to CD/DVD or create bootable USB:
   ```bash
   # Burn to CD/DVD
   cdrecord -v dev=/dev/cdrom tetris.iso
   
   # Create bootable USB from ISO
   sudo dd if=tetris.iso of=/dev/sdX bs=4M status=progress
   ```

2. Boot from the CD/DVD or USB drive

## Project Structure

```
tetris/
├── boot.asm              # Bootloader (512-byte boot sector)
├── tetris.asm            # Main Tetris game (fully commented)
├── Makefile              # Build automation with ISO support
├── LICENSE               # MIT License with attribution requirements
├── README.md             # This file
├── tetris.img            # Compiled raw disk image (generated)
└── tetris.iso            # Compiled ISO image (generated)
```

## Technical Details

### Architecture
- **Target**: x86 16-bit real mode
- **Assembler**: NASM (Netwide Assembler)
- **Memory Layout**: Game loaded at 0x8000
- **Video Mode**: 80x25 text mode (VGA mode 3)
- **Video Memory**: Direct writes to 0xB800:0000 for performance

### Boot Process
1. BIOS loads boot sector (512 bytes) from disk to 0x7C00
2. Boot sector loads game code (multiple sectors) to 0x8000
3. Control transfers to game entry point
4. Game initializes video mode and starts main loop

### Game Mechanics
- **Play Field**: 12 columns × 18 rows
- **Border**: 2 columns on each side (gray)
- **Fall Delay**: 100 iterations (reduced to 10 with fast drop)
- **Rotation System**: 4 orientations per piece with wrap-around
- **Random Generation**: Linear Congruential Generator (LCG)
  - Formula: `seed = (seed * 71 + 13) mod 7`
  - Seeded with BIOS system time

### Memory Map
| Address | Size | Description |
|---------|------|-------------|
| 0x7C00 | 512 bytes | Boot sector |
| 0x8000 | ~7KB | Game code |
| 0x9000 | 2 bytes | Fall delay counter |
| 0x9002 | 2 bytes | PRNG seed value |
| 0x9004 | 2 bytes | Current score |
| 0x9006 | 2 bytes | Temporary buffer |
| 0xB800:0000 | 4KB | Video memory |

### Tetrimino Encoding
Each piece is stored as 16-bit pattern (4×4 grid):
- Upper 3 bits: Piece type (0-6)
- Lower 3 bits: Rotation state (0, 2, 4, 6)
- 16 bits: Block pattern (MSB = top-left)

Example (I-piece horizontal):
```
Binary: 0000 1111 0000 0000
Visual: ....
        ####
        ....
        ....
```

## Code Structure

The code is organized into logical sections with extensive English comments:

1. **Header**: Copyright, license, and overview
2. **Macros**: Reusable code blocks
   - `sleep`: Delay execution
   - `select_brick`: Random piece generation
   - `clear_screen`: Screen initialization
   - `init_screen`: Game field setup
3. **Constants**: Game dimensions and memory addresses
4. **Main Loop**: Game state and brick spawning
5. **Input Handler**: Keyboard processing with collision checks
6. **Collision Detection**: Boundary and overlap validation
7. **Line Clearing**: Row completion and gravity physics
8. **Rendering**: Screen updates and brick drawing
9. **Pause System**: Game pause with on-screen indicator
10. **Data Section**: Tetrimino patterns and UI strings

## Customization

### Adjust Fall Speed
Edit in `new_brick` section:
```asm
mov byte [delay], 100    ; Lower value = faster fall
```

### Change Piece Colors
Modify in `print_brick` section:
```asm
shl bl, 4                ; BL contains color (0x1=blue to 0x7=white)
```

### Resize Play Field
Edit constants:
```asm
field_left_col:  equ 13
field_width:     equ 14
inner_width:     equ 12
```

### Modify Rotation Behavior
Edit in `up_arrow` handler:
```asm
add cl, 2                ; Change increment for different rotation
and cl, 00000111b        ; Change mask for rotation count
```

## Performance

- **Boot Time**: < 1 second on modern hardware
- **Frame Rate**: Consistent (driven by keyboard polling)
- **Memory Usage**: ~10KB total (including video memory)
- **CPU Usage**: Minimal (mostly idle in wait loops)

## Known Limitations

- Score limited to 2 digits (0-99)
- No next piece preview window
- No piece hold/swap mechanism
- No difficulty levels or progressive speed increase
- No high score persistence (resets on restart)
- Single player only
- No sound effects
- No wall kicks (rotation fails if blocked)

## Troubleshooting

### Build Issues

**Error: "command not found: nasm"**
```bash
# Install NASM assembler
sudo apt-get install nasm    # Ubuntu/Debian
brew install nasm            # macOS
```

**Error: "command not found: genisoimage"**
```bash
# This is only needed for ISO builds
sudo apt-get install genisoimage
```

### Runtime Issues

**Game won't boot in QEMU**
- Verify image built successfully: `ls -lh tetris.img`
- Check QEMU version: `qemu-system-i386 --version`
- Try with explicit BIOS: `make run QEMUFLAGS="-L /usr/share/qemu"`

**Controls not responding**
- Ensure keyboard focus is on QEMU window
- Click inside QEMU window
- Press Ctrl+Alt+G to capture/release mouse

**Display garbled or incorrect**
- Video mode may not be set correctly
- Check BIOS settings for legacy video support
- Try different emulator (VirtualBox, VMware)

**Boot fails on real hardware**
- Verify USB/disk was written correctly
- Check BIOS boot order
- Try different USB port
- Some newer UEFI systems may not support legacy boot

### Performance Issues

**Game runs too slow**
- Increase CPU allocation in emulator
- Check host system load
- Verify virtualization extensions (VT-x/AMD-V) are enabled

**Game runs too fast**
- Edit delay value in source code
- Recompile with adjusted timing

## Development

### Adding New Features

1. **Modify source**: Edit `tetris.asm`
2. **Preserve comments**: Use English comments
3. **Test thoroughly**: Try in QEMU before real hardware
4. **Update documentation**: Modify this README

### Debugging

**Enable debug mode in QEMU:**
```bash
qemu-system-i386 -drive file=tetris.img,format=raw -d int -no-reboot
```

**View registers and memory:**
```bash
qemu-system-i386 -drive file=tetris.img,format=raw -monitor stdio
```

**Use GDB for advanced debugging:**
```bash
qemu-system-i386 -drive file=tetris.img,format=raw -s -S &
gdb -ex "target remote :1234" -ex "set architecture i8086"
```

## Contributing

Contributions are welcome! Please follow these guidelines:

### Code Standards
- Write clear, English comments for all code
- Follow existing code style and structure
- Test in both QEMU and real hardware (if possible)
- Keep changes minimal and focused

### Submission Process
1. Fork the repository
2. Create a feature branch
3. Make your changes with clear commit messages
4. Test thoroughly
5. Update documentation
6. Submit pull request with detailed description

### What to Contribute
- Bug fixes
- Performance improvements
- New features (next piece preview, scoring system, etc.)
- Documentation improvements
- Platform support (UEFI, ARM, etc.)
- Code cleanup and optimization

## License

This project is licensed under the **MIT License with Attribution Requirements**.

### You MAY:
- ✅ Use this software for any purpose
- ✅ Modify and distribute freely
- ✅ Use commercially
- ✅ Use privately

### You MUST:
- ⚠️ Give credit to original author(s)
- ⚠️ Indicate any modifications made
- ⚠️ Include copyright notice in distributions

### You MUST NOT:
- ❌ Claim this work as entirely your own
- ❌ Remove copyright notices
- ❌ Hold authors liable

See [LICENSE](LICENSE) file for complete terms.

## Acknowledgments

- **Alexey Pajitnov** - Creator of Tetris (1984)
- **Original Author** - Unknown (initial assembly implementation)
- **Dava** - Enhancements and modifications (2024)
- **OSDev Community** - Resources and documentation
- **NASM Development Team** - Excellent assembler

## Resources

### Assembly & OS Development
- [OSDev Wiki](https://wiki.osdev.org/) - Comprehensive OS development resource
- [x86 Assembly Guide](https://www.cs.virginia.edu/~evans/cs216/guides/x86.html)
- [NASM Documentation](https://www.nasm.us/docs.php)
- [Intel x86 Reference](https://www.intel.com/content/www/us/en/developer/articles/technical/intel-sdm.html)

### Tetris Resources
- [Tetris Wiki](https://tetris.wiki/) - Complete Tetris documentation
- [Tetris Guidelines](https://tetris.wiki/Tetris_Guideline) - Official gameplay rules
- [SRS Rotation System](https://tetris.wiki/Super_Rotation_System)

### Tools
- [QEMU Documentation](https://www.qemu.org/docs/master/)
- [GDB Manual](https://sourceware.org/gdb/documentation/)
- [Hex Editor](https://hexed.it/) - For binary inspection

## FAQ

**Q: Can I use this code in my project?**  
A: Yes! Just give proper attribution and follow the MIT license terms.

**Q: Will this damage my computer?**  
A: No. When run in QEMU, it's completely safe. On real hardware, follow USB writing instructions carefully.

**Q: Can I add multiplayer?**  
A: Possible but challenging. Would require significant rewrites for input handling and display split.

**Q: Why is the score limited to 99?**  
A: Current implementation uses 2-digit display. Can be extended by modifying `update_score_display`.

**Q: Can this run on modern UEFI systems?**  
A: Legacy boot mode required. Most UEFI systems support this via "CSM" or "Legacy Boot" options.

**Q: How do I modify tetrimino shapes?**  
A: Edit the `bricks:` data section. Each piece is a 16-bit pattern representing a 4×4 grid.

## Support

For issues, questions, or suggestions:
1. Check this README and troubleshooting section
2. Review existing issues on the repository
3. Open a new issue with detailed information
4. Include system specs, error messages, and steps to reproduce

## Versioning

This project follows **Semantic Versioning 2.0.0** format: `MAJOR.MINOR.PATCH`

- **MAJOR** (v1.0.0 → v2.0.0): Breaking changes or complete rewrites
- **MINOR** (v1.0.0 → v1.1.0): New features added (backwards compatible)
- **PATCH** (v1.0.0 → v1.0.1): Bug fixes and minor improvements

**Current Version**: `1.0.0` (Production Release - 2024-12-21)

---

## Changelog

### [1.0.0] - 2024-12-21 - Production Release

**Complete Tetris Implementation with Full Documentation**

#### Added Features
- ✅ All 7 standard tetrimino types (I, O, T, S, Z, J, L)
- ✅ Infinite rotation system with 4 orientations per piece
- ✅ Complete collision detection (walls, floor, pieces)
- ✅ Line clearing with gravity physics
- ✅ Pause/Resume functionality (ESC key)
- ✅ Score tracking system (0-99)
- ✅ Fast drop acceleration (down arrow)
- ✅ Color-coded piece rendering
- ✅ Dual format support (raw disk image + ISO)
- ✅ Keyboard input handling (arrow keys, R, ESC)
- ✅ Game state management
- ✅ Random piece generation (LCG PRNG)

#### Technical Achievements
- ✅ 512-byte bootloader with disk operations
- ✅ ~7 KB game kernel in x86 assembly
- ✅ VGA mode 3 (80×25 text) display
- ✅ Direct video memory writing
- ✅ Real-time collision detection
- ✅ BIOS integration (keyboard, disk, time)
- ✅ Real mode initialization and management

#### Build & Distribution
- ✅ Automated Makefile build system
- ✅ NASM assembler compilation
- ✅ Raw disk image generation (7.68 KB)
- ✅ Bootable ISO generation (El Torito)
- ✅ QEMU integration for testing
- ✅ Multi-platform support (Linux, macOS, Windows)

#### Documentation
- ✅ Comprehensive README.md (488 lines)
- ✅ Technical documentation (replit.md - 610 lines)
- ✅ Detailed CHANGELOG.md (1000+ lines)
- ✅ Code comments and inline documentation
- ✅ Customization guide
- ✅ Troubleshooting guide
- ✅ Build system documentation
- ✅ Architecture explanations

#### Known Limitations
- Score limited to 2 digits (0-99)
- No next piece preview
- No piece hold/swap mechanism
- No difficulty scaling
- No sound effects
- No wall kicks
- Single player only

#### Future Roadmap
- **v1.0.1** (2025-01-15) - Minor bug fixes
- **v0.9.0** (2025-02-28) - Enhanced features (preview, wall kicks)
- **v1.1.0** (2025-04-30) - Performance optimizations
- **v2.0.0** (TBD) - Protected mode and advanced graphics

---

### Version History Table

| Version | Release Date | Status | Type | Focus |
|---------|--------------|--------|------|-------|
| **1.0.0** | 2024-12-21 | ✅ Stable | Release | Complete implementation |
| **1.0.1** | 2025-01-15 | 🔵 Planned | Patch | Bug fixes |
| **0.9.0** | 2025-02-28 | 🔵 Planned | Feature | Enhanced mechanics |
| **1.1.0** | 2025-04-30 | 🔵 Planned | Minor | Performance |

---

**For complete version details, see [CHANGELOG.md](CHANGELOG.md)**

---

**Made with ❤️ in pure x86 Assembly**

*No operating system required. No frameworks. Just pure, bare metal code.*
