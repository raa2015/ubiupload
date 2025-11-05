#!/bin/bash
################################################################################
# Script de instalación de dependencias para UbiUpLoad v2.0
# Detecta automáticamente el sistema operativo e instala las dependencias
################################################################################

set -e

# Colores
RED='\e[1;31m'
GREEN='\e[1;32m'
YELLOW='\e[1;33m'
BLUE='\e[1;34m'
RESET='\e[0m'

echo -e "${BLUE}╔════════════════════════════════════════════════════╗${RESET}"
echo -e "${BLUE}║    Instalador de Dependencias - UbiUpLoad v2.0    ║${RESET}"
echo -e "${BLUE}╚════════════════════════════════════════════════════╝${RESET}"
echo ""

# Verificar si se ejecuta como root
if [[ $EUID -ne 0 ]]; then
   echo -e "${YELLOW}⚠ Este script debe ejecutarse como root${RESET}"
   echo "Intenta: sudo $0"
   exit 1
fi

# Detectar sistema operativo
detect_os() {
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        OS=$ID
        OS_VERSION=$VERSION_ID
    elif [[ -f /etc/debian_version ]]; then
        OS="debian"
    elif [[ -f /etc/redhat-release ]]; then
        OS="rhel"
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        OS="macos"
    else
        OS="unknown"
    fi

    echo -e "${BLUE}Sistema detectado:${RESET} $OS"
    echo ""
}

# Instalar en Debian/Ubuntu
install_debian() {
    echo -e "${GREEN}Instalando dependencias en Debian/Ubuntu...${RESET}"

    apt-get update
    apt-get install -y nmap sshpass openssh-client

    echo -e "${GREEN}✓ Instalación completada${RESET}"
}

# Instalar en RHEL/CentOS/Fedora
install_rhel() {
    echo -e "${GREEN}Instalando dependencias en RHEL/CentOS/Fedora...${RESET}"

    # Intentar con dnf primero (Fedora/RHEL 8+)
    if command -v dnf &> /dev/null; then
        dnf install -y nmap sshpass openssh-clients
    else
        # Fallback a yum (RHEL 7/CentOS 7)
        yum install -y nmap sshpass openssh-clients
    fi

    echo -e "${GREEN}✓ Instalación completada${RESET}"
}

# Instalar en Arch Linux
install_arch() {
    echo -e "${GREEN}Instalando dependencias en Arch Linux...${RESET}"

    pacman -S --noconfirm nmap sshpass openssh

    echo -e "${GREEN}✓ Instalación completada${RESET}"
}

# Instalar en macOS
install_macos() {
    echo -e "${GREEN}Instalando dependencias en macOS...${RESET}"

    # Verificar si Homebrew está instalado
    if ! command -v brew &> /dev/null; then
        echo -e "${RED}✗ Homebrew no está instalado${RESET}"
        echo "Instala Homebrew desde: https://brew.sh"
        exit 1
    fi

    brew install nmap
    brew install hudochenkov/sshpass/sshpass

    echo -e "${GREEN}✓ Instalación completada${RESET}"
}

# Verificar instalación
verify_installation() {
    echo ""
    echo -e "${BLUE}Verificando instalación...${RESET}"
    echo ""

    local deps=("nmap" "sshpass" "ssh" "scp")
    local all_ok=1

    for dep in "${deps[@]}"; do
        if command -v "$dep" &> /dev/null; then
            echo -e "${GREEN}✓${RESET} $dep: $(command -v $dep)"
        else
            echo -e "${RED}✗${RESET} $dep: NO ENCONTRADO"
            all_ok=0
        fi
    done

    echo ""

    if [[ $all_ok -eq 1 ]]; then
        echo -e "${GREEN}╔════════════════════════════════════════════════════╗${RESET}"
        echo -e "${GREEN}║     ✓ Todas las dependencias están instaladas     ║${RESET}"
        echo -e "${GREEN}╚════════════════════════════════════════════════════╝${RESET}"
        echo ""
        echo -e "${BLUE}Ahora puedes ejecutar:${RESET}"
        echo "  chmod +x UbiUpLoad_v2.sh"
        echo "  ./UbiUpLoad_v2.sh --help"
        return 0
    else
        echo -e "${RED}╔════════════════════════════════════════════════════╗${RESET}"
        echo -e "${RED}║      ✗ Algunas dependencias no se instalaron      ║${RESET}"
        echo -e "${RED}╚════════════════════════════════════════════════════╝${RESET}"
        return 1
    fi
}

# Main
detect_os

case "$OS" in
    ubuntu|debian|linuxmint|pop)
        install_debian
        ;;
    rhel|centos|fedora|rocky|almalinux)
        install_rhel
        ;;
    arch|manjaro)
        install_arch
        ;;
    macos)
        install_macos
        ;;
    *)
        echo -e "${RED}✗ Sistema operativo no soportado: $OS${RESET}"
        echo ""
        echo "Por favor instala manualmente:"
        echo "  - nmap"
        echo "  - sshpass"
        echo "  - openssh-client (ssh y scp)"
        exit 1
        ;;
esac

verify_installation
