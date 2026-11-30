.DEFAULT_GOAL := apk

IMAGE ?= super-terminal-builder:latest
ABIS ?= arm64-v8a
DOCKER_MEM ?= 3g
GRADLE_ARGS ?= --no-daemon
GRADLE_OPTS ?= -Dorg.gradle.jvmargs=-Xmx1536m -Dorg.gradle.workers.max=2

DOCKER_RUN = docker run --rm \
	--user "$(shell id -u):$(shell id -g)" \
	--memory "$(DOCKER_MEM)" \
	-e HOME=/home/builder \
	-e GRADLE_USER_HOME=/home/builder/.gradle \
	-e GRADLE_OPTS="$(GRADLE_OPTS)" \
	-v "$(CURDIR):/src" \
	-v super-terminal-gradle:/home/builder/.gradle \
	-w /src \
	"$(IMAGE)"

.PHONY: docker-image apk test shell clean install apk-safe test-safe

docker-image:
	docker build -t "$(IMAGE)" docker/

apk:
	$(DOCKER_RUN) ./gradlew assembleDebug -Psuperterminal.abis="$(ABIS)" $(GRADLE_ARGS)

test:
	$(DOCKER_RUN) ./gradlew testDebugUnitTest -Psuperterminal.abis="$(ABIS)" $(GRADLE_ARGS)

shell:
	docker run --rm -it \
		--user "$(shell id -u):$(shell id -g)" \
		--memory "$(DOCKER_MEM)" \
		-e HOME=/home/builder \
		-e GRADLE_USER_HOME=/home/builder/.gradle \
		-e GRADLE_OPTS="$(GRADLE_OPTS)" \
		-v "$(CURDIR):/src" \
		-v super-terminal-gradle:/home/builder/.gradle \
		-w /src \
		"$(IMAGE)" bash

clean:
	$(DOCKER_RUN) ./gradlew clean $(GRADLE_ARGS)

install:
	@if ! command -v adb >/dev/null 2>&1; then \
		echo "adb not found; skipping install"; \
		exit 0; \
	fi; \
	apk=$$(find app/build/outputs/apk/debug -type f -name '*_arm64-v8a.apk' -print -quit 2>/dev/null); \
	if [ -z "$$apk" ]; then \
		echo "arm64-v8a debug APK not found; run 'make apk' first"; \
		exit 1; \
	fi; \
	adb install -r "$$apk"

# Low-resource builds with CPU thermal guard (pause >= THERMAL_HIGH, resume <= THERMAL_LOW).
apk-safe:
	ABIS="$(ABIS)" IMAGE="$(IMAGE)" scripts/build-safe.sh assembleDebug

test-safe:
	ABIS="$(ABIS)" IMAGE="$(IMAGE)" scripts/build-safe.sh testDebugUnitTest
