# dev.ps1 - Fast development script
# Usage: .\dev.ps1

param (
    [Parameter(Mandatory=$false)]
    [Switch]$Clean
)

$IMAGE_NAME = "rust-env-proto-hybrid-linked"
$CURRENT_DIR = Get-Location
$CONTAINER_WORKDIR = "/app"

if ($Clean) {
    Write-Host ">>> Cleaning build artifacts..." -ForegroundColor Yellow
    docker run --rm -v "${CURRENT_DIR}:${CONTAINER_WORKDIR}" $IMAGE_NAME cargo clean
    if (Test-Path "src/main.o") { Remove-Item "src/main.o" }
    if (Test-Path "hybrid_binary.elf") { Remove-Item "hybrid_binary.elf" }
    Write-Host ">>> Clean complete." -ForegroundColor Green
    exit
}

Write-Host ">>> Starting hybrid compilation in Docker..." -ForegroundColor Cyan

# Use a single string for the command to avoid PowerShell parsing issues with &&
$dockerCmd = "echo '[1/3] Building Rust Static Library...' && " +
             "cargo build --release --target thumbv7m-none-eabi && " +
             "echo '[2/3] Compiling C Shim Layer...' && " +
             "arm-none-eabi-gcc -c src/main.c -o src/main.o -mcpu=cortex-m3 -mthumb -mfloat-abi=soft -ffreestanding -O2 && " +
             "echo '[3/3] Linking Hybrid Binary...' && " +
             "arm-none-eabi-gcc src/main.o ./target/thumbv7m-none-eabi/release/libinfrastructure_test.a -o hybrid_binary.elf -mcpu=cortex-m3 -mthumb -T memory.x -nostartfiles -Wl,--gc-sections && " +
             "echo '>>> Build Success! File: hybrid_binary.elf' && " +
             "ls -l hybrid_binary.elf"

docker run --rm -v "${CURRENT_DIR}:${CONTAINER_WORKDIR}" $IMAGE_NAME sh -c "$dockerCmd"
