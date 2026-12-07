#!/bin/bash
#set -e
source "$(dirname "$(readlink -f "$0")")/lib.sh"
##################################################################################################################################
# Author    : zythros
# Purpose   : Theme the SDDM login screen with Simplicity (green Matrix
#             look), from the personal fork
#             github.com/zythros/simplicity-sddm-theme
#             (upstream: https://gitlab.com/isseigx/simplicity-sddm-theme,
#             GPL-3.0+). Customizations live in the fork, like dwm/dmenu.
#
#             Upstream only packages it in the AUR (simplicity-sddm-theme-git),
#             and this repo stays official-repos-only by design (see lib.sh),
#             so the theme is installed straight from git instead:
#               1. Clone/update the fork to ~/.local/src — same
#                  clone-or-pull pattern as 820/830. Upstream is added as the
#                  'upstream' remote; pull its fixes with
#                    git fetch upstream && git merge upstream/master
#               2. Copy its simplicity/ folder to /usr/share/sddm/themes/,
#                  replacing any older copy so updates actually land.
#               3. Select it with a drop-in in /etc/sddm.conf.d/ instead of
#                  editing /etc/sddm.conf, which a stock Arch install doesn't
#                  even have (SDDM >= 0.16 reads conf.d drop-ins; upstream's
#                  README points at the same thing).
#
#             The fork's look is a green Matrix theme (digital rain, terminal-
#             style login box); colors, font and rain are set in the theme's
#             theme.conf.
#
#             Dependencies: the theme declares QtVersion=6 and only imports
#             QtQuick / Controls / Effects / Layouts, all in qt6-declarative,
#             which sddm itself already pulls in. ttf-jetbrains-mono-nerd is
#             the theme's monospace font (also installed by 803); noto-fonts
#             stays as a general fallback.
#
#             Re-run any time to pull changes from the fork. Takes effect the next
#             time the greeter starts (logout, `systemctl restart sddm`, or
#             reboot). Preview without logging out:
#               sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/simplicity
##################################################################################################################################
#
#   DO NOT JUST RUN THIS. EXAMINE AND JUDGE. RUN AT YOUR OWN RISK.
#
##################################################################################################################################

if [ "$DEBUG" = true ]; then
    echo
    echo "------------------------------------------------------------"
    echo "Running $(basename "$0")"
    echo "------------------------------------------------------------"
    echo
    read -n 1 -s -r -p "Debug mode is on. Press any key to continue..."
    echo
fi

##################################################################################################################################

echo
tput setaf 2
echo "########################################################################"
echo "################### Installing Simplicity SDDM theme"
echo "########################################################################"
tput sgr0
echo

THEME_NAME="simplicity"
THEME_REPO="https://github.com/zythros/simplicity-sddm-theme.git"
THEME_UPSTREAM="https://gitlab.com/isseigx/simplicity-sddm-theme.git"
THEME_SRC="$HOME/.local/src/simplicity-sddm-theme"
THEME_DIR="/usr/share/sddm/themes/$THEME_NAME"
SDDM_CONF="/etc/sddm.conf.d/10-theme.conf"

##################################################################################################################################
# 1. Dependencies
##################################################################################################################################

echo "Checking dependencies ..."
for pkg in sddm qt6-declarative git noto-fonts ttf-jetbrains-mono-nerd; do
    pacman -Q "$pkg" &>/dev/null || pkg_install "$pkg"
done

tput setaf 2
echo "Dependencies ready."
tput sgr0

##################################################################################################################################
# 2. Clone or update the fork
##################################################################################################################################

echo
if [ -d "$THEME_SRC/.git" ]; then
    # Older runs cloned upstream directly — repoint origin at the fork.
    if [ "$(git -C "$THEME_SRC" remote get-url origin)" != "$THEME_REPO" ]; then
        echo "Pointing origin at $THEME_REPO ..."
        git -C "$THEME_SRC" remote set-url origin "$THEME_REPO"
    fi
    tput setaf 3
    echo "Updating Simplicity source ..."
    tput sgr0
    git -C "$THEME_SRC" pull
elif [ -d "$THEME_SRC" ]; then
    tput setaf 3
    echo "Backing up existing $THEME_SRC and cloning ..."
    tput sgr0
    mv "$THEME_SRC" "${THEME_SRC}.backup.$(date +%s)"
    git clone "$THEME_REPO" "$THEME_SRC"
else
    tput setaf 3
    echo "Cloning $THEME_REPO to $THEME_SRC ..."
    tput sgr0
    mkdir -p "$(dirname "$THEME_SRC")"
    git clone "$THEME_REPO" "$THEME_SRC"
fi

git -C "$THEME_SRC" remote get-url upstream &>/dev/null \
    || git -C "$THEME_SRC" remote add upstream "$THEME_UPSTREAM"

if [ ! -f "$THEME_SRC/$THEME_NAME/Main.qml" ]; then
    tput setaf 1
    echo "ERROR: $THEME_SRC/$THEME_NAME/Main.qml not found — clone failed or upstream layout changed"
    tput sgr0
    exit 1
fi

##################################################################################################################################
# 3. Install theme into SDDM's theme dir (replace, so stale files from an
#    older version don't linger)
##################################################################################################################################

echo
echo "Installing theme to $THEME_DIR ..."
sudo rm -rf "$THEME_DIR"
sudo mkdir -p "$(dirname "$THEME_DIR")"
sudo cp -r "$THEME_SRC/$THEME_NAME" "$THEME_DIR"
sudo chown -R root:root "$THEME_DIR"
sudo chmod -R u=rwX,go=rX "$THEME_DIR"

tput setaf 6
echo "Theme installed ($(git -C "$THEME_SRC" log -1 --format='%h, %cs'))."
tput sgr0

##################################################################################################################################
# 4. Select the theme via an /etc/sddm.conf.d drop-in
##################################################################################################################################

SDDM_CONF_CONTENT="[Theme]
Current=$THEME_NAME"

echo
if [ -f "$SDDM_CONF" ] && diff -q <(echo "$SDDM_CONF_CONTENT") "$SDDM_CONF" &>/dev/null; then
    echo "$SDDM_CONF already selects $THEME_NAME — skipping."
else
    echo "Writing $SDDM_CONF ..."
    sudo mkdir -p "$(dirname "$SDDM_CONF")"
    echo "$SDDM_CONF_CONTENT" | sudo tee "$SDDM_CONF" > /dev/null
    tput setaf 6
    echo "$SDDM_CONF written."
    tput sgr0
fi

# A [Theme] Current= in /etc/sddm.conf (if someone created one) wins over
# conf.d drop-ins — warn rather than silently losing.
if [ -f /etc/sddm.conf ] && grep -q '^Current=' /etc/sddm.conf; then
    tput setaf 3
    echo "WARNING: /etc/sddm.conf also sets Current= — it overrides $SDDM_CONF."
    echo "         Remove that line (or set it to $THEME_NAME) for this theme to apply."
    tput sgr0
fi

##################################################################################################################################
# Summary
##################################################################################################################################

echo
tput setaf 6
echo "##############################################################"
echo "###################  $(basename "$0") done"
echo "##############################################################"
echo
echo "Simplicity SDDM theme:"
echo "  Source:  $THEME_SRC"
echo "  Theme:   $THEME_DIR"
echo "  Config:  $SDDM_CONF"
echo
echo "Preview without logging out:"
echo "  sddm-greeter-qt6 --test-mode --theme $THEME_DIR"
echo
echo "Applies the next time the greeter starts:"
echo "  sudo systemctl restart sddm    # kicks you back to the login screen"
echo "or just log out / reboot."
echo
tput sgr0
