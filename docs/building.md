# Building with Docker

The Docker builder pins Java 17 and the Android SDK, build-tools, and NDK versions used by the project. Docker is the only host build dependency; `adb` is also needed for installation.

Build the image once:

```sh
make docker-image
```

Build an arm64-v8a debug APK (the default):

```sh
make apk
```

Run the debug unit tests:

```sh
make test
```

Install the built arm64-v8a APK with the host's `adb`:

```sh
make install
```

`make shell` opens an interactive shell in the builder, and `make clean` runs the Gradle clean task. Override build settings on the command line when needed, for example `make apk ABIS=x86_64 DOCKER_MEM=4g`. Multiple ABIs are comma-separated. The Gradle cache is kept in the `super-terminal-gradle` Docker volume.

## Weak machines

`make test-safe` and `make apk-safe` run Gradle with 1 worker, a 1 GB heap and a 2 GB / 2 CPU
container limit. `scripts/thermal-guard.sh` pauses the build container while the CPU is at or
above 85°C and resumes it at or below 70°C. Override with `SAFE_MEM`, `SAFE_CPUS`, `SAFE_XMX`,
`THERMAL_HIGH`, `THERMAL_LOW`. Temperature events go to `build/thermal-guard.log`.
