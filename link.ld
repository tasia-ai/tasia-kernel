ENTRY(_start)
SECTIONS {
 . = 0x100000;
 .text : { KEEP(*(.multiboot)) *(.text.boot) *(.text*) *(.rodata*) }
 . = ALIGN(4096);
 data_start = .;
 .data : { *(.data*) }
 .bss : { *(.bss*) }
 image_end = .;
 ASSERT(image_end <= 0x200000, "increase page table coverage")
 /DISCARD/ : { *(.eh_frame*) *(.comment*) *(.note*) }
}
