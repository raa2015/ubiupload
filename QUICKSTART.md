# 🚀 Guía Rápida de Inicio - UbiUpLoad v2.0

## ⏱️ Instalación en 5 minutos

### Paso 1: Clonar o descargar el proyecto
```bash
cd /home/tu_usuario
git clone https://github.com/tu_usuario/ubiupload.git
cd ubiupload
```

### Paso 2: Instalar dependencias
```bash
chmod +x install_dependencies.sh
sudo ./install_dependencies.sh
```

### Paso 3: Validar el entorno
```bash
chmod +x validate_environment.sh
./validate_environment.sh
```

### Paso 4: Dar permisos de ejecución
```bash
chmod +x UbiUpLoad_v2.sh
```

---

## 📝 Primer Uso

### 1. Obtener un archivo de configuración .cfg

Conéctate a un dispositivo Ubiquiti y descarga su configuración:

```bash
# Ejemplo: descargar configuración de un NanoStation
scp ubnt@192.168.1.20:/tmp/system.cfg ./base.cfg
```

### 2. Editar la configuración (opcional)

```bash
nano base.cfg
# Modifica los parámetros necesarios
```

### 3. Probar en modo DRY-RUN (recomendado)

```bash
./UbiUpLoad_v2.sh -c base.cfg -r 192.168.1 --dry-run
```

Esto NO aplicará cambios, solo muestra qué se haría.

### 4. Desplegar en producción

```bash
./UbiUpLoad_v2.sh -c base.cfg -r 192.168.1 -v
```

El script pedirá:
- Usuario SSH (default: ubnt)
- Puerto SSH (default: 22)
- Contraseña SSH (oculta)
- Confirmación antes de aplicar

---

## 🎯 Casos de Uso Comunes

### Caso 1: Red pequeña (< 20 dispositivos)
```bash
./UbiUpLoad_v2.sh -c nueva_config.cfg -r 10.0.0
```

### Caso 2: Red grande (> 50 dispositivos)
```bash
# Usar procesamiento paralelo
./UbiUpLoad_v2.sh -c nueva_config.cfg -r 172.16.1 -j 5 -v
```

### Caso 3: Puerto SSH no estándar
```bash
./UbiUpLoad_v2.sh -c config.cfg -r 192.168.0 -p 2222
```

### Caso 4: Usuario diferente
```bash
./UbiUpLoad_v2.sh -c config.cfg -r 10.10.10 -u admin
```

### Caso 5: Sin backups (no recomendado)
```bash
./UbiUpLoad_v2.sh -c config.cfg -r 192.168.1 --no-backup
```

---

## 📊 Interpretar Resultados

### Salida exitosa:
```
✓ Despliegue 100% exitoso

Total de hosts:      15
Exitosos:            15
Fallidos:             0
```

### Salida con errores parciales:
```
⚠ Despliegue completado con advertencias (87% éxito)

Total de hosts:      15
Exitosos:            13
Fallidos:             2
```

**Acción**: Revisa los logs en `./logs/ubiupload_*.log` para ver qué falló.

---

## 🔍 Verificar Resultados

### Revisar logs
```bash
# Ver el último log
tail -f logs/ubiupload_*.log

# Ver todos los logs
ls -lh logs/
```

### Revisar backups
```bash
# Ver backups creados
ls -lh backups/

# Ver contenido de un backup
cat backups/backup_192.168.1.10_20231105_143022.cfg
```

### Revisar reporte
```bash
# Ver el último reporte
cat logs/report_*.txt
```

---

## 🐛 Solución Rápida de Problemas

### "Dependencia faltante: sshpass"
```bash
sudo apt-get install sshpass
```

### "Permission denied"
```bash
chmod +x UbiUpLoad_v2.sh
```

### "No se encontraron hosts activos"
- Verifica el rango de IP
- Verifica conectividad de red: `ping 192.168.1.1`
- Prueba escaneo manual: `nmap -sn 192.168.1.*`

### "No se pudo conectar por SSH"
- Verifica credenciales
- Prueba conexión manual: `ssh ubnt@192.168.1.10`
- Verifica puerto: `-p 22` o el puerto correcto

---

## 📚 Más Información

- **Manual completo**: Ver `README_v2.md`
- **Ayuda del script**: `./UbiUpLoad_v2.sh --help`
- **Validación**: `./validate_environment.sh`

---

## ⚡ Comandos de Referencia Rápida

```bash
# Ayuda
./UbiUpLoad_v2.sh --help

# Validar entorno
./validate_environment.sh

# Modo dry-run
./UbiUpLoad_v2.sh -c config.cfg -r 192.168.1 -n

# Modo verboso
./UbiUpLoad_v2.sh -c config.cfg -r 192.168.1 -v

# Procesamiento paralelo
./UbiUpLoad_v2.sh -c config.cfg -r 192.168.1 -j 5

# Todo junto
./UbiUpLoad_v2.sh -c config.cfg -r 192.168.1 -u admin -p 2222 -j 3 -v
```

---

## ✅ Checklist de Pre-Despliegue

- [ ] Dependencias instaladas (`./validate_environment.sh`)
- [ ] Archivo .cfg preparado y validado
- [ ] Rango de IP correcto
- [ ] Credenciales SSH verificadas
- [ ] Prueba en dry-run exitosa
- [ ] Backups habilitados
- [ ] Espacio en disco suficiente
- [ ] Ventana de mantenimiento coordinada
- [ ] Plan de rollback preparado

---

## 🆘 Soporte

¿Problemas? Revisa:
1. `./validate_environment.sh` - Validar configuración
2. `./logs/` - Logs detallados
3. `README_v2.md` - Documentación completa
4. GitHub Issues - Reportar bugs

---

**¡Listo! Ahora estás preparado para usar UbiUpLoad v2.0** 🎉
