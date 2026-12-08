# Bastix — commandes de construction. Voir README.md.
VERSION := $(shell cat VERSION)
MKOSI   ?= mkosi

.PHONY: all debs image iso usb qemu test clean

all: image

debs:
	./scripts/build-debs.sh

image: debs
	$(MKOSI) -C mkosi --image-version=$(VERSION) --force build

iso:
	@test -f build/image/bastix_$(VERSION).raw || { echo "Lancez d'abord « make image »."; exit 1; }
	sudo ./scripts/build-iso.sh

# IMG= facultatif : par défaut la dernière image .raw ; IMG=…/bastix_X.iso pour l'ISO.
usb:
	@test -n "$(DEV)" || { echo "Usage : sudo make usb DEV=/dev/sdX [IMG=build/image/bastix_$(VERSION).iso]"; exit 1; }
	./scripts/write-usb.sh $(DEV) $(IMG)

qemu:
	$(MKOSI) -C mkosi --image-version=$(VERSION) qemu

test:
	./tests/run.sh

clean:
	rm -rf build
