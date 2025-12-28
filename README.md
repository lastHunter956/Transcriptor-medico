# Transcriptor Médico

Aplicación móvil Flutter para profesionales médicos que permite capturar información mediante audio o texto, procesarla con IA a través de una API de n8n, y generar informes médicos formateados.

## 📱 Características

- **Grabación de Audio**: Captura notas de voz con duración de 5 segundos a 30 minutos
- **Selección de Archivos**: Soporta formatos MP3, WAV, M4A y OGG
- **Entrada de Texto**: Ingreso directo de información médica
- **Transcripción con IA**: Procesa audio y genera transcripciones precisas
- **Análisis Médico**: Genera análisis estructurados con inteligencia artificial
- **Cabeceras Personalizadas**: Configura información del médico con fecha/hora automática o manual
- **Firmas Múltiples**: Gestiona varias firmas y selecciona la predeterminada
- **Historial**: Accede a todas las consultas guardadas con búsqueda
- **Exportación PDF**: Genera documentos PDF profesionales
- **Compartir**: Comparte resultados vía apps nativas del sistema

## 🎨 Diseño Visual

La aplicación implementa un diseño minimalista y profesional:

- **Colores principales**: Naranja coral (#FF6B35) como acento
- **Fondos**: Gris claro (#F5F5F5) y blanco (#FFFFFF)
- **Cards**: Bordes redondeados 24px con sombras sutiles
- **Tipografía**: Fuentes del sistema (SF Pro en iOS, Roboto en Android)

## 📋 Requisitos Previos

- Flutter SDK 3.2.0 o superior
- Dart SDK con null safety
- Android Studio / Xcode (para desarrollo nativo)
- Un servidor n8n configurado con los webhooks necesarios

## 🚀 Instalación

### 1. Clonar el repositorio

```bash
git clone <url-del-repositorio>
cd transcriptor
```

### 2. Instalar dependencias

```bash
flutter pub get
```

### 3. Configurar permisos nativos

Los permisos ya están configurados en los archivos:

- **Android**: `android/app/src/main/AndroidManifest.xml`
- **iOS**: `ios/Runner/Info.plist`

### 4. Ejecutar la aplicación

```bash
# Modo debug
flutter run

# Modo release
flutter run --release
```

## ⚙️ Configuración de la API

### URL del Webhook

1. Abre la aplicación
2. Ve a **Configuración** (icono de engranaje)
3. En la sección **General**, toca **URL de API**
4. Ingresa la URL base de tu servidor n8n (ej: `https://n8n.tudominio.com`)
5. Usa **Probar conexión** para verificar
6. Guarda la configuración

### Endpoints Esperados

La aplicación espera los siguientes endpoints en tu servidor n8n:

#### POST `/webhook/transcribe`

Para procesamiento de audio.

**Form Data:**

```
audio: File (archivo de audio)
chatId: String (UUID único)
includeHeader: Boolean
headerText: String
includeDateTime: Boolean
dateTimeMode: String (automatic|manual)
dateFormat: String
manualDateTime: String (ISO 8601)
includeSignature: Boolean
signatureText: String
```

#### POST `/webhook/analyze-text`

Para procesamiento de texto.

**JSON Body:**

```json
{
  "text": "string",
  "chatId": "string",
  "includeHeader": true,
  "headerText": "string",
  "includeDateTime": true,
  "dateTimeMode": "automatic",
  "dateFormat": "dd/MM/yyyy HH:mm",
  "manualDateTime": "2025-12-27T14:30:00",
  "includeSignature": true,
  "signatureText": "string"
}
```

#### Respuesta Esperada

```json
{
  "success": true,
  "transcript": "Texto transcrito del audio...",
  "analysis": "Análisis médico generado...",
  "formattedOutput": "Documento completo formateado...",
  "confidence": 0.95
}
```

## 📁 Estructura del Proyecto

```
lib/
├── main.dart                 # Punto de entrada
├── config/
│   ├── theme.dart           # Tema y estilos
│   └── constants.dart       # Constantes y strings
├── models/
│   ├── consultation.dart    # Modelo de consulta
│   ├── signature.dart       # Modelo de firma
│   ├── header_config.dart   # Configuración de cabecera
│   └── api_response.dart    # Respuesta de API
├── providers/
│   ├── settings_provider.dart      # Estado de configuración
│   └── consultation_provider.dart  # Estado de consultas
├── services/
│   ├── api_service.dart     # Comunicación HTTP
│   ├── audio_service.dart   # Grabación/reproducción
│   ├── database_service.dart # SQLite
│   └── pdf_service.dart     # Generación PDF
├── screens/
│   ├── home_screen.dart              # Pantalla principal
│   ├── recording_screen.dart         # Grabación de audio
│   ├── processing_screen.dart        # Procesamiento
│   ├── result_screen.dart            # Resultado
│   ├── history_screen.dart           # Historial
│   ├── settings_screen.dart          # Configuración
│   └── signatures_manager_screen.dart # Gestor de firmas
└── widgets/
    ├── custom_button.dart     # Botones personalizados
    ├── custom_card.dart       # Cards personalizados
    ├── custom_text_field.dart # Campos de texto
    ├── audio_waveform.dart    # Visualización de audio
    └── loading_indicator.dart # Indicadores de carga
```

## 🔒 Permisos Requeridos

### Android

- `INTERNET`: Comunicación con la API
- `RECORD_AUDIO`: Grabación de audio
- `READ_MEDIA_AUDIO`: Selección de archivos (Android 13+)
- `READ/WRITE_EXTERNAL_STORAGE`: Almacenamiento (Android 12 y anteriores)

### iOS

- `NSMicrophoneUsageDescription`: Grabación de audio
- `NSPhotoLibraryUsageDescription`: Acceso a archivos

## 📱 Capturas de Pantalla

La aplicación incluye las siguientes pantallas:

1. **Home**: Selección de método de entrada (grabar, seleccionar, escribir)
2. **Grabación**: Interfaz de grabación con waveform animado
3. **Procesamiento**: Indicador de progreso con pasos
4. **Resultado**: Transcripción y análisis con opciones de edición
5. **Historial**: Lista de consultas con búsqueda y filtros
6. **Configuración**: Personalización de cabecera, firma y opciones generales
7. **Gestor de Firmas**: CRUD completo de firmas médicas

## 🧪 Testing

```bash
# Ejecutar tests unitarios
flutter test

# Ejecutar tests con cobertura
flutter test --coverage
```

## 📦 Compilación para Producción

### Android (APK)

```bash
flutter build apk --release
```

### Android (App Bundle)

```bash
flutter build appbundle --release
```

### iOS

```bash
flutter build ios --release
```

## 🔧 Dependencias Principales

| Paquete            | Uso                            |
| ------------------ | ------------------------------ |
| provider           | State management               |
| dio                | Cliente HTTP                   |
| record             | Grabación de audio             |
| audioplayers       | Reproducción de audio          |
| file_picker        | Selección de archivos          |
| sqflite            | Base de datos SQLite           |
| shared_preferences | Almacenamiento de preferencias |
| pdf / printing     | Generación de PDFs             |
| share_plus         | Compartir contenido            |
| permission_handler | Manejo de permisos             |

## ⚠️ Notas Importantes

1. **Timeout de API**: Configurado a 5 minutos para archivos de audio grandes
2. **Reintentos**: 3 intentos con espera exponencial (2s, 4s, 8s)
3. **Duración de audio**: Mínimo 5 segundos, máximo 30 minutos
4. **Limpieza de caché**: Elimina archivos con más de 30 días
5. **Base de datos**: SQLite local para persistencia offline

## 📄 Licencia

Este proyecto es privado y está destinado para uso profesional médico.

## 👥 Soporte

Para soporte técnico o reportar problemas, contacta al equipo de desarrollo.
