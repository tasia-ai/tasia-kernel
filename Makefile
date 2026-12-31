.PHONY: all test clean deb
all: build/tk.elf
build/tk.elf: main.blood package.blood boot.S kernel.c link.ld Makefile
	rm -rf build
	mkdir -p build
	blood --version | grep -F 'blood 0.0.28 '
	BLOOD_CPU=generic blood build --release --emit staticlib -o build/lib.a
	cd build && ar x lib.a
	# Link only the four leaf bodies. The hosted export wrappers require TLS.
	nm build/o*.o 2>/dev/null | awk '/ T blood[$$]tk_tk[.]/ {split($$3,a,/[.$$]/);print $$3,a[3]}' >build/names
	test "$$(wc -l <build/names)" = 4
	for obj in $$(grep -alF 'blood$$tk_tk.' build/o*.o); do objcopy --redefine-syms=build/names "$$obj" "$$obj.leaf"; done
	gcc -c boot.S -o build/start.o
	gcc -c -Wall -Wextra -Werror -O2 -ffreestanding -fno-stack-protector -fno-pie -mno-red-zone -mgeneral-regs-only kernel.c -o build/core.o
	ld -T link.ld --gc-sections -o build/kernel64 build/start.o build/core.o build/*.leaf
	objcopy -O elf32-i386 build/kernel64 $@
test: all
	blood check
	blood test --engine vm
	sh run.sh build/tk.elf
clean:
	rm -rf build

deb: test
	install -Dm644 control build/pkg/DEBIAN/control
	install -Dm755 run.sh build/pkg/usr/bin/tasia-kernel-lab
	install -Dm644 build/tk.elf build/pkg/usr/share/tasia-kernel-lab/tk.elf
	SOURCE_DATE_EPOCH=1798675200 dpkg-deb --root-owner-group --build build/pkg build/tasia-kernel-lab_0.1.0_amd64.deb
