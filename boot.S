.section .multiboot,"a"
.long 0x1badb002, 3, -(0x1badb002+3)
.section .text.boot,"ax"
.code32
.global _start
_start:
    cli
    cld
    mov $pdp+3,%eax
    mov %eax,pml4
    mov $pd+3,%eax
    mov %eax,pdp
    mov $pt+3,%eax
    mov %eax,pd
    # Map only our image. RX up to data_start, RW+NX thereafter.
    mov $0x100000,%eax
1:  mov %eax,%ecx
    shr $9,%ecx
    mov %eax,%edx
    or $1,%edx
    cmp $data_start,%eax
    jb 2f
    or $2,%edx
    movl $0x80000000,pt+4(%ecx)
2:  mov %edx,pt(%ecx)
    add $4096,%eax
    cmp $image_end,%eax
    jb 1b
    mov $0x20,%eax
    mov %eax,%cr4
    mov $pml4,%eax
    mov %eax,%cr3
    mov $0xc0000080,%ecx
    rdmsr
    or $0x900,%eax
    wrmsr
    lgdt descriptor
    mov %cr0,%eax
    or $0x80010000,%eax
    mov %eax,%cr0
    ljmp $8,$long_mode
.code64
long_mode:
    mov $16,%ax
    mov %ax,%ds
    mov %ax,%es
    mov %ax,%ss
    mov $stack_top,%rsp
    mov $fault,%rax
    mov %ax,idt+224
    shr $16,%rax
    mov %ax,idt+230
    movw $8,idt+226
    movb $0x8e,idt+229
    lidt idtr(%rip)
    call kernel
halt:
    hlt
    jmp halt

# Resume only the deliberate supervisor write probe at its exact fault site.
.global probe
probe:
    xor %eax,%eax
attempt:
    movb $0x90,_start(%rip)
resume:
    ret
fault:
    cmpq $attempt,8(%rsp)
    jne halt
    cmpq $3,(%rsp)
    jne halt
    mov %cr2,%rax
    cmp $_start,%rax
    jne halt
    movq $resume,8(%rsp)
    add $8,%rsp
    mov $1,%eax
    iretq
.align 8
gdt:
    .quad 0,0x00af9b000000ffff,0x00cf93000000ffff
descriptor:
    .word 23
    .long gdt
idtr:
    .word 4095
    .quad idt
.bss
.balign 4096
pml4: .skip 4096
pdp: .skip 4096
pd: .skip 4096
pt: .skip 4096
idt: .skip 4096
.skip 16384
stack_top:
.section .note.GNU-stack,"",@progbits
