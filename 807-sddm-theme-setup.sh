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
#             Also installs "watch-tower" as an extra theme that is NOT
#             selected (Simplicity stays the default) — see step 5.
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
#             Extra theme, watch-tower: from https://github.com/mkry93/theme-sddm
#             (watch-tower/ only; credits qylock by Darkkal44). That repo has
#             no license file, so it is installed straight from upstream rather
#             than forked into github.com/zythros. It is sparse-cloned to
#             ~/.local/src/theme-sddm with only watch-tower/ checked out
#             (~2.5 MB instead of ~170 MB — the other themes carry big video
#             backgrounds). Its video background needs qt6-multimedia plus the
#             FFmpeg backend qt6-multimedia-ffmpeg, and it imports
#             Qt5Compat.GraphicalEffects (qt6-5compat); it ships its own font.
#             Tweak applied on install: the top-left "WELCOME" logo is removed
#             (Main.qml patched in the installed copy, logo.png deleted).
#             Switch to it / back:
#               sudo sed -i 's/^Current=.*/Current=watch-tower/' /etc/sddm.conf.d/10-theme.conf
#               sudo sed -i 's/^Current=.*/Current=simplicity/' /etc/sddm.conf.d/10-theme.conf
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
echo "################### Installing SDDM themes: Simplicity (default) + watch-tower"
echo "########################################################################"
tput sgr0
echo

THEME_NAME="simplicity"
THEME_REPO="https://github.com/zythros/simplicity-sddm-theme.git"
THEME_UPSTREAM="https://gitlab.com/isseigx/simplicity-sddm-theme.git"
THEME_SRC="$HOME/.local/src/simplicity-sddm-theme"
THEME_DIR="/usr/share/sddm/themes/$THEME_NAME"

# Extra theme — installed, not selected.
EXTRA_NAME="watch-tower"
EXTRA_REPO="https://github.com/mkry93/theme-sddm.git"
EXTRA_SRC="$HOME/.local/src/theme-sddm"
EXTRA_DIR="/usr/share/sddm/themes/$EXTRA_NAME"
SDDM_CONF="/etc/sddm.conf.d/10-theme.conf"

##################################################################################################################################
# 1. Dependencies
##################################################################################################################################

echo "Checking dependencies ..."
for pkg in sddm qt6-declarative git noto-fonts ttf-jetbrains-mono-nerd \
           qt6-multimedia qt6-multimedia-ffmpeg qt6-5compat; do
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
# 5. Extra theme: watch-tower (installed, NOT selected). Sparse clone of
#    only its folder; re-runs pull. Same replace-on-install as step 3.
##################################################################################################################################

echo
if [ -d "$EXTRA_SRC/.git" ]; then
    tput setaf 3
    echo "Updating theme-sddm source ($EXTRA_NAME) ..."
    tput sgr0
    git -C "$EXTRA_SRC" sparse-checkout set "$EXTRA_NAME"
    git -C "$EXTRA_SRC" pull
else
    if [ -d "$EXTRA_SRC" ]; then
        tput setaf 3
        echo "Backing up existing $EXTRA_SRC ..."
        tput sgr0
        mv "$EXTRA_SRC" "${EXTRA_SRC}.backup.$(date +%s)"
    fi
    tput setaf 3
    echo "Cloning $EXTRA_REPO ($EXTRA_NAME/ only) to $EXTRA_SRC ..."
    tput sgr0
    mkdir -p "$(dirname "$EXTRA_SRC")"
    git clone --filter=blob:none --sparse "$EXTRA_REPO" "$EXTRA_SRC" \
        && git -C "$EXTRA_SRC" sparse-checkout set "$EXTRA_NAME"
fi

if [ -f "$EXTRA_SRC/$EXTRA_NAME/Main.qml" ]; then
    echo "Installing $EXTRA_NAME to $EXTRA_DIR ..."
    sudo rm -rf "$EXTRA_DIR"
    sudo cp -r "$EXTRA_SRC/$EXTRA_NAME" "$EXTRA_DIR"
    sudo chown -R root:root "$EXTRA_DIR"
    sudo chmod -R u=rwX,go=rX "$EXTRA_DIR"

    # Personal tweak: drop the "WELCOME" logo image in the top-left corner.
    # Patched on the installed copy (no fork — upstream has no license).
    if grep -q 'source: "logo.png";' "$EXTRA_DIR/Main.qml"; then
        sudo sed -i 's|source: "logo.png";|visible: false; source: "";|' "$EXTRA_DIR/Main.qml"
        sudo rm -f "$EXTRA_DIR/logo.png"
        echo "Removed the WELCOME logo from $EXTRA_NAME."
    else
        tput setaf 3
        echo "WARNING: logo.png line not found in $EXTRA_NAME's Main.qml — WELCOME logo left as-is"
        echo "         (upstream changed the file)."
        tput sgr0
    fi
    tput setaf 6
    echo "$EXTRA_NAME installed ($(git -C "$EXTRA_SRC" log -1 --format='%h, %cs')) — not selected."
    tput sgr0
else
    # Simplicity is already installed and selected; don't fail the run over the extra.
    tput setaf 1
    echo "WARNING: $EXTRA_SRC/$EXTRA_NAME/Main.qml not found — skipped $EXTRA_NAME"
    echo "         (clone failed or upstream layout changed)."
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
echo "Extra theme (installed, not selected):"
echo "  $EXTRA_NAME:  $EXTRA_DIR"
echo
echo "Preview without logging out:"
echo "  sddm-greeter-qt6 --test-mode --theme $THEME_DIR"
echo "  sddm-greeter-qt6 --test-mode --theme $EXTRA_DIR"
echo
echo "Switch the login screen to $EXTRA_NAME (and back):"
echo "  sudo sed -i 's/^Current=.*/Current=$EXTRA_NAME/' $SDDM_CONF"
echo "  sudo sed -i 's/^Current=.*/Current=$THEME_NAME/' $SDDM_CONF"
echo
echo "Applies the next time the greeter starts:"
echo "  sudo systemctl restart sddm    # kicks you back to the login screen"
echo "or just log out / reboot."
echo
tput sgr0
