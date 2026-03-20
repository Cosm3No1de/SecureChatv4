# Cosm3 Secure Chat 🛡️ (v4.0.0)

Aplicación de mensajería cifrada de ultra-alta seguridad construida en Flutter y Firebase, diseñada con una inmersiva estética Synthwave Cyberpunk (*Protocolo Fantasma*).

## 🚀 Características Clasificadas (Novedades v4.0)

*   **Criptografía Matemática (ECDH X25519):** Intercambio asimétrico de llaves de Curva Elíptica totalmente integrado. El servidor de Firebase jamás almacena la llave maestra; el Secreto Compartido se calcula instantáneamente entre los dispositivos para establecer un túnel irrompible AES-256.
*   **Wiper Automático de Portapapeles:** Bloqueo y limpieza nativa del portapapeles en móviles (Android/iOS) al salir de la app, previniendo inyecciones o lecturas no autorizadas.
*   **Centro de Mandos Web (Live Dashboard):** Panel de administración en vivo dividido en 3 sectores tácticos: Monitoreo de Amenazas, Mapa de Salas Activas y Radar de Agentes Conectados.
*   **Arranque Ultrarrápido:** Eliminación de pantallas decorativas previas para garantizar una carga instantánea hacia el Lobby Seguro.
*   **Estética "Protocolo Fantasma" (Glassmorphism):** Diseño V4 renovado que utiliza desenfoques de cristales esmerilados, fondos de Abismo Violeta y acentos de Neón Púrpura y Cian eléctrico.

---

## 🔒 Despliegue y Compilación (Safe Mode)

Por motivos de seguridad y para repeler la Ingeniería Inversa, **ningún archivo de configuración, API key, ni símbolos de depuración están incluidos en este repositorio**. Para compilar tu propia versión:

1.  Genera e inserta tu archivo `lib/firebase_options.dart` mediante *FlutterFire CLI*.
2.  Inserta tu archivo de credenciales `android/app/google-services.json`.
3.  Crea un archivo `.env` en la raíz si manejas variables de entorno externas.
4.  Utiliza el script incluido `deploy_test_server.ps1` para generar un APK Android ofuscado y despegar el proyecto Web hacia Firebase Hosting simultáneamente.

## 🧑‍💻 Licencia y Arquitectura

Desarrollado sobre la arquitectura de **Riverpod** para manejo de estados, streams de **Cloud Firestore** para el transporte de paquetes en tiempo real, y **Cryptography/Encrypt** para la mutación de los bytes.
