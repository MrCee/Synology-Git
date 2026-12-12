#!/bin/bash

set -u -o pipefail

synopkg=/usr/syno/bin/synopkg
community_package=/var/packages/git
official_package=/var/packages/Git

check_existing_git() {
    if git --version 2>/dev/null; then
        exit 0
    fi
    if /usr/local/bin/git --version >/dev/null 2>&1; then
        printf '%s\n' 'Git is installed. Add it to this shell with the following command, then run git --version.' \
            'export PATH="$PATH:/usr/local/bin"' >&2
        exit 1
    fi
}

manual_install() {
    printf '%s\n' \
        'Git is still unavailable in this shell.' \
        'Install Git from Package Center or use Manual Install with the matching package from https://synocommunity.com/package/git.' \
        'Open a fresh SSH session and run git --version.' >&2
    exit 1
}

install_fallback() (
    # SynoCommunity Git 2.56.1-43 for DSM 7.1 build 42661 and later DSM 7 releases.
    local dsm_arch dsm_major dsm_build architectures expected_sha url directory spk actual_sha
    local x86_architectures=apollolake-avoton-braswell-broadwell-broadwellnk-broadwellnkv2-broadwellntbap-bromolow-cedarview-denverton-epyc7002-epyc7003-epyc7003ntb-geminilake-geminilakenk-grantley-icelaked-kvmx64-purley-r1000-r1000nk-v1000-v1000nk
    local arm_architectures=rtd1296-rtd1619b-armada37xx

    dsm_arch=$(sed -n 's/^unique="synology_\([a-z0-9][a-z0-9]*\)_.*"$/\1/p' /etc.defaults/synoinfo.conf)
    dsm_major=$(sed -n 's/^majorversion="\([0-9][0-9]*\)"$/\1/p' /etc.defaults/VERSION)
    dsm_build=$(sed -n 's/^buildnumber="\([0-9][0-9]*\)"$/\1/p' /etc.defaults/VERSION)
    if [[ $dsm_major != 7 || ! $dsm_build =~ ^[0-9]{5,6}$ ]] || (( 10#$dsm_build < 42661 )); then
        printf 'No verified package download for this DSM build.\n' >&2
        return 1
    fi

    if [[ "-$x86_architectures-" == *"-$dsm_arch-"* ]]; then
        architectures=$x86_architectures
        expected_sha=5db8c625508001cb7bc7f60efee4086fafc275164aa67a8f79e00333749d0fe8
    elif [[ "-$arm_architectures-" == *"-$dsm_arch-"* ]]; then
        architectures=$arm_architectures
        expected_sha=5eec148716090c3cd72e553bc1f5c51080ad9065d130d1cb7942f57e6ab3724e
    else
        printf 'No verified Git package download for DSM architecture %s.\n' "${dsm_arch:-unknown}" >&2
        return 1
    fi

    umask 077
    directory=$(mktemp -d "${TMPDIR:-/tmp}/synology-git.XXXXXXXX") || return 1
    spk="$directory/git.spk"
    trap 'if [[ -f "$spk" ]]; then unlink "$spk"; fi; rmdir "$directory"' EXIT
    trap 'exit 1' HUP INT TERM

    url="https://packages.synocommunity.com/git/43/git.v43.f42661%5B$architectures%5D.spk"
    printf 'Downloading the verified SynoCommunity Git package for %s.\n' "$dsm_arch"
    curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
        --connect-timeout 15 --max-time 180 "$url" -o "$spk" || return 1
    actual_sha=$(openssl dgst -sha256 "$spk" | awk '{ print $NF }') || return 1
    if [[ $actual_sha != "$expected_sha" ]]; then
        printf 'Git package checksum verification failed.\n' >&2
        return 1
    fi

    sudo "$synopkg" install "$spk"
)

check_existing_git

if [[ ! -x "$synopkg" ]]; then
    printf 'The DSM package manager is missing at %s.\n' "$synopkg" >&2
    manual_install
fi
if [[ -d "$official_package" ]]; then
    printf 'Synology Git Server is already installed. Check its status in Package Center.\n' >&2
    manual_install
fi

if [[ ! -d "$community_package" ]] && ! sudo "$synopkg" install_from_server git; then
    # A failed request can leave a package registered. Try activating that copy first.
    if [[ ! -d "$community_package" ]]; then
        install_fallback || manual_install
    fi
fi

check_existing_git

# DSM can install an SPK in the stopped state before linking its Git command.
sudo "$synopkg" start git || manual_install
check_existing_git
manual_install
