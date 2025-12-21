# Bare Metal Tetris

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

### On Real Hardware

**⚠️ WARNING**: Writing to physical drives can cause data loss. Proceed with extreme caution.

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

## Project Structure

```
tetris/
├── boot.asm              # Bootloader (512-byte boot sector)
├── tetris.asm            # Main game code (~7KB)
├── Makefile              # Build automation
├── LICENSE               # MIT License
├── README.md             # This file
├── CHANGELOG.md          # Version history
├── replit.md             # Technical documentation
├── VERSION               # Version identifier
└── tetris.img            # Compiled disk image (generated)
```

## Technical Details

### Architecture
- **Target**: x86 16-bit real mode
- **Assembler**: NASM (Netwide Assembler)
- **Memory Layout**: Game kernel loaded at 0x8000
- **Video Mode**: 80×25 text mode (VGA mode 3)
- **Video Memory**: Direct writes to 0xB800:0000

### Boot Process
1. BIOS loads boot sector (512 bytes) to 0x7C00
2. Bootloader loads game code (8 sectors) to 0x8000
3. Control transfers to game entry point
4. Game initializes video mode and starts main loop

### Game Mechanics
- **Play Field**: 12 columns × 18 rows
- **Borders**: 2 columns on each side (gray)
- **Fall Delay**: 100 iterations (10 with fast drop)
- **Rotation System**: 4 orientations per piece
- **Random Generation**: Linear Congruential Generator (LCG)
  - Formula: `seed = (seed * 71 + 13) mod 7`
  - Seeded with BIOS system time (INT 0x1A)

### Memory Map
| Address | Size | Description |
|---------|------|-------------|
| 0x7C00 | 512 bytes | Boot sector |
| 0x8000 | ~7 KB | Game kernel |
| 0x9000 | 2 bytes | Fall delay counter |
| 0x9002 | 2 bytes | PRNG seed value |
| 0x9004 | 2 bytes | Current score |
| 0x9006 | 2 bytes | Temporary buffer |
| 0xB800:0000 | 4 KB | Video memory |

## Code Structure

The code is organized into logical sections:

1. **Header**: Copyright and overview
2. **Macros**: Reusable code blocks (sleep, select_brick, clear_screen)
3. **Constants**: Game dimensions and memory addresses
4. **Main Loop**: Game state and piece spawning
5. **Input Handler**: Keyboard processing with collision checks
6. **Collision Detection**: Boundary and overlap validation
7. **Line Clearing**: Row completion and gravity physics
8. **Rendering**: Screen updates and piece drawing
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

- **Boot Time**: < 1 second
- **Frame Rate**: Variable (input-driven, no fixed FPS)
- **Memory Usage**: ~10 KB total
- **CPU Usage**: Minimal (idle waiting for input)

## Known Limitations

- Score limited to 2 digits (0-99)
- No next piece preview window
- No piece hold/swap mechanism
- No difficulty levels or speed increase
- No high score persistence (resets on restart)
- No sound effects
- No wall kicks (rotation fails if blocked)
- Single player only

## Troubleshooting

### Build Issues

**Error: "command not found: nasm"**
```bash
# Install NASM
sudo apt-get install nasm    # Ubuntu/Debian
brew install nasm            # macOS
```

### Runtime Issues

**Game won't boot in QEMU**
- Verify image built: `ls -lh tetris.img`
- Check QEMU version: `qemu-system-i386 --version`

**Controls not responding**
- Ensure keyboard focus is on QEMU window
- Click inside QEMU window
- Press Ctrl+Alt+G to capture/release mouse

**Display garbled or incorrect**
- Check BIOS settings for legacy video support
- Try different emulator (VirtualBox, VMware)

**Game runs too slow**
- Increase CPU allocation in emulator
- Check host system load
- Verify virtualization extensions (VT-x/AMD-V) enabled

**Game runs too fast**
- Edit delay value in source code
- Recompile with adjusted timing

## Development

### Adding New Features
1. **Modify source**: Edit `tetris.asm`
2. **Preserve comments**: Use English comments
3. **Test thoroughly**: Try in QEMU before real hardware
4. **Update documentation**: Modify README and CHANGELOG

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

Contributions are welcome! Guidelines:

### Code Standards
- Write clear, English comments
- Follow existing code style
- Test in QEMU and real hardware
- Keep changes minimal and focused

### Submission Process
1. Fork the repository
2. Create a feature branch
3. Make your changes with clear commit messages
4. Test thoroughly
5. Update documentation
6. Submit pull request

### What to Contribute
- Bug fixes
- Performance improvements
- New features
- Documentation improvements
- Platform support

## License

MIT License with Attribution Requirements

**You MAY:**
- Use for any purpose
- Modify and distribute freely
- Use commercially
- Use privately

**You MUST:**
- Give credit to original author(s)
- Indicate modifications made
- Include copyright notice in distributions

See [LICENSE](LICENSE) file for complete terms.

## Acknowledgments

- **Alexey Pajitnov** - Creator of Tetris (1984)
- **NASM Development Team** - Excellent assembler
- **QEMU Project** - Reliable x86 emulation
- **OSDev Community** - Knowledge resources
- **Tetris Wiki** - Game mechanics reference

## Resources

### Assembly & OS Development
- [OSDev Wiki](https://wiki.osdev.org/) - OS development resource
- [x86 Assembly Guide](https://www.cs.virginia.edu/~evans/cs216/guides/x86.html)
- [NASM Documentation](https://www.nasm.us/docs.php)
- [Intel x86 Reference](https://www.intel.com/content/www/us/en/developer/articles/technical/intel-sdm.html)

### Tetris Resources
- [Tetris Wiki](https://tetris.wiki/) - Complete Tetris documentation
- [Tetris Guidelines](https://tetris.wiki/Tetris_Guideline) - Official rules
- [SRS Rotation System](https://tetris.wiki/Super_Rotation_System)

### Tools
- [QEMU Documentation](https://www.qemu.org/)
- [GDB Manual](https://sourceware.org/gdb/documentation/)

## FAQ

**Q: Can I use this code in my project?**
A: Yes! Just give proper attribution and follow the MIT license terms.

**Q: Will this damage my computer?**
A: No. QEMU is completely safe. On real hardware, follow USB instructions carefully.

**Q: Can I add multiplayer?**
A: Possible but challenging. Would require significant rewrites for input handling.

**Q: Why is the score limited to 99?**
A: Current implementation uses 2-digit display. Can be extended by modifying `update_score_display`.

**Q: Can this run on modern UEFI systems?**
A: Legacy boot mode required. Most UEFI systems support this via "CSM" or "Legacy Boot".

**Q: How do I modify tetrimino shapes?**
A: Edit the `bricks:` data section. Each piece is a 16-bit pattern for a 4×4 grid.

## Support

For issues, questions, or suggestions:
1. Check this README and troubleshooting section
2. Review existing issues on the repository
3. Open a new issue with detailed information
4. Include system specs, error messages, and steps to reproduce

## Version

**Current Version**: 1.0.0 (Stable Release - 2024-12-21)

See [CHANGELOG.md](CHANGELOG.md) for version history.

---

**Made with ❤️ in pure x86 Assembly**

*No operating system required. No frameworks. Just pure, bare metal code.*
