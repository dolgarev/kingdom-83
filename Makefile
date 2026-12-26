IMAGE ?= kingdom-83-gnat
DOCKER ?= docker
HOST_UID := $(shell id -u)
HOST_GID := $(shell id -g)

DOCKER_OPTS = --rm \
	--user $(HOST_UID):$(HOST_GID) \
	-e HOME=/tmp \
	-v "$(CURDIR)":/src \
	-w /src

DOCKER_RUN = $(DOCKER) run $(DOCKER_OPTS) $(IMAGE)

.PHONY: image build build-83 build-83-plus build-modern build-euforia \
	run-83 run-83-plus run-modern run-euforia test shell clean

image:
	$(DOCKER) build -t $(IMAGE) .

build: build-83 build-83-plus build-modern build-euforia

build-83: image
	mkdir -p kingdom_83/dest
	$(DOCKER_RUN) gprbuild -P kingdom_83/kingdom_83.gpr

build-83-plus: image
	mkdir -p kingdom_83_plus/dest
	$(DOCKER_RUN) gprbuild -P kingdom_83_plus/kingdom_83_plus.gpr

build-modern: image
	mkdir -p kingdom_modern/dest
	$(DOCKER_RUN) gprbuild -P kingdom_modern/kingdom_modern.gpr

build-euforia: image
	mkdir -p euforia/dest
	$(DOCKER_RUN) gprbuild -P euforia/euforia.gpr

run-83: build-83
	./kingdom_83/dest/kingdom

run-83-plus: build-83-plus
	./kingdom_83_plus/dest/kingdom

run-modern: build-modern
	./kingdom_modern/dest/kingdom-main

run-euforia: build-euforia
	./euforia/dest/euforia-main

test: build
	mkdir -p tests/dest
	$(DOCKER_RUN) sh -c ' \
		gprbuild -P tests/unit_plus.gpr && \
		gprbuild -P tests/unit_modern.gpr && \
		gprbuild -P tests/conformance.gpr && \
		gprbuild -P euforia/tests/unit_euforia.gpr && \
		gprbuild -P euforia/tests/conformance_euforia.gpr && \
		./tests/dest/unit_plus && \
		./tests/dest/unit_modern && \
		./tests/dest/conformance && \
		./euforia/tests/dest/unit_euforia && \
		./euforia/tests/dest/conformance_euforia'

shell: image
	$(DOCKER) run -it $(DOCKER_OPTS) $(IMAGE) bash

clean:
	rm -rf kingdom_83/dest kingdom_83_plus/dest kingdom_modern/dest \
		euforia/dest euforia/tests/dest tests/dest
