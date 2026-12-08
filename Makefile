# Bastix — commandes de construction. Voir README.md.
VERSION := $(shell cat VERSION)
MKOSI   ?= mkosi

.PHONY: all debs image usb qemu test clean

all: image

debs:
	./scripts/build-debs.sh

image: debs
	$(MKOSI) -C mkosi --image-version=$(VERSION) --force build

usb:
	@test -n "$(DEV)" || { echo "Usage : sudo make usb DEV=/dev/sdX"; exit 1; }
	./scripts/write-usb.sh $(DEV)

qemu:
	$(MKOSI) -C mkosi --image-version=$(VERSION) qemu

test:
	./tests/run.sh

clean:
	rm -rf build
