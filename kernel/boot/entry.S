.section .text
.global _entry
_entry:
	la sp, stack0
	li a0, 4096
	#由于是单核设计，这里直接分配即可
	add sp, sp, a0
	# jump to start() in start.c
	call start
#理论上不会返回这里
spin:
	j spin
