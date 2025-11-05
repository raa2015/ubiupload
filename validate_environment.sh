#!/bin/bash
################################################################################
# Script de validación del entorno para UbiUpLoad v2.0
# Verifica que todo esté correctamente configurado antes de ejecutar
################################################################################

# Colores
RED='\e[1;31m'
GREEN='\e[1;32m'
YELLOW='\e[1;33m'
BLUE='\e[1;34m'
RESET='\e[0m'

echo -e "${BLUE}╔════════════════════════════════════════════════════╗${RESET}"
echo -e "${BLUE}║    Validador de Entorno - UbiUpLoad v2.0          ║${RESET}"
echo -e "${BLUE}╚════════════════════════════════════════════════════╝${RESET}"
echo ""

ISSUES=0

# 1. Verificar Bash version
echo -e "${BLUE}[1] Verificando versión de Bash...${RESET}"
BASH_VERSION_NUM=${BASH_VERSION:0:1}
if [[ $BASH_VERSION_NUM -ge 4 ]]; then
    echo -e "${GREEN}✓${RESET} Bash $BASH_VERSION"
else
    echo -e "${RED}✗${RESET} Bash $BASH_VERSION (se requiere >= 4.0)"
    ISSUES=$((ISSUES + 1))
fi
echo ""

# 2. Verificar dependencias
echo -e "${BLUE}[2] Verificando dependencias...${RESET}"
DEPS=("nmap" "sshpass" "ssh" "scp" "grep" "sed")
for dep in "${DEPS[@]}"; do
    if command -v "$dep" &> /dev/null; then
        VERSION=$(eval "$dep --version 2>&1 | head -1" || echo "versión desconocida")
        echo -e "${GREEN}✓${RESET} $dep: $(command -v $dep)"
    else
        echo -e "${RED}✗${RESET} $dep: NO ENCONTRADO"
        ISSUES=$((ISSUES + 1))
    fi
done
echo ""

# 3. Verificar permisos del script
echo -e "${BLUE}[3] Verificando permisos...${RESET}"
if [[ -f "UbiUpLoad_v2.sh" ]]; then
    if [[ -x "UbiUpLoad_v2.sh" ]]; then
        echo -e "${GREEN}✓${RESET} UbiUpLoad_v2.sh es ejecutable"
    else
        echo -e "${YELLOW}⚠${RESET} UbiUpLoad_v2.sh NO es ejecutable"
        echo "   Ejecuta: chmod +x UbiUpLoad_v2.sh"
        ISSUES=$((ISSUES + 1))
    fi
else
    echo -e "${RED}✗${RESET} UbiUpLoad_v2.sh no encontrado"
    ISSUES=$((ISSUES + 1))
fi
echo ""

# 4. Verificar estructura de directorios
echo -e "${BLUE}[4] Verificando estructura de archivos...${RESET}"
FILES=("UbiUpLoad_v2.sh" "README_v2.md" "install_dependencies.sh" ".gitignore")
for file in "${FILES[@]}"; do
    if [[ -f "$file" ]]; then
        echo -e "${GREEN}✓${RESET} $file"
    else
        echo -e "${YELLOW}⚠${RESET} $file no encontrado (opcional)"
    fi
done
echo ""

# 5. Verificar acceso a red (opcional)
echo -e "${BLUE}[5] Verificando conectividad de red...${RESET}"
if ping -c 1 -W 2 8.8.8.8 &> /dev/null; then
    echo -e "${GREEN}✓${RESET} Conectividad a Internet disponible"
else
    echo -e "${YELLOW}⚠${RESET} Sin conectividad a Internet (puede afectar escaneos)"
fi
echo ""

# 6. Verificar espacio en disco
echo -e "${BLUE}[6] Verificando espacio en disco...${RESET}"
AVAILABLE_SPACE=$(df -h . | awk 'NR==2 {print $4}')
echo -e "${GREEN}✓${RESET} Espacio disponible: $AVAILABLE_SPACE"
echo ""

# 7. Verificar archivos .cfg
echo -e "${BLUE}[7] Verificando archivos de configuración .cfg...${RESET}"
CFG_COUNT=$(find . -maxdepth 1 -name "*.cfg" -type f 2>/dev/null | wc -l)
if [[ $CFG_COUNT -gt 0 ]]; then
    echo -e "${GREEN}✓${RESET} Se encontraron $CFG_COUNT archivo(s) .cfg"
    find . -maxdepth 1 -name "*.cfg" -type f -exec echo "   - {}" \;
else
    echo -e "${YELLOW}⚠${RESET} No se encontraron archivos .cfg"
    echo "   Necesitas un archivo .cfg para desplegar"
fi
echo ""

# Resumen
echo -e "${BLUE}╔════════════════════════════════════════════════════╗${RESET}"
if [[ $ISSUES -eq 0 ]]; then
    echo -e "${GREEN}║        ✓ ENTORNO VALIDADO CORRECTAMENTE           ║${RESET}"
    echo -e "${BLUE}╚════════════════════════════════════════════════════╝${RESET}"
    echo ""
    echo -e "${GREEN}El sistema está listo para usar UbiUpLoad v2.0${RESET}"
    echo ""
    echo -e "${BLUE}Próximos pasos:${RESET}"
    echo "  1. Obtén un archivo .cfg de un dispositivo Ubiquiti"
    echo "  2. Ejecuta: ./UbiUpLoad_v2.sh --help"
    echo "  3. Prueba en modo dry-run primero:"
    echo "     ./UbiUpLoad_v2.sh -c tu_config.cfg -r 192.168.1 --dry-run"
    echo ""
    exit 0
else
    echo -e "${RED}║     ✗ SE ENCONTRARON $ISSUES PROBLEMA(S)                 ║${RESET}"
    echo -e "${BLUE}╚════════════════════════════════════════════════════╝${RESET}"
    echo ""
    echo -e "${YELLOW}Soluciona los problemas antes de usar UbiUpLoad${RESET}"
    echo ""
    echo -e "${BLUE}Para instalar dependencias:${RESET}"
    echo "  chmod +x install_dependencies.sh"
    echo "  sudo ./install_dependencies.sh"
    echo ""
    exit 1
fi
