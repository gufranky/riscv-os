# 2025/9/10 最小系统

## 系统设计部分

## 架构设计说明

本最小 RISC-V 操作系统采用了分层架构设计，简单完成了最小系统包装，主要包括以下几个层次，为后续发展提供了些许框架：

### 1. 硬件抽象层

- **UART 驱动**：提供串口通信功能，实现基本的字符输入输出
- **内存管理**：通过链接脚本定义内存布局，管理代码段、数据段、BSS段
- **特权级管理**：实现从 Machine 模式到 Supervisor 模式的切换

### 2. 内核启动层

- **引导程序**：`entry.S` 负责设置栈空间和跳转到 C 代码
- **初始化程序**：`start.c` 完成特权级切换和 PMP 配置
- **主程序**：`main.c` 执行内核主逻辑

### 3. 系统服务层

- **打印服务**：格式化输出功能，支持字符串和整数打印
- **基础类型定义**：提供标准的数据类型定义

### 目录结构设计

```
├── include/          # 头文件目录
│   ├── print.h      # 打印服务接口
│   ├── riscv.h      # RISC-V 架构相关定义
│   └── types.h      # 基础数据类型定义
├── kernel/          # 内核代码目录
│   ├── boot/        # 启动相关代码
│   │   ├── entry.S  # 汇编启动代码
│   │   ├── start.c  # C 启动代码
│   │   └── main.c   # 主程序
│   ├── kernel.ld    # 链接脚本
│   ├── print.c      # 打印服务实现
│   └── uart.c       # UART 驱动实现
└── makefile         # 构建脚本
```

## 关键数据结构

### 1. 定义了基础数据类型 (types.h)

```c
typedef unsigned int   uint;
typedef unsigned short ushort;
typedef unsigned char  uchar;
typedef unsigned char  uint8;
typedef unsigned short uint16;
typedef unsigned int   uint32;
typedef unsigned long  uint64;
typedef uint64 pde_t;  // 页目录项类型
```

### 2. 定义了RISC-V 控制状态寄存器 (riscv.h)

```c
#define MSTATUS_MPP_MASK (3L << 11)  // 特权级掩码
#define MSTATUS_MPP_M (3L << 11)     // Machine 模式
#define MSTATUS_MPP_S (1L << 11)     // Supervisor 模式
#define MSTATUS_MPP_U (0L << 11)     // User 模式
```

### 3. 定义了UART 寄存器映射

```c
#define UART0 0x10000000L           // UART 基地址
#define RHR 0    // 接收保持寄存器
#define THR 0    // 发送保持寄存器
#define IER 1    // 中断使能寄存器
#define LCR 3    // 线路控制寄存器
#define LSR 5    // 线路状态寄存器
```

## 与 xv6 对比分析

### 相似性

1. 本系统学习了xv6的启动方式。启动流程一致

### 设计理念差异

- **本系统**：删除了目前不存在的初始化内容，将代码改为单核性的代码。

## 设计决策理由

## 实验过程部分

## 实现步骤记录

## 问题与解决方案

## 源码理解总结

### 启动流程详解

#### 1. 引导阶段 (entry.S)

```assembly
_entry:
    # 设置栈指针
    la sp, stack0
    li a0, 1024*4
    csrr a1, mhartid
    addi a1, a1, 1
    mul a0, a0, a1
    add sp, sp, a0
    # 跳转到 C 代码
    call start
```

- 给单CPU分配4KB空间
- 跳转到 `start()` 函数

#### 2. 初始化阶段 (start.c)

```c
void start() {
    unsigned long x = r_mstatus();
    x &= ~MSTATUS_MPP_MASK;
    x |= MSTATUS_MPP_S;
    w_mstatus(x);
    w_mepc((uint64)main);
    w_pmpaddr0(0x3fffffffffffffull);
    w_pmpcfg0(0xf);
    asm volatile("mret");
}
```

**关键操作：**

- **特权级切换**：从 Machine 模式切换到 Supervisor 模式
- **PMP 配置**：配置物理内存保护，允许全地址空间读写执行
- **异常返回**：使用 `mret` 指令跳转到 `main()` 函数

#### 3. 主程序阶段 (main.c)

```c
void main() {
    uartinit();
    print_uart("xv6 kernel is booting\n");
    print_uart("Kernel initialization completed successfully!\n");
    while(1);
}
```

### UART 驱动实现分析

#### 初始化序列

```c
void uartinit(void) {
    WriteReg(IER, 0x00);              // 1. 禁用所有中断
    WriteReg(LCR, LCR_BAUD_LATCH);    // 2. 进入波特率设置模式
    WriteReg(0, 0x03);                // 3. 设置波特率低字节
    WriteReg(1, 0x00);                // 4. 设置波特率高字节
    WriteReg(LCR, LCR_EIGHT_BITS);    // 5. 退出波特率模式，设置8位数据
    WriteReg(FCR, FCR_FIFO_ENABLE | FCR_FIFO_CLEAR); // 6. 启用并清空FIFO
    WriteReg(IER, IER_TX_ENABLE | IER_RX_ENABLE);    // 7. 启用收发中断
}
```

#### 同步发送实现

```c
void uartputc_sync(int c) {
    while((ReadReg(LSR) & LSR_TX_IDLE) == 0); // 轮询等待发送器空闲
    WriteReg(THR, c);                          // 写入字符到发送寄存器
}
```

### 关键技术点分析

### 1. 内存映射

```ld
SECTIONS {
    . = 0x80000000;          # QEMU 内核加载地址
    .text : { ... }          # 代码段
    .rodata : { ... }        # 只读数据段  
    .data : { ... }          # 数据段
    .bss : { ... }           # BSS段
}
```

#### 2. PMP 机制

物理内存保护配置：

- `pmpaddr0 = 0x3FFFFFFFFFFFFF`：设置保护范围
- `pmpcfg0 = 0xF`：允许读写执行权限

### 编译链接流程

#### Makefile 执行顺序

1. **编译汇编文件**：`entry.S → entry.o`
2. **编译C文件**：`*.c → *.o`
3. **链接生成ELF**：使用 `kernel.ld` 链接脚本
4. **生成调试文件**：反汇编和符号表

#### 依赖关系管理

- 使用 `-MD` 标志生成依赖文件
- `include $(OBJS:.o=.d)` 自动包含依赖关系
- 头文件修改时自动重新编译相关源文件

## 测试验证部分

## 功能测试结果

## 性能数据

## 异常测试

## 运行截图/录屏
