# Dockerfile for Reproducibility Test
FROM rust:1.83-slim-bookworm

# CHANGE SOURCE: Use TUNA mirror for Debian Bookworm to speed up build
RUN sed -i 's/deb.debian.org/mirrors.tuna.tsinghua.edu.cn/g' /etc/apt/sources.list.d/debian.sources \
    && sed -i 's/security.debian.org/mirrors.tuna.tsinghua.edu.cn/g' /etc/apt/sources.list.d/debian.sources

# Install system dependencies including ARM cross-compiler
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    gcc-arm-none-eabi \
    libnewlib-arm-none-eabi \
    && rm -rf /var/lib/apt/lists/*

# Add the compilation target for ARM Cortex-M3 (STM32F103)
RUN rustup target add thumbv7m-none-eabi

WORKDIR /app

# --- Dependency Cache Layer ---
# Copy manifest first, build with dummy source to cache core library compilation
COPY Cargo.toml .
RUN mkdir src && \
    echo '#![no_std] \n use core::panic::PanicInfo; \n #[panic_handler] fn panic(_: &PanicInfo) -> ! { loop {} } \n #[no_mangle] pub extern "C" fn WindowControl_SetTarget(_t: u8) {} \n #[no_mangle] pub extern "C" fn WindowControl_GetPosition() -> u8 { 0 } \n #[no_mangle] pub extern "C" fn Runnable_WindowControl_Step() {}' > src/lib.rs

RUN cargo build --release --target thumbv7m-none-eabi
RUN rm -rf src

# --- Actual Build ---
COPY src ./src
COPY memory.x .

# Force cargo to recompile our crate (dependencies stay cached)
RUN touch src/lib.rs

# 1. Build the Rust static library
RUN cargo build --release --target thumbv7m-none-eabi

# 2. Compile the C main and link with Rust library
# Note: We need to find where the staticlib is located
# And we need to link with the correct libraries for the target
RUN arm-none-eabi-gcc -c src/main.c -o src/main.o \
    -mcpu=cortex-m3 -mthumb -mfloat-abi=soft \
    -ffreestanding -O2

# 3. Linking (Hybrid Firmware Verification)
# -nostartfiles: Do not link standard startup code (crt0).
# -Wl,--gc-sections: Remove unused sections.
# -T memory.x: Use our memory layout.
# NOTE: This ELF validates C/Rust symbol linking; it is not a bootable firmware (lacks vector table).
RUN arm-none-eabi-gcc src/main.o \
    ./target/thumbv7m-none-eabi/release/libinfrastructure_test.a \
    -o hybrid_binary.elf \
    -mcpu=cortex-m3 -mthumb \
    -T memory.x \
    -nostartfiles \
    -Wl,--gc-sections

# Check existence of the final linked ELF
CMD ["ls", "-l", "./target/thumbv7m-none-eabi/release/libinfrastructure_test.a", "src/main.o", "hybrid_binary.elf"]
