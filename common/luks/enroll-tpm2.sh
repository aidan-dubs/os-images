#!/bin/bash

if [ "$EUID" -ne 0 ]; then
    echo "Please run as root (sudo)."
    exit 1
fi

if [ ! -e /dev/tpmrm0 ]; then
    echo "No TPM2 hardware available. Skipping."
    exit 0
fi

mapfile -t LUKS_DEVICES < <(
    lsblk -pnro NAME,FSTYPE |
        awk '$2=="crypto_LUKS" {print $1}'
)

if [ "${#LUKS_DEVICES[@]}" -eq 0 ]; then
    echo "No LUKS-encrypted devices found."
    exit 0
fi

TPM2_FAILED=0
if journalctl -b -u "systemd-cryptsetup@*" 2>/dev/null |
    grep -q "Esys_Unseal.*Error"; then
    TPM2_FAILED=1
fi

declare -a NEED_ENROLLMENT=()

for DEV_PATH in "${LUKS_DEVICES[@]}"; do
    if cryptsetup luksDump "$DEV_PATH" 2>/dev/null |
        grep -q "systemd-tpm2"; then
        if [ "$TPM2_FAILED" -eq 1 ]; then
            NEED_ENROLLMENT+=("$DEV_PATH")
        else
            echo "OK: TPM2 is enrolled on $DEV_PATH and unlocked cleanly."
        fi
    else
        NEED_ENROLLMENT+=("$DEV_PATH")
    fi
done

if [ "${#NEED_ENROLLMENT[@]}" -eq 0 ]; then
    exit 0
fi

PASSWORD=
if [ -t 0 ] && [ -r /dev/tty ]; then
    read -rsp "Enter the LUKS password: " PASSWORD </dev/tty
    echo
elif command -v systemd-ask-password >/dev/null; then
    PASSWORD=$(systemd-ask-password --no-tty --accept-cached --timeout=60 \
        --echo=no "Enter the LUKS password")
fi

if [ -z "$PASSWORD" ]; then
    echo "No LUKS password provided."
    exit 1
fi

KEY_FILE=$(mktemp)
chmod 0600 "$KEY_FILE"
trap 'rm -f "$KEY_FILE"' EXIT
printf '%s' "$PASSWORD" >"$KEY_FILE"
unset PASSWORD

FAILED=0
for DEV_PATH in "${NEED_ENROLLMENT[@]}"; do
    echo "Enrolling TPM2 on $DEV_PATH with PCR 7."
    if systemd-cryptenroll \
        --unlock-key-file="$KEY_FILE" \
        --wipe-slot=tpm2 \
        --tpm2-device=auto \
        --tpm2-pcrs=7 \
        "$DEV_PATH"; then
        echo "OK: TPM2 enrolled on $DEV_PATH."
    else
        echo "Failed to enroll TPM2 on $DEV_PATH."
        FAILED=1
    fi
done

exit "$FAILED"
