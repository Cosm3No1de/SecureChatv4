<#
.SYNOPSIS
Script para automatizar la compilación segura (Ofuscada) de Cosm3 Secure Chat.

.DESCRIPTION
Realiza una limpieza del proyecto, obtiene las dependencias, e invoca el build 
lanzando el APK ofuscado y separando los símbolos de depuración en una carpeta segura.
#>

Write-Host "Iniciando proceso de construcción segura..." -ForegroundColor Green

# 1. Limpieza
Write-Host "Ejecutando flutter clean..." -ForegroundColor Cyan
flutter clean

# 2. Descargar Dependencias
Write-Host "Obteniendo dependencias..." -ForegroundColor Cyan
flutter pub get

# (Opcional) 3. Re-generación de código (Riverpod, Freezed, etc.)
# Comentado por seguridad, actívalo si modificas Providers generados.
# flutter pub run build_runner build --delete-conflicting-outputs

# 4. Crear carpeta info depuración si no existe
$DebugInfoPath = "./debug_info"
if (-not (Test-Path $DebugInfoPath)) {
    New-Item -ItemType Directory -Path $DebugInfoPath | Out-Null
}

# 5. Compilación del Release Ofuscado
Write-Host "Compilando APK Ofuscado (Esto tomará unos minutos)..." -ForegroundColor Yellow
flutter build apk --release --obfuscate --split-debug-info=$DebugInfoPath

if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ ¡Compilación Exitosa!" -ForegroundColor Green
    Write-Host "El APK ofuscado se encuentra en: build\app\outputs\flutter-apk\app-release.apk" -ForegroundColor Yellow
} else {
    Write-Host "❌ Error en la compilación." -ForegroundColor Red
}
