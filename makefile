# RISC-V OS Makefile

# 工具链配置
CROSS_COMPILE = riscv64-unknown-elf-
CC = $(CROSS_COMPILE)gcc
LD = $(CROSS_COMPILE)ld
OBJCOPY = $(CROSS_COMPILE)objcopy
OBJDUMP = $(CROSS_COMPILE)objdump

# 编译选项
CFLAGS = -Wall -Werror -O -fno-omit-frame-pointer -ggdb
CFLAGS += -MD
CFLAGS += -mcmodel=medany
CFLAGS += -ffreestanding -fno-common -nostdlib -mno-relax
CFLAGS += -I.
CFLAGS += -fno-stack-protector
CFLAGS += -fno-pie -no-pie

# 链接选项
LDFLAGS = -z max-page-size=4096

# QEMU配置（单核）
QEMU = qemu-system-riscv64
QEMUOPTS = -machine virt -bios none -kernel kernel.elf -m 128M -smp 1 -nographic
QEMUOPTS += -drive file=fs.img,if=none,format=raw,id=x0
QEMUOPTS += -device virtio-blk-device,drive=x0,bus=virtio-mmio-bus.0

# 源文件
OBJS = \
  kernel/boot/entry.o \
  kernel/boot/start.o \
  kernel/boot/main.o \
  kernel/uart.o \
  kernel/print.o \

# 默认目标
all: kernel.elf

# 内核ELF文件
kernel.elf: $(OBJS) kernel/kernel.ld
	$(LD) $(LDFLAGS) -T kernel/kernel.ld -o kernel.elf $(OBJS)
	$(OBJDUMP) -S kernel.elf > kernel.asm
	$(OBJDUMP) -t kernel.elf | sed '1,/SYMBOL TABLE/d; s/ .* / /; /^$$/d' > kernel.sym

# 汇编文件编译规则
kernel/boot/entry.o: kernel/boot/entry.S
	$(CC) $(CFLAGS) -c $< -o $@

# C文件编译规则
%.o: %.c
	$(CC) $(CFLAGS) -c $< -o $@

# 创建虚拟磁盘镜像
fs.img:
	dd if=/dev/zero of=fs.img bs=1M count=4

# QEMU运行目标
qemu: kernel.elf fs.img
	@echo "Starting QEMU with single core configuration..."
	$(QEMU) $(QEMUOPTS)

# QEMU调试模式
qemu-gdb: kernel.elf fs.img
	@echo "Starting QEMU in debug mode (waiting for GDB)..."
	$(QEMU) $(QEMUOPTS) -S -gdb tcp::1234

# 清理目标
clean:
	rm -f *.tex *.dvi *.idx *.ilg *.ind *.aux *.log *.toc *.bbl *.blg
	rm -f kernel/boot/*.o kernel/boot/*.d
	rm -f kernel/*.o kernel/*.d
	rm -f kernel/fs/*.o kernel/fs/*.d
	rm -f kernel/mm/*.o kernel/mm/*.d
	rm -f kernel/net/*.o kernel/net/*.d
	rm -f kernel/proc/*.o kernel/proc/*.d
	rm -f kernel/trap/*.o kernel/trap/*.d
	rm -f kernel.elf kernel.asm kernel.sym
	rm -f fs.img

.PHONY: all qemu qemu-gdb clean help check-toolchain

# 包含依赖文件
-include $(OBJS:.o=.d)
