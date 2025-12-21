# ============================================================================
# Makefile for Bare Metal Tetris
# ============================================================================
# Build system supporting both raw disk image and ISO formats
# 
# Targets:
#   make           - Build raw disk image (default)
#   make img       - Build raw disk image
#   make iso       - Build bootable ISO image
#   make run       - Run raw disk image in QEMU (default)
#   make run-img   - Run raw disk image in QEMU
#   make run-iso   - Run ISO image in QEMU
#   make all-iso   - Build and run ISO
#   make all-img   - Build and run raw image
#   make clean     - Remove all build artifacts
#   make help      - Show this help message
# ============================================================================

# ============================================================================
# Configuration
# ============================================================================

# Assembler
ASM = nasm
ASMFLAGS = -f bin

# Emulator
QEMU = qemu-system-i386
QEMU_IMG_FLAGS = -drive file=tetris.img,format=raw,index=0,media=disk
QEMU_ISO_FLAGS = -cdrom tetris.iso -boot d

# ISO tools
MKISOFS = genisoimage
MKISOFS_FLAGS = -R -b boot.img -no-emul-boot -boot-load-size 4 -o

# Source files
BOOT_SRC = boot.asm
TETRIS_SRC = tetris.asm

# Output files
BOOT_BIN = boot.bin
TETRIS_BIN = tetris.bin
IMG_OUTPUT = tetris.img
ISO_OUTPUT = tetris.iso
TEMP_IMG = temp.img
ISO_DIR = iso_root

# Build parameters
SECTOR_SIZE = 512
SECTOR_COUNT = 15

# ============================================================================
# Color output (optional, for better readability)
# ============================================================================

RED = \033[0;31m
GREEN = \033[0;32m
YELLOW = \033[0;33m
BLUE = \033[0;34m
NC = \033[0m # No Color

# ============================================================================
# Phony targets
# ============================================================================

.PHONY: all img iso run run-img run-iso all-img all-iso clean help check-deps

# ============================================================================
# Default target
# ============================================================================

all: img

# ============================================================================
# Build targets
# ============================================================================

# Build raw disk image
img: tetris.img

tetris.img: $(BOOT_SRC) $(TETRIS_SRC)
	@echo "$(BLUE)==> Building raw disk image...$(NC)"
	@echo "$(YELLOW)[1/5]$(NC) Assembling bootloader..."
	$(ASM) $(ASMFLAGS) $(BOOT_SRC) -o $(BOOT_BIN)
	@echo "$(YELLOW)[2/5]$(NC) Assembling Tetris game..."
	$(ASM) $(ASMFLAGS) $(TETRIS_SRC) -o $(TETRIS_BIN)
	@echo "$(YELLOW)[3/5]$(NC) Combining binaries..."
	cat $(BOOT_BIN) $(TETRIS_BIN) > $(TEMP_IMG)
	@echo "$(YELLOW)[4/5]$(NC) Padding to $(SECTOR_COUNT) sectors..."
	dd if=/dev/zero bs=$(SECTOR_SIZE) count=$(SECTOR_COUNT) >> $(TEMP_IMG) 2>/dev/null
	@echo "$(YELLOW)[5/5]$(NC) Creating final image..."
	dd if=$(TEMP_IMG) of=$(IMG_OUTPUT) bs=$(SECTOR_SIZE) count=$(SECTOR_COUNT) 2>/dev/null
	@rm -f $(BOOT_BIN) $(TETRIS_BIN) $(TEMP_IMG)
	@echo "$(GREEN)✓ Build complete: $(IMG_OUTPUT)$(NC)"
	@ls -lh $(IMG_OUTPUT)

# Build bootable ISO image
iso: tetris.iso

tetris.iso: $(BOOT_SRC) $(TETRIS_SRC)
	@echo "$(BLUE)==> Building bootable ISO image...$(NC)"
	@echo "$(YELLOW)[1/6]$(NC) Checking dependencies..."
	@command -v $(MKISOFS) >/dev/null 2>&1 || \
		(echo "$(RED)Error: $(MKISOFS) not found. Install with:$(NC)"; \
		 echo "  Ubuntu/Debian: sudo apt-get install genisoimage"; \
		 echo "  Fedora: sudo dnf install genisoimage"; \
		 echo "  macOS: brew install cdrtools"; \
		 exit 1)
	@echo "$(YELLOW)[2/6]$(NC) Assembling bootloader..."
	$(ASM) $(ASMFLAGS) $(BOOT_SRC) -o $(BOOT_BIN)
	@echo "$(YELLOW)[3/6]$(NC) Assembling Tetris game..."
	$(ASM) $(ASMFLAGS) $(TETRIS_SRC) -o $(TETRIS_BIN)
	@echo "$(YELLOW)[4/6]$(NC) Creating temporary disk image..."
	cat $(BOOT_BIN) $(TETRIS_BIN) > $(TEMP_IMG)
	dd if=/dev/zero bs=$(SECTOR_SIZE) count=$(SECTOR_COUNT) >> $(TEMP_IMG) 2>/dev/null
	dd if=$(TEMP_IMG) of=boot.img bs=$(SECTOR_SIZE) count=$(SECTOR_COUNT) 2>/dev/null
	@echo "$(YELLOW)[5/6]$(NC) Creating ISO directory structure..."
	@mkdir -p $(ISO_DIR)
	@mv boot.img $(ISO_DIR)/
	@echo "$(YELLOW)[6/6]$(NC) Generating ISO image..."
	$(MKISOFS) $(MKISOFS_FLAGS) $(ISO_OUTPUT) $(ISO_DIR)
	@rm -rf $(ISO_DIR) $(BOOT_BIN) $(TETRIS_BIN) $(TEMP_IMG)
	@echo "$(GREEN)✓ Build complete: $(ISO_OUTPUT)$(NC)"
	@ls -lh $(ISO_OUTPUT)

# ============================================================================
# Run targets
# ============================================================================

# Default run target (raw image)
run: run-img

# Run raw disk image in QEMU
run-img: tetris.img
	@echo "$(BLUE)==> Starting QEMU with raw disk image...$(NC)"
	@echo "$(YELLOW)Controls:$(NC)"
	@echo "  Arrow keys: Move/Rotate"
	@echo "  ESC: Pause"
	@echo "  R: Restart"
	@echo "  Ctrl+Alt+G: Release mouse"
	@echo "  Ctrl+C: Quit QEMU"
	@echo ""
	$(QEMU) $(QEMU_IMG_FLAGS)

# Run ISO image in QEMU
run-iso: tetris.iso
	@echo "$(BLUE)==> Starting QEMU with ISO image...$(NC)"
	@echo "$(YELLOW)Controls:$(NC)"
	@echo "  Arrow keys: Move/Rotate"
	@echo "  ESC: Pause"
	@echo "  R: Restart"
	@echo "  Ctrl+Alt+G: Release mouse"
	@echo "  Ctrl+C: Quit QEMU"
	@echo ""
	$(QEMU) $(QEMU_ISO_FLAGS)

# ============================================================================
# Combined targets
# ============================================================================

# Build and run raw image
all-img: img run-img

# Build and run ISO
all-iso: iso run-iso

# ============================================================================
# Utility targets
# ============================================================================

# Check dependencies
check-deps:
	@echo "$(BLUE)Checking dependencies...$(NC)"
	@command -v $(ASM) >/dev/null 2>&1 && \
		echo "$(GREEN)✓ NASM found$(NC)" || \
		echo "$(RED)✗ NASM not found$(NC)"
	@command -v $(QEMU) >/dev/null 2>&1 && \
		echo "$(GREEN)✓ QEMU found$(NC)" || \
		echo "$(RED)✗ QEMU not found$(NC)"
	@command -v $(MKISOFS) >/dev/null 2>&1 && \
		echo "$(GREEN)✓ genisoimage found$(NC)" || \
		echo "$(YELLOW)⚠ genisoimage not found (needed for ISO builds)$(NC)"
	@command -v dd >/dev/null 2>&1 && \
		echo "$(GREEN)✓ dd found$(NC)" || \
		echo "$(RED)✗ dd not found$(NC)"

# Clean all build artifacts
clean:
	@echo "$(BLUE)Cleaning build artifacts...$(NC)"
	@rm -f $(IMG_OUTPUT) $(ISO_OUTPUT)
	@rm -f $(BOOT_BIN) $(TETRIS_BIN) $(TEMP_IMG)
	@rm -f boot.img
	@rm -rf $(ISO_DIR)
	@echo "$(GREEN)✓ Clean complete$(NC)"

# Show help message
help:
	@echo "$(BLUE)╔════════════════════════════════════════════════════════╗$(NC)"
	@echo "$(BLUE)║     Bare Metal Tetris - Build System v1.0             ║$(NC)"
	@echo "$(BLUE)╚════════════════════════════════════════════════════════╝$(NC)"
	@echo ""
	@echo "$(YELLOW)Build Targets:$(NC)"
	@echo "  $(GREEN)make$(NC) / $(GREEN)make img$(NC)     Build raw disk image (default)"
	@echo "  $(GREEN)make iso$(NC)           Build bootable ISO image"
	@echo ""
	@echo "$(YELLOW)Run Targets:$(NC)"
	@echo "  $(GREEN)make run$(NC)           Run raw disk image in QEMU (default)"
	@echo "  $(GREEN)make run-img$(NC)       Run raw disk image in QEMU"
	@echo "  $(GREEN)make run-iso$(NC)       Run ISO image in QEMU"
	@echo ""
	@echo "$(YELLOW)Combined Targets:$(NC)"
	@echo "  $(GREEN)make all-img$(NC)       Build and run raw disk image"
	@echo "  $(GREEN)make all-iso$(NC)       Build and run ISO image"
	@echo ""
	@echo "$(YELLOW)Utility Targets:$(NC)"
	@echo "  $(GREEN)make clean$(NC)         Remove all build artifacts"
	@echo "  $(GREEN)make check-deps$(NC)    Check if required tools are installed"
	@echo "  $(GREEN)make help$(NC)          Show this help message"
	@echo ""
	@echo "$(YELLOW)Requirements:$(NC)"
	@echo "  - NASM assembler"
	@echo "  - QEMU emulator"
	@echo "  - dd utility"
	@echo "  - genisoimage (for ISO builds only)"
	@echo ""
	@echo "$(YELLOW)Installation:$(NC)"
	@echo "  Ubuntu/Debian: sudo apt-get install nasm qemu-system-x86 genisoimage"
	@echo "  Fedora:        sudo dnf install nasm qemu-system-x86 genisoimage"
	@echo "  macOS:         brew install nasm qemu cdrtools"
	@echo ""
	@echo "$(YELLOW)Examples:$(NC)"
	@echo "  $(GREEN)make && make run$(NC)    Quick build and test"
	@echo "  $(GREEN)make all-iso$(NC)        Build and run ISO version"
	@echo "  $(GREEN)make clean img$(NC)      Clean rebuild"
	@echo ""

# ============================================================================
# Debug target (show variables)
# ============================================================================

debug:
	@echo "$(BLUE)Build Configuration:$(NC)"
	@echo "  ASM         = $(ASM)"
	@echo "  QEMU        = $(QEMU)"
	@echo "  MKISOFS     = $(MKISOFS)"
	@echo "  BOOT_SRC    = $(BOOT_SRC)"
	@echo "  TETRIS_SRC  = $(TETRIS_SRC)"
	@echo "  IMG_OUTPUT  = $(IMG_OUTPUT)"
	@echo "  ISO_OUTPUT  = $(ISO_OUTPUT)"
	@echo "  SECTOR_SIZE = $(SECTOR_SIZE)"
	@echo "  SECTOR_CNT  = $(SECTOR_COUNT)"
