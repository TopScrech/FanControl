#!/usr/bin/env bash

# Shared Developer ID checks for macOS release scripts
select_g2_identity() {
    local certificate_dir certificate fingerprint issuer subject valid_identities
    certificate_dir="$(mktemp -d "${TMPDIR:-/tmp}/DeveloperID.XXXXXX")"
    if ! security find-certificate -a -c "Developer ID Application" -p > "$certificate_dir/all.pem"; then
        rm -rf "$certificate_dir"
        echo "Could not read Developer ID certificates from Keychain" >&2
        return 1
    fi
    awk -v directory="$certificate_dir" '
        /-----BEGIN CERTIFICATE-----/ { count++; file = directory "/certificate-" count ".pem" }
        file { print > file }
        /-----END CERTIFICATE-----/ { close(file); file = "" }
    ' "$certificate_dir/all.pem"
    valid_identities="$(security find-identity -v -p codesigning)"
    for certificate in "$certificate_dir"/certificate-*.pem; do
        [ -f "$certificate" ] || continue
        issuer="$(openssl x509 -in "$certificate" -noout -issuer -nameopt RFC2253)"
        subject="$(openssl x509 -in "$certificate" -noout -subject -nameopt RFC2253)"
        [[ ",$issuer," == *",OU=G2,"* ]] || continue
        [[ ",$subject," == *",OU=$TEAM_ID,"* ]] || continue
        openssl x509 -in "$certificate" -noout -checkend 0 >/dev/null || continue
        fingerprint="$(openssl x509 -in "$certificate" -noout -fingerprint -sha1 | cut -d= -f2 | tr -d ':')"
        if ! printf '%s\n' "$valid_identities" | awk -v hash="$fingerprint" '$2 == hash { found = 1 } END { exit !found }'; then
            continue
        fi
        # Use the fingerprint because old and G2 certificates can have identical names
        IDENTITY="$fingerprint"
        echo "Selected G2 Developer ID certificate: $IDENTITY"
        openssl x509 -in "$certificate" -noout -enddate
        rm -rf "$certificate_dir"
        return 0
    done
    rm -rf "$certificate_dir"
    echo "No valid G2 Developer ID Application certificate with a private key was found for team $TEAM_ID" >&2
    echo "Create a Developer ID Application certificate using G2 Sub-CA, then install it with its private key" >&2
    return 1
}

verify_g2_signature() {
    local file="$1" require_runtime="${2:-yes}" details certificate_dir issuer fingerprint
    codesign --verify --deep --strict --verbose=2 "$file" || return 1
    certificate_dir="$(mktemp -d "${TMPDIR:-/tmp}/DeveloperIDSignature.XXXXXX")"
    if ! details="$(codesign --display --verbose=4 --extract-certificates="$certificate_dir/cert-" "$file" 2>&1)"; then
        rm -rf "$certificate_dir"
        return 1
    fi
    echo "$details"
    issuer="$(openssl x509 -inform DER -in "$certificate_dir/cert-0" -noout -issuer -nameopt RFC2253)"
    fingerprint="$(openssl x509 -inform DER -in "$certificate_dir/cert-0" -noout -fingerprint -sha1 | cut -d= -f2 | tr -d ':')"
    rm -rf "$certificate_dir"
    if [[ ",$issuer," != *",OU=G2,"* ]] ||
        [ "$fingerprint" != "$IDENTITY" ] ||
        ! printf '%s\n' "$details" | grep -Fxq "TeamIdentifier=$TEAM_ID" ||
        ! printf '%s\n' "$details" | grep -q '^Timestamp=' ||
        { [ "$require_runtime" = yes ] && [[ "$details" != *"(runtime)"* ]]; }; then
        echo "Unexpected certificate, missing secure timestamp, or missing hardened runtime: $file" >&2
        return 1
    fi
}
