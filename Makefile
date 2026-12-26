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

.PHONY: image build build-83 build-83-plus build-modern \
	run-83 run-83-plus run-modern test shell clean

image:
	$(DOCKER) build -t $(IMAGE) .

build: build-83 build-83-plus build-modern

build-83: image
	mkdir -p kingdom_83/dest
	$(DOCKER_RUN) gprbuild -P kingdom_83/kingdom_83.gpr

build-83-plus: image
	mkdir -p kingdom_83_plus/dest
	$(DOCKER_RUN) gprbuild -P kingdom_83_plus/kingdom_83_plus.gpr

build-modern: image
	mkdir -p kingdom_modern/dest
	$(DOCKER_RUN) gprbuild -P kingdom_modern/kingdom_modern.gpr

run-83: build-83
	$(DOCKER) run -i $(DOCKER_OPTS) $(IMAGE) ./kingdom_83/dest/kingdom

run-83-plus: build-83-plus
	$(DOCKER) run -i $(DOCKER_OPTS) $(IMAGE) ./kingdom_83_plus/dest/kingdom

run-modern: build-modern
	$(DOCKER) run -i $(DOCKER_OPTS) $(IMAGE) ./kingdom_modern/dest/kingdom-main

test: build
	mkdir -p tests/dest
	$(DOCKER_RUN) sh -c ' \
		gprbuild -P tests/unit_plus.gpr && \
		gprbuild -P tests/unit_modern.gpr && \
		gprbuild -P tests/conformance.gpr && \
		./tests/dest/unit_plus && \
		./tests/dest/unit_modern && \
		./tests/dest/conformance'

shell: image
	$(DOCKER) run -it $(DOCKER_OPTS) $(IMAGE) bash

clean:
	rm -rf kingdom_83/dest kingdom_83_plus/dest kingdom_modern/dest tests/dest
