#!/usr/bin/env sh
set -e
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT
MIRROR=https://github.com/cloudflare/cfssl/releases/download

dl() {
    local ver=$1
    local lchecksums=$2
    local app=$3
    local os=$4
    local arch=$5
    local dotexe=${6:-}
    local platform="${os}_${arch}"
    local file="${app}_${ver}_${platform}${dotexe}"
    local url=$MIRROR/v$ver/$file
    local sum
    sum=$(awk -v f="$file" '$2 == f {print $1}' "$lchecksums")
    if ! printf '%s' "$sum" | grep -Eq '^[0-9a-f]{64}$'
    then
        echo "bad or missing checksum for $url: '$sum'" >&2
        exit 1
    fi
    printf "      # %s\n" "$url"
    printf "      %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver() {
    local ver=$1
    local checksums="cfssl_${ver}_checksums.txt"
    local url=$MIRROR/v$ver/$checksums
    local lchecksums=$DIR/$checksums
    curl -fsSL --proto '=https' --tlsv1.2 -o "$lchecksums" "$url"

    printf "  # %s\n" "$url"
    printf "  '%s':\n" "$ver"

    for app in cfssl-bundle cfssl-certinfo cfssl-newkey cfssl-scan cfssljson cfssl mkbundle multirootca
    do
        printf "    %s:\n" $app
        dl $ver $lchecksums $app darwin amd64
        dl $ver $lchecksums $app linux amd64
        dl $ver $lchecksums $app linux arm64
        dl $ver $lchecksums $app linux armv6
        dl $ver $lchecksums $app linux s390x
        dl $ver $lchecksums $app windows amd64 .exe
    done
}

dl_ver ${1:-1.7.2}
