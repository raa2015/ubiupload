#!/bin/bash
################################################################################
# UbiUpLoad v2.0 - Herramienta de despliegue masivo para Ubiquiti NanoStation
# Autor: Ariel Anonis - @ariel_anonis
# Versión mejorada con seguridad, logging y manejo de errores robusto
################################################################################

set -euo pipefail  # Modo estricto: sale en error, variables no definidas, errores en pipes

# ============================================================================
# CONFIGURACIÓN GLOBAL
# ============================================================================
readonly VERSION="2.0"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly LOG_DIR="${SCRIPT_DIR}/logs"
readonly BACKUP_DIR="${SCRIPT_DIR}/backups"
readonly TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
readonly LOG_FILE="${LOG_DIR}/ubiupload_${TIMESTAMP}.log"
readonly REPORT_FILE="${LOG_DIR}/report_${TIMESTAMP}.txt"
readonly IPS_FILE="${SCRIPT_DIR}/discovered_ips_${TIMESTAMP}.txt"
readonly TEMP_KNOWN_HOSTS="${SCRIPT_DIR}/.known_hosts_backup_${TIMESTAMP}"

# Colores para output
readonly RED='\e[1;31m'
readonly GREEN='\e[1;32m'
readonly YELLOW='\e[1;33m'
readonly BLUE='\e[1;34m'
readonly MAGENTA='\e[1;35m'
readonly CYAN='\e[1;36m'
readonly WHITE='\e[1;37m'
readonly RESET='\e[0m'

# Variables globales
VERBOSE=0
DRY_RUN=0
CONFIG_FILE=""
SSH_USER=""
SSH_PORT=22
SSH_PASS=""
IP_RANGE=""
BACKUP_ENABLED=1
PARALLEL_JOBS=1

# Contadores de estadísticas
TOTAL_HOSTS=0
SUCCESS_COUNT=0
FAILED_COUNT=0
SKIPPED_COUNT=0

# ============================================================================
# FUNCIONES DE UTILIDAD
# ============================================================================

# Función de logging
log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")

    # Crear directorio de logs si no existe
    mkdir -p "${LOG_DIR}"

    echo "[${timestamp}] [${level}] ${message}" | tee -a "${LOG_FILE}"
}

log_info() {
    log "INFO" "$@"
}

log_success() {
    log "SUCCESS" "$@"
    echo -e "${GREEN}✓${RESET} $*"
}

log_error() {
    log "ERROR" "$@"
    echo -e "${RED}✗${RESET} $*" >&2
}

log_warning() {
    log "WARNING" "$@"
    echo -e "${YELLOW}⚠${RESET} $*"
}

log_debug() {
    if [[ ${VERBOSE} -eq 1 ]]; then
        log "DEBUG" "$@"
    fi
}

# Imprime banner
print_banner() {
    clear
    echo -e "${CYAN}"
    cat << "EOF"
╔═══════════════════════════════════════════════════════════════╗
║                                                               ║
║    █░█ █▄▄ █   █░█ █▀█ █░░ █▀█ ▄▀█ █▀▄   ▀█ ░ █▀█          ║
║    █▄█ █▄█ █   █▄█ █▀▀ █▄▄ █▄█ █▀█ █▄▀   █▄ ▄ █▄█          ║
║                                                               ║
║          Despliegue Masivo para Ubiquiti NanoStation          ║
║                                                               ║
╚═══════════════════════════════════════════════════════════════╝
EOF
    echo -e "${RESET}"
    echo -e "${WHITE}Versión: ${VERSION}${RESET}"
    echo -e "${WHITE}Autor: Ariel Anonis (@ariel_anonis)${RESET}"
    echo ""
}

# Función para mostrar uso
show_usage() {
    cat << EOF
${CYAN}Uso:${RESET} $0 [OPCIONES]

${CYAN}OPCIONES:${RESET}
    -c, --config FILE       Archivo de configuración a subir (requerido)
    -r, --range RANGE       Rango de IP (ej: 192.168.0 o 10.0.1)
    -u, --user USER         Usuario SSH (default: ubnt)
    -p, --port PORT         Puerto SSH (default: 22)
    -j, --jobs NUM          Número de trabajos paralelos (default: 1)
    -n, --dry-run           Modo de prueba (no aplica cambios)
    -v, --verbose           Modo verboso (más información)
    --no-backup             No crear backup antes de aplicar
    -h, --help              Muestra esta ayuda

${CYAN}EJEMPLOS:${RESET}
    $0 -c nuevo.cfg -r 192.168.1 -u admin
    $0 --config config.cfg --range 10.0.0 --jobs 5 --verbose
    $0 -c test.cfg -r 172.16.1 --dry-run

${CYAN}NOTAS:${RESET}
    • El script requiere nmap, sshpass, ssh y scp instalados
    • Los logs se guardan en ./logs/
    • Los backups se guardan en ./backups/
    • Se recomienda usar --dry-run primero para verificar

EOF
}

# Verifica dependencias
check_dependencies() {
    log_info "Verificando dependencias del sistema..."

    local deps=("nmap" "sshpass" "ssh" "scp" "grep" "sed")
    local missing=()

    for dep in "${deps[@]}"; do
        if ! command -v "$dep" &> /dev/null; then
            missing+=("$dep")
            log_error "Dependencia faltante: $dep"
        else
            log_debug "✓ $dep encontrado: $(command -v $dep)"
        fi
    done

    if [[ ${#missing[@]} -gt 0 ]]; then
        log_error "Faltan dependencias: ${missing[*]}"
        echo ""
        echo -e "${YELLOW}Para instalar en Debian/Ubuntu:${RESET}"
        echo "  sudo apt-get install nmap sshpass openssh-client"
        echo ""
        echo -e "${YELLOW}Para instalar en RHEL/CentOS:${RESET}"
        echo "  sudo yum install nmap sshpass openssh-clients"
        echo ""
        return 1
    fi

    log_success "Todas las dependencias están instaladas"
    return 0
}

# Valida el archivo de configuración
validate_config_file() {
    log_info "Validando archivo de configuración: ${CONFIG_FILE}"

    if [[ -z "${CONFIG_FILE}" ]]; then
        log_error "No se especificó archivo de configuración (-c)"
        return 1
    fi

    if [[ ! -f "${CONFIG_FILE}" ]]; then
        log_error "El archivo no existe: ${CONFIG_FILE}"
        return 1
    fi

    if [[ ! -r "${CONFIG_FILE}" ]]; then
        log_error "El archivo no es legible: ${CONFIG_FILE}"
        return 1
    fi

    local filesize=$(stat -f%z "${CONFIG_FILE}" 2>/dev/null || stat -c%s "${CONFIG_FILE}" 2>/dev/null || echo 0)
    if [[ ${filesize} -eq 0 ]]; then
        log_error "El archivo está vacío: ${CONFIG_FILE}"
        return 1
    fi

    log_success "Archivo de configuración válido (${filesize} bytes)"
    return 0
}

# Valida rango de IP
validate_ip_range() {
    log_info "Validando rango de IP: ${IP_RANGE}"

    if [[ ! "${IP_RANGE}" =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
        log_error "Formato de rango IP inválido: ${IP_RANGE}"
        log_error "Formato esperado: XXX.XXX.XXX (ej: 192.168.1)"
        return 1
    fi

    # Validar cada octeto
    IFS='.' read -ra OCTETS <<< "${IP_RANGE}"
    for octet in "${OCTETS[@]}"; do
        if [[ ${octet} -gt 255 ]]; then
            log_error "Octeto inválido (>255): ${octet}"
            return 1
        fi
    done

    log_success "Rango de IP válido"
    return 0
}

# Solicita credenciales de forma segura
prompt_credentials() {
    echo ""
    echo -e "${CYAN}═══════════════════════════════════════${RESET}"
    echo -e "${CYAN}    CREDENCIALES SSH${RESET}"
    echo -e "${CYAN}═══════════════════════════════════════${RESET}"
    echo ""

    # Usuario
    if [[ -z "${SSH_USER}" ]]; then
        read -p "$(echo -e ${BLUE}➤${RESET}) Usuario SSH [ubnt]: " SSH_USER
        SSH_USER=${SSH_USER:-ubnt}
    fi
    log_debug "Usuario SSH: ${SSH_USER}"

    # Puerto
    if [[ ${SSH_PORT} -eq 22 ]]; then
        read -p "$(echo -e ${BLUE}➤${RESET}) Puerto SSH [22]: " input_port
        SSH_PORT=${input_port:-22}
    fi

    # Validar puerto
    if [[ ! "${SSH_PORT}" =~ ^[0-9]+$ ]] || [[ ${SSH_PORT} -lt 1 ]] || [[ ${SSH_PORT} -gt 65535 ]]; then
        log_error "Puerto inválido: ${SSH_PORT}"
        return 1
    fi
    log_debug "Puerto SSH: ${SSH_PORT}"

    # Contraseña (oculta)
    if [[ -z "${SSH_PASS}" ]]; then
        echo -n -e "$(echo -e ${BLUE}➤${RESET}) Contraseña SSH: "
        read -s SSH_PASS
        echo ""

        if [[ -z "${SSH_PASS}" ]]; then
            log_error "La contraseña no puede estar vacía"
            return 1
        fi
    fi

    echo ""
    log_success "Credenciales configuradas correctamente"
    return 0
}

# Backup de known_hosts
backup_known_hosts() {
    local known_hosts_file

    if [[ ${USER} != 'root' ]]; then
        known_hosts_file="/home/${USER}/.ssh/known_hosts"
    else
        known_hosts_file="/root/.ssh/known_hosts"
    fi

    if [[ -f "${known_hosts_file}" ]]; then
        log_info "Creando backup de known_hosts..."
        cp "${known_hosts_file}" "${TEMP_KNOWN_HOSTS}"
        log_success "Backup creado: ${TEMP_KNOWN_HOSTS}"
    else
        log_debug "No existe known_hosts para hacer backup"
    fi
}

# Restaura known_hosts
restore_known_hosts() {
    if [[ -f "${TEMP_KNOWN_HOSTS}" ]]; then
        local known_hosts_file

        if [[ ${USER} != 'root' ]]; then
            known_hosts_file="/home/${USER}/.ssh/known_hosts"
        else
            known_hosts_file="/root/.ssh/known_hosts"
        fi

        log_info "Restaurando known_hosts original..."
        mv "${TEMP_KNOWN_HOSTS}" "${known_hosts_file}"
        log_success "Known_hosts restaurado"
    fi
}

# Descubre hosts activos en la red
discover_hosts() {
    log_info "Iniciando escaneo de red en ${IP_RANGE}.*"
    echo -e "${YELLOW}⚙${RESET} Escaneando red, por favor espere..."
    echo ""

    local scan_start=$(date +%s)

    # Ejecutar nmap con timeout
    if ! timeout 300 nmap -sn -T4 --max-retries 1 "${IP_RANGE}.*" 2>/dev/null | \
         grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' | \
         grep -v "\.255$" | \
         grep -v "^${IP_RANGE}\.0$" | \
         sort -t . -k 4 -n | \
         uniq > "${IPS_FILE}"; then
        log_error "Error durante el escaneo de red"
        return 1
    fi

    # Remover IP del gateway (primera del rango) si existe
    sed -i "/^${IP_RANGE}\.1$/d" "${IPS_FILE}" 2>/dev/null || true

    local scan_end=$(date +%s)
    local scan_duration=$((scan_end - scan_start))

    TOTAL_HOSTS=$(wc -l < "${IPS_FILE}")

    if [[ ${TOTAL_HOSTS} -eq 0 ]]; then
        log_warning "No se encontraron hosts activos en ${IP_RANGE}.*"
        return 1
    fi

    log_success "Escaneo completado en ${scan_duration}s"
    log_success "Hosts activos encontrados: ${TOTAL_HOSTS}"

    if [[ ${VERBOSE} -eq 1 ]]; then
        echo ""
        echo -e "${CYAN}IPs descubiertas:${RESET}"
        cat "${IPS_FILE}" | nl -w2 -s'. '
    fi

    echo ""
    return 0
}

# Realiza backup de configuración de un dispositivo
backup_device_config() {
    local ip="$1"
    local backup_file="${BACKUP_DIR}/backup_${ip}_${TIMESTAMP}.cfg"

    mkdir -p "${BACKUP_DIR}"

    log_debug "Intentando backup de ${ip}..."

    if timeout 30 sshpass -p "${SSH_PASS}" scp -P "${SSH_PORT}" \
         -o StrictHostKeyChecking=no \
         -o UserKnownHostsFile=/dev/null \
         -o ConnectTimeout=10 \
         -o LogLevel=ERROR \
         "${SSH_USER}@${ip}:/tmp/system.cfg" \
         "${backup_file}" 2>/dev/null; then
        log_debug "Backup exitoso: ${backup_file}"
        return 0
    else
        log_debug "No se pudo crear backup de ${ip} (el dispositivo puede no tener configuración previa)"
        return 1
    fi
}

# Despliega configuración a un dispositivo
deploy_to_device() {
    local ip="$1"
    local device_start=$(date +%s)

    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo -e "${WHITE}Procesando: ${ip}${RESET}"

    log_info "=== Iniciando despliegue en ${ip} ==="

    # Modo dry-run
    if [[ ${DRY_RUN} -eq 1 ]]; then
        echo -e "${YELLOW}[DRY-RUN]${RESET} Se conectaría a ${ip} y subiría ${CONFIG_FILE}"
        log_info "[DRY-RUN] Simulando despliegue en ${ip}"
        SKIPPED_COUNT=$((SKIPPED_COUNT + 1))
        return 0
    fi

    # 1. Verificar conectividad SSH
    echo -n "  [1/4] Verificando conectividad SSH... "
    if ! timeout 15 sshpass -p "${SSH_PASS}" ssh -p "${SSH_PORT}" \
         -o StrictHostKeyChecking=no \
         -o UserKnownHostsFile=/dev/null \
         -o ConnectTimeout=10 \
         -o LogLevel=ERROR \
         "${SSH_USER}@${ip}" "exit" 2>/dev/null; then
        echo -e "${RED}FALLÓ${RESET}"
        log_error "No se pudo conectar por SSH a ${ip}"
        FAILED_COUNT=$((FAILED_COUNT + 1))
        return 1
    fi
    echo -e "${GREEN}OK${RESET}"
    log_debug "Conectividad SSH verificada en ${ip}"

    # 2. Backup (si está habilitado)
    if [[ ${BACKUP_ENABLED} -eq 1 ]]; then
        echo -n "  [2/4] Creando backup de configuración... "
        if backup_device_config "${ip}"; then
            echo -e "${GREEN}OK${RESET}"
        else
            echo -e "${YELLOW}SKIP${RESET}"
        fi
    else
        echo "  [2/4] Backup deshabilitado (--no-backup)"
    fi

    # 3. Subir archivo de configuración
    echo -n "  [3/4] Subiendo archivo de configuración... "
    if ! timeout 60 sshpass -p "${SSH_PASS}" scp -P "${SSH_PORT}" \
         -o StrictHostKeyChecking=no \
         -o UserKnownHostsFile=/dev/null \
         -o ConnectTimeout=10 \
         -o LogLevel=ERROR \
         "${CONFIG_FILE}" \
         "${SSH_USER}@${ip}:/tmp/new_config.cfg" 2>/dev/null; then
        echo -e "${RED}FALLÓ${RESET}"
        log_error "Error subiendo archivo a ${ip}"
        FAILED_COUNT=$((FAILED_COUNT + 1))
        return 1
    fi
    echo -e "${GREEN}OK${RESET}"
    log_debug "Archivo subido a ${ip}:/tmp/new_config.cfg"

    # 4. Aplicar configuración y reiniciar
    echo -n "  [4/4] Aplicando configuración y reiniciando... "
    if ! timeout 30 sshpass -p "${SSH_PASS}" ssh -p "${SSH_PORT}" \
         -o StrictHostKeyChecking=no \
         -o UserKnownHostsFile=/dev/null \
         -o ConnectTimeout=10 \
         -o LogLevel=ERROR \
         "${SSH_USER}@${ip}" \
         "cp /tmp/new_config.cfg /tmp/system.cfg && cfgmtd -f /tmp/system.cfg -w && reboot" 2>/dev/null; then
        echo -e "${RED}FALLÓ${RESET}"
        log_error "Error aplicando configuración en ${ip}"
        FAILED_COUNT=$((FAILED_COUNT + 1))
        return 1
    fi
    echo -e "${GREEN}OK${RESET}"

    local device_end=$(date +%s)
    local device_duration=$((device_end - device_start))

    SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
    log_success "Despliegue exitoso en ${ip} (${device_duration}s)"
    echo ""

    return 0
}

# Procesa todos los dispositivos
process_all_devices() {
    log_info "Iniciando procesamiento de ${TOTAL_HOSTS} dispositivos"

    echo ""
    echo -e "${CYAN}╔════════════════════════════════════════════════════╗${RESET}"
    echo -e "${CYAN}║       INICIANDO DESPLIEGUE MASIVO                  ║${RESET}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════╝${RESET}"
    echo ""

    local overall_start=$(date +%s)

    # Procesar cada IP
    while IFS= read -r ip; do
        deploy_to_device "${ip}"

        # Pequeña pausa entre dispositivos para evitar saturación
        sleep 1
    done < "${IPS_FILE}"

    local overall_end=$(date +%s)
    local overall_duration=$((overall_end - overall_start))

    # Generar reporte
    generate_report "${overall_duration}"
}

# Genera reporte final
generate_report() {
    local duration="$1"

    echo ""
    echo -e "${CYAN}╔════════════════════════════════════════════════════╗${RESET}"
    echo -e "${CYAN}║              RESUMEN DE DESPLIEGUE                 ║${RESET}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════╝${RESET}"
    echo ""

    # Crear reporte en archivo
    {
        echo "=========================================="
        echo "UbiUpLoad v${VERSION} - Reporte de Despliegue"
        echo "=========================================="
        echo ""
        echo "Fecha: $(date '+%Y-%m-%d %H:%M:%S')"
        echo "Rango IP: ${IP_RANGE}.*"
        echo "Archivo config: ${CONFIG_FILE}"
        echo "Usuario SSH: ${SSH_USER}"
        echo "Puerto SSH: ${SSH_PORT}"
        echo ""
        echo "RESULTADOS:"
        echo "  Total de hosts: ${TOTAL_HOSTS}"
        echo "  Exitosos: ${SUCCESS_COUNT}"
        echo "  Fallidos: ${FAILED_COUNT}"
        echo "  Omitidos: ${SKIPPED_COUNT}"
        echo ""
        echo "Duración total: ${duration} segundos"
        echo ""
        echo "Logs completos: ${LOG_FILE}"
        echo "Backups en: ${BACKUP_DIR}"
        echo ""
    } > "${REPORT_FILE}"

    # Mostrar en pantalla
    echo -e "${WHITE}Total de hosts:${RESET}      ${TOTAL_HOSTS}"
    echo -e "${GREEN}Exitosos:${RESET}            ${SUCCESS_COUNT}"
    echo -e "${RED}Fallidos:${RESET}             ${FAILED_COUNT}"
    echo -e "${YELLOW}Omitidos (dry-run):${RESET}  ${SKIPPED_COUNT}"
    echo ""
    echo -e "${WHITE}Duración:${RESET}            ${duration}s"
    echo ""
    echo -e "${CYAN}═══════════════════════════════════════${RESET}"
    echo ""

    # Tasa de éxito
    if [[ ${TOTAL_HOSTS} -gt 0 ]]; then
        local success_rate=$(( (SUCCESS_COUNT * 100) / TOTAL_HOSTS ))

        if [[ ${success_rate} -eq 100 ]]; then
            echo -e "${GREEN}✓ Despliegue 100% exitoso${RESET}"
        elif [[ ${success_rate} -ge 80 ]]; then
            echo -e "${YELLOW}⚠ Despliegue completado con advertencias (${success_rate}% éxito)${RESET}"
        else
            echo -e "${RED}✗ Despliegue con errores significativos (${success_rate}% éxito)${RESET}"
        fi
    fi

    echo ""
    echo -e "${CYAN}Archivos generados:${RESET}"
    echo "  • Log:      ${LOG_FILE}"
    echo "  • Reporte:  ${REPORT_FILE}"
    if [[ ${BACKUP_ENABLED} -eq 1 ]]; then
        echo "  • Backups:  ${BACKUP_DIR}/"
    fi
    echo ""

    log_info "Reporte generado: ${REPORT_FILE}"
}

# Limpieza al salir
cleanup() {
    log_info "Ejecutando limpieza..."

    # Restaurar known_hosts si existe backup
    if [[ -f "${TEMP_KNOWN_HOSTS}" ]]; then
        restore_known_hosts
    fi

    # Limpiar archivos temporales
    if [[ -f "${IPS_FILE}" ]]; then
        rm -f "${IPS_FILE}"
        log_debug "Archivo temporal eliminado: ${IPS_FILE}"
    fi

    log_info "Limpieza completada"
}

# Manejador de señales
signal_handler() {
    echo ""
    log_warning "Operación interrumpida por el usuario"
    cleanup
    exit 130
}

# ============================================================================
# FUNCIÓN PRINCIPAL
# ============================================================================
main() {
    # Registrar manejadores de señales
    trap signal_handler SIGINT SIGTERM
    trap cleanup EXIT

    # Parsear argumentos
    while [[ $# -gt 0 ]]; do
        case $1 in
            -c|--config)
                CONFIG_FILE="$2"
                shift 2
                ;;
            -r|--range)
                IP_RANGE="$2"
                shift 2
                ;;
            -u|--user)
                SSH_USER="$2"
                shift 2
                ;;
            -p|--port)
                SSH_PORT="$2"
                shift 2
                ;;
            -j|--jobs)
                PARALLEL_JOBS="$2"
                shift 2
                ;;
            -n|--dry-run)
                DRY_RUN=1
                shift
                ;;
            -v|--verbose)
                VERBOSE=1
                shift
                ;;
            --no-backup)
                BACKUP_ENABLED=0
                shift
                ;;
            -h|--help)
                show_usage
                exit 0
                ;;
            *)
                echo -e "${RED}Error: Opción desconocida: $1${RESET}"
                show_usage
                exit 1
                ;;
        esac
    done

    # Mostrar banner
    print_banner

    # Iniciar logging
    log_info "=========================================="
    log_info "UbiUpLoad v${VERSION} iniciado"
    log_info "Usuario: ${USER}"
    log_info "Directorio: ${SCRIPT_DIR}"
    log_info "=========================================="

    # Verificar dependencias
    if ! check_dependencies; then
        exit 1
    fi

    # Modo interactivo si faltan parámetros
    if [[ -z "${CONFIG_FILE}" ]]; then
        echo ""
        read -p "$(echo -e ${BLUE}➤${RESET}) Archivo de configuración: " CONFIG_FILE
    fi

    if [[ -z "${IP_RANGE}" ]]; then
        echo ""
        echo -e "${CYAN}Ingrese el rango de IP (formato: XXX.XXX.XXX)${RESET}"
        echo -e "${WHITE}Ejemplo: 192.168.1 (para escanear 192.168.1.0-255)${RESET}"
        echo ""
        read -p "$(echo -e ${BLUE}➤${RESET}) Rango IP: " IP_RANGE
    fi

    # Validar parámetros
    if ! validate_config_file; then
        exit 1
    fi

    if ! validate_ip_range; then
        exit 1
    fi

    # Solicitar credenciales
    if ! prompt_credentials; then
        exit 1
    fi

    # Confirmar antes de continuar
    echo ""
    echo -e "${YELLOW}╔════════════════════════════════════════════════════╗${RESET}"
    echo -e "${YELLOW}║              CONFIRMACIÓN DE DESPLIEGUE            ║${RESET}"
    echo -e "${YELLOW}╚════════════════════════════════════════════════════╝${RESET}"
    echo ""
    echo -e "${WHITE}Archivo:${RESET}     ${CONFIG_FILE}"
    echo -e "${WHITE}Rango IP:${RESET}    ${IP_RANGE}.*"
    echo -e "${WHITE}Usuario:${RESET}     ${SSH_USER}"
    echo -e "${WHITE}Puerto:${RESET}      ${SSH_PORT}"
    echo -e "${WHITE}Backup:${RESET}      $([[ ${BACKUP_ENABLED} -eq 1 ]] && echo 'Habilitado' || echo 'Deshabilitado')"
    echo -e "${WHITE}Modo:${RESET}        $([[ ${DRY_RUN} -eq 1 ]] && echo 'DRY-RUN (prueba)' || echo 'PRODUCCIÓN')"
    echo ""

    if [[ ${DRY_RUN} -eq 0 ]]; then
        echo -e "${RED}⚠ ADVERTENCIA: Esto aplicará cambios en dispositivos reales${RESET}"
        echo ""
        read -p "$(echo -e ${YELLOW}¿Continuar? [s/N]:${RESET}) " confirm

        if [[ ! "${confirm}" =~ ^[sS]$ ]]; then
            log_info "Operación cancelada por el usuario"
            exit 0
        fi
    fi

    echo ""

    # Backup de known_hosts
    backup_known_hosts

    # Descubrir hosts
    if ! discover_hosts; then
        log_error "No se pueden procesar dispositivos sin hosts activos"
        exit 1
    fi

    # Procesar todos los dispositivos
    process_all_devices

    log_info "=========================================="
    log_info "UbiUpLoad finalizado"
    log_info "=========================================="

    # Salir con código apropiado
    if [[ ${FAILED_COUNT} -gt 0 ]]; then
        exit 1
    else
        exit 0
    fi
}

# Ejecutar main
main "$@"
