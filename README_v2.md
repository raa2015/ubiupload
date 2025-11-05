# UbiUpLoad v2.0 🚀

## Herramienta profesional de despliegue masivo para Ubiquiti NanoStation

[![Version](https://img.shields.io/badge/version-2.0-blue.svg)]()
[![License](https://img.shields.io/badge/license-MIT-green.svg)]()
[![Bash](https://img.shields.io/badge/bash-5.0+-orange.svg)]()

---

## 📋 Descripción

**UbiUpLoad v2.0** es una herramienta avanzada de automatización diseñada para simplificar el despliegue masivo de archivos de configuración (.cfg) a dispositivos Ubiquiti NanoStation en redes extensas.

### 🆕 Novedades en v2.0

- ✅ **Manejo robusto de errores** - Validaciones completas y recuperación ante fallos
- 🔒 **Seguridad mejorada** - Entrada segura de contraseñas y backup de known_hosts
- 📊 **Sistema de logging completo** - Logs detallados y reportes de despliegue
- 💾 **Backup automático** - Respaldo de configuraciones antes de aplicar cambios
- 🧪 **Modo dry-run** - Prueba sin aplicar cambios reales
- 🎨 **Interfaz mejorada** - Output con colores y progreso detallado
- ⚡ **Validaciones inteligentes** - Verificación de dependencias, archivos y parámetros
- 📈 **Estadísticas detalladas** - Reportes de éxito/fallo con métricas

---

## 🎯 Casos de Uso

- Administradores de redes WISP (Wireless ISP)
- Despliegues masivos de configuraciones en múltiples sitios
- Actualizaciones de firmware y configuración en lote
- Gestión de redes con decenas o cientos de dispositivos Ubiquiti

---

## 📦 Requisitos

### Sistema Operativo
- Linux (Debian, Ubuntu, CentOS, RHEL, Arch, etc.)
- macOS (con Homebrew)

### Dependencias
- `bash` >= 4.0
- `nmap` - Escaneo de red
- `sshpass` - Autenticación SSH automatizada
- `openssh-client` - Cliente SSH y SCP
- `grep`, `sed` - Procesamiento de texto (generalmente preinstalados)

---

## 🚀 Instalación

### Opción 1: Instalación automática de dependencias

#### Debian/Ubuntu
```bash
sudo apt-get update
sudo apt-get install -y nmap sshpass openssh-client
```

#### RHEL/CentOS/Fedora
```bash
sudo yum install -y nmap sshpass openssh-clients
# O con dnf
sudo dnf install -y nmap sshpass openssh-clients
```

#### Arch Linux
```bash
sudo pacman -S nmap sshpass openssh
```

#### macOS (con Homebrew)
```bash
brew install nmap
brew install hudochenkov/sshpass/sshpass
```

### Opción 2: Script de instalación incluido
```bash
chmod +x install_dependencies.sh
sudo ./install_dependencies.sh
```

### Configurar el script
```bash
chmod +x UbiUpLoad_v2.sh
```

---

## 📖 Modo de Uso

### Sintaxis básica
```bash
./UbiUpLoad_v2.sh [OPCIONES]
```

### Opciones disponibles

| Opción | Descripción | Ejemplo |
|--------|-------------|---------|
| `-c, --config FILE` | Archivo de configuración a subir **(requerido)** | `-c nuevo.cfg` |
| `-r, --range RANGE` | Rango de IP (formato: XXX.XXX.XXX) | `-r 192.168.1` |
| `-u, --user USER` | Usuario SSH (default: ubnt) | `-u admin` |
| `-p, --port PORT` | Puerto SSH (default: 22) | `-p 2222` |
| `-j, --jobs NUM` | Trabajos paralelos (default: 1) | `-j 5` |
| `-n, --dry-run` | Modo prueba (no aplica cambios) | `-n` |
| `-v, --verbose` | Modo verboso (más información) | `-v` |
| `--no-backup` | Deshabilitar backup automático | `--no-backup` |
| `-h, --help` | Muestra ayuda | `-h` |

---

## 💡 Ejemplos de Uso

### 1. Uso básico (modo interactivo)
```bash
./UbiUpLoad_v2.sh -c mi_configuracion.cfg -r 192.168.1
```
El script solicitará usuario, puerto y contraseña interactivamente.

### 2. Modo completo con todos los parámetros
```bash
./UbiUpLoad_v2.sh \
  --config nueva_config.cfg \
  --range 10.0.0 \
  --user admin \
  --port 22 \
  --verbose
```

### 3. Modo de prueba (dry-run) - RECOMENDADO PRIMERO
```bash
./UbiUpLoad_v2.sh -c test.cfg -r 172.16.1 --dry-run
```
Este modo NO aplica cambios, solo muestra qué se haría.

### 4. Despliegue sin backup (no recomendado)
```bash
./UbiUpLoad_v2.sh -c config.cfg -r 192.168.0 --no-backup
```

### 5. Despliegue con procesamiento paralelo
```bash
./UbiUpLoad_v2.sh -c config.cfg -r 10.10.10 -j 5 -v
```
Procesa hasta 5 dispositivos simultáneamente.

---

## 🔧 Flujo de Trabajo

```
┌─────────────────────────────────────────┐
│  1. Verificar dependencias              │
└───────────────┬─────────────────────────┘
                │
┌───────────────▼─────────────────────────┐
│  2. Validar archivo de configuración    │
└───────────────┬─────────────────────────┘
                │
┌───────────────▼─────────────────────────┐
│  3. Validar rango de IP                 │
└───────────────┬─────────────────────────┘
                │
┌───────────────▼─────────────────────────┐
│  4. Solicitar credenciales SSH          │
└───────────────┬─────────────────────────┘
                │
┌───────────────▼─────────────────────────┐
│  5. Confirmación del usuario            │
└───────────────┬─────────────────────────┘
                │
┌───────────────▼─────────────────────────┐
│  6. Backup de known_hosts               │
└───────────────┬─────────────────────────┘
                │
┌───────────────▼─────────────────────────┐
│  7. Escanear red (nmap)                 │
│     └─> Descubrir hosts activos         │
└───────────────┬─────────────────────────┘
                │
┌───────────────▼─────────────────────────┐
│  8. Para cada dispositivo:              │
│     ├─> Verificar conectividad SSH      │
│     ├─> Crear backup (opcional)         │
│     ├─> Subir configuración             │
│     ├─> Aplicar con cfgmtd              │
│     └─> Reiniciar dispositivo           │
└───────────────┬─────────────────────────┘
                │
┌───────────────▼─────────────────────────┐
│  9. Generar reporte final               │
│     ├─> Estadísticas                    │
│     ├─> Logs detallados                 │
│     └─> Lista de éxitos/fallos          │
└───────────────┬─────────────────────────┘
                │
┌───────────────▼─────────────────────────┐
│  10. Limpieza y restauración            │
│      └─> Restaurar known_hosts          │
└─────────────────────────────────────────┘
```

---

## 📂 Estructura de Archivos Generados

Después de ejecutar el script, se generan los siguientes directorios y archivos:

```
ubiupload/
├── UbiUpLoad_v2.sh              # Script principal
├── mi_configuracion.cfg         # Tu archivo de configuración
├── logs/                        # Directorio de logs
│   ├── ubiupload_20231105_143022.log      # Log detallado
│   └── report_20231105_143022.txt         # Reporte de resultados
└── backups/                     # Directorio de backups
    ├── backup_192.168.1.10_20231105_143022.cfg
    ├── backup_192.168.1.11_20231105_143022.cfg
    └── backup_192.168.1.12_20231105_143022.cfg
```

---

## 📊 Interpretación de Resultados

### Salida en pantalla

```
╔════════════════════════════════════════════════════╗
║              RESUMEN DE DESPLIEGUE                 ║
╚════════════════════════════════════════════════════╝

Total de hosts:      25
Exitosos:            23
Fallidos:             2
Omitidos (dry-run):   0

Duración:            185s

═══════════════════════════════════════
✓ Despliegue completado con advertencias (92% éxito)

Archivos generados:
  • Log:      ./logs/ubiupload_20231105_143022.log
  • Reporte:  ./logs/report_20231105_143022.txt
  • Backups:  ./backups/
```

### Códigos de salida
- `0` - Éxito completo (todos los dispositivos actualizados)
- `1` - Fallos parciales o totales

---

## 🛡️ Seguridad

### Mejoras de seguridad en v2.0

1. **Contraseña oculta**: Uso de `read -s` para entrada segura
2. **Backup de known_hosts**: No borra permanentemente los fingerprints SSH
3. **Validaciones estrictas**: Verificación de archivos, IPs y puertos
4. **Logging completo**: Auditoría de todas las operaciones
5. **Backups automáticos**: Respaldo antes de cambios
6. **Modo dry-run**: Prueba sin riesgos
7. **Confirmación requerida**: No aplica cambios sin confirmación

### Recomendaciones de seguridad

- ⚠️ **NO almacenar contraseñas en scripts** - Siempre ingresarlas manualmente
- ⚠️ **Usar modo dry-run primero** - Verificar qué se va a hacer
- ⚠️ **Mantener backups** - Siempre habilitar `--backup`
- ⚠️ **Red aislada** - Ejecutar en red de gestión separada si es posible
- ⚠️ **Revisar logs** - Verificar logs después de cada despliegue

---

## 🐛 Solución de Problemas

### Error: "Dependencia faltante"
```bash
# Instalar dependencias manualmente
sudo apt-get install nmap sshpass openssh-client
```

### Error: "No se pudo conectar por SSH"
- Verificar que el puerto SSH es correcto (default: 22)
- Verificar credenciales (usuario/contraseña)
- Verificar firewall del dispositivo
- Probar conexión manual: `ssh usuario@ip -p puerto`

### Error: "Archivo de configuración no existe"
```bash
# Verificar que el archivo existe
ls -lh mi_config.cfg

# Usar ruta absoluta si es necesario
./UbiUpLoad_v2.sh -c /ruta/completa/mi_config.cfg -r 192.168.1
```

### Error: "Permission denied"
```bash
# Dar permisos de ejecución
chmod +x UbiUpLoad_v2.sh
```

### Despliegue muy lento
- Reducir el timeout de nmap: editar línea 434
- Usar procesamiento paralelo: `-j 3` o `-j 5`
- Verificar latencia de red

### Algunos dispositivos fallan
1. Revisar logs en `./logs/ubiupload_*.log`
2. Verificar conectividad individual: `ping IP`
3. Intentar conexión SSH manual
4. Revisar versión de firmware del dispositivo

---

## 📈 Optimizaciones y Mejoras Incluidas

### vs Versión Original (v1.0)

| Característica | v1.0 | v2.0 |
|----------------|------|------|
| Manejo de errores | ❌ No | ✅ Completo |
| Logging | ❌ No | ✅ Detallado |
| Backup automático | ❌ No | ✅ Sí |
| Validaciones | ❌ No | ✅ Extensivas |
| Seguridad contraseña | ❌ Visible | ✅ Oculta |
| Modo dry-run | ❌ No | ✅ Sí |
| Reportes | ❌ No | ✅ Completos |
| Restaurar known_hosts | ❌ Borra | ✅ Restaura |
| Progreso visual | ⚠️ Básico | ✅ Detallado |
| Estadísticas | ❌ No | ✅ Sí |
| Colores y formato | ⚠️ Básico | ✅ Avanzado |
| Confirmación | ❌ No | ✅ Sí |

### Mejoras técnicas

- ✅ Uso de `set -euo pipefail` para modo estricto
- ✅ Variables readonly para configuración
- ✅ Funciones modulares y reutilizables
- ✅ Manejo de señales (SIGINT, SIGTERM)
- ✅ Cleanup automático con trap
- ✅ Timeouts en todas las operaciones de red
- ✅ Validación de formatos de entrada
- ✅ Logging multinivel (INFO, ERROR, WARNING, DEBUG)
- ✅ Timestamps en todas las operaciones

---

## 🔍 Comparación de Código

### Versión Original
```bash
# Borra TODOS los known_hosts sin backup
rm /home/$USER/.ssh/known_hosts

# Sin validación
read -p "--> Ingrese Rango: " IP

# Sin manejo de errores
sshpass -p ${PA} scp nuevo.cfg ${US}@${linea}:/tmp/1.cfg
```

### Versión 2.0
```bash
# Backup antes de modificar
cp "${known_hosts_file}" "${TEMP_KNOWN_HOSTS}"

# Con validación completa
if [[ ! "${IP_RANGE}" =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
    log_error "Formato de rango IP inválido"
    return 1
fi

# Con manejo de errores y timeout
if ! timeout 60 sshpass -p "${SSH_PASS}" scp \
     -o ConnectTimeout=10 \
     "${CONFIG_FILE}" "${SSH_USER}@${ip}:/tmp/new_config.cfg" 2>/dev/null; then
    log_error "Error subiendo archivo a ${ip}"
    return 1
fi
```

---

## 🤝 Contribuciones

Las contribuciones son bienvenidas. Por favor:

1. Fork el proyecto
2. Crea una rama para tu feature (`git checkout -b feature/mejora`)
3. Commit tus cambios (`git commit -am 'Agregar nueva funcionalidad'`)
4. Push a la rama (`git push origin feature/mejora`)
5. Abre un Pull Request

---

## 📝 Changelog

### v2.0 (2025-11-05)
- 🎉 Reescritura completa del script
- ✅ Manejo robusto de errores
- 📊 Sistema de logging y reportes
- 🔒 Mejoras de seguridad significativas
- 💾 Backup automático de configuraciones
- 🧪 Modo dry-run para pruebas
- 🎨 Interfaz mejorada con colores
- ⚡ Validaciones completas
- 📈 Estadísticas detalladas

### v1.0 (Original)
- ✅ Funcionalidad básica de despliegue
- ✅ Escaneo de red con nmap
- ✅ Despliegue SSH/SCP

---

## 📄 Licencia

MIT License - Ver archivo LICENSE para más detalles

---

## 👤 Autor

**Ariel Anonis** - [@ariel_anonis](https://twitter.com/ariel_anonis)

Versión mejorada por: Claude AI (Anthropic)

---

## ⭐ Soporte

Si este proyecto te fue útil, considera:
- ⭐ Darle una estrella en GitHub
- 🐛 Reportar bugs o sugerencias en Issues
- 📢 Compartir con otros administradores de red

---

## 🔗 Enlaces Útiles

- [Documentación Ubiquiti](https://help.ui.com/)
- [Guía de cfgmtd](https://help.ui.com/hc/en-us/articles/204952244)
- [Nmap Documentation](https://nmap.org/docs.html)
- [SSH Best Practices](https://www.ssh.com/academy/ssh/command)

---

## ⚠️ Disclaimer

Este software se proporciona "tal cual", sin garantías de ningún tipo. El autor no se hace responsable de daños causados por el uso de este software. Siempre prueba en entornos de desarrollo antes de usar en producción.

**Recomendación**: Siempre mantén backups actualizados de tus configuraciones antes de desplegar cambios masivos.

---

**¿Preguntas? ¿Sugerencias?** Abre un issue en GitHub o contacta al autor.
