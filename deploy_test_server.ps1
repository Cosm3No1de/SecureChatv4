Write-Host "1. Construyendo APK Ofuscado Seguro..."
flutter build apk --release --obfuscate --split-debug-info=./debug_info

Write-Host "2. Preparando contenedor Web para Firebase Hosting..."
flutter build web

Write-Host "3. Omitiendo subida de APK al Hosting (Baneada en Firebase Gratis)..."
# Firebase Free Plan blocks .apk natively.
# Copy-Item build\app\outputs\flutter-apk\app-release.apk build\web\cosm3-secure.apk -Force

Write-Host "4. Desplegando el Centro de Mando Web (Live Server)..."
firebase deploy --only hosting

Write-Host "✅ ========================================================"
Write-Host "El Centro de Mando Web ha sido desplegado exitosamente."
Write-Host "La APK móvil está lista y segura en: build/app/outputs/flutter-apk/app-release.apk"
Write-Host "Por favor súbela manualmente a Mediafire u otro servicio para tus invitados."
Write-Host "=========================================================="

