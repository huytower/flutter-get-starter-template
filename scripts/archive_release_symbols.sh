#!/usr/bin/env bash
# Preserve only encrypted symbols in CI artifacts; never add them to an app bundle.
set -euo pipefail
umask 077

SYMBOLS_ARCHIVE_PASSWORD="${SYMBOLS_ARCHIVE_PASSWORD:-}"
if [ "${#SYMBOLS_ARCHIVE_PASSWORD}" -lt 32 ] || [[ "$SYMBOLS_ARCHIVE_PASSWORD" == *$'\n'* || "$SYMBOLS_ARCHIVE_PASSWORD" == *$'\r'* ]]; then
  echo "SYMBOLS_ARCHIVE_PASSWORD must be one line with at least 32 characters" >&2
  exit 1
fi
for symbols_command in gpg tar node git; do
  command -v "$symbols_command" >/dev/null || {
    echo "Missing symbols archive tool: $symbols_command" >&2
    exit 1
  }
done
if [ "${1:-}" = "--check" ]; then
  exit 0
fi

symbols_platform="${1:-}"
symbols_build_number="${2:-}"
symbols_artifact="${3:-}"
case "$symbols_platform" in
  android|ios) ;;
  *) echo "Expected android or ios platform" >&2; exit 1 ;;
esac
if [[ ! "$symbols_build_number" =~ ^[0-9]+$ ]] || [ ! -f "$symbols_artifact" ]; then
  echo "A build number and existing distribution artifact are required" >&2
  exit 1
fi
symbols_directory="build/symbols/$symbols_platform"
if [ ! -d "$symbols_directory" ] || ! find "$symbols_directory" -name '*.symbols' -type f | grep -q .; then
  echo "No Dart symbols found for the distribution build" >&2
  exit 1
fi

symbols_revision="$(git rev-parse HEAD)"
symbols_work_directory="$(mktemp -d)"
trap 'rm -rf "$symbols_work_directory"' EXIT
mkdir "$symbols_work_directory/keyring"
mkdir -p build/symbol-archives
symbols_archive="build/symbol-archives/$symbols_platform-$symbols_build_number-$symbols_revision.tar.gz.gpg"

node --input-type=module - "$symbols_platform" "$symbols_build_number" "$symbols_artifact" "$symbols_work_directory/manifest.json" <<'JS'
import {createHash} from 'node:crypto';
import {createReadStream} from 'node:fs';
import {readFile, readdir, writeFile} from 'node:fs/promises';
import {execFileSync} from 'node:child_process';
import path from 'node:path';

const [platform, number, artifact, output] = process.argv.slice(2);
const revision = directory => execFileSync('git', ['-C', directory, 'rev-parse', 'HEAD'], {encoding: 'utf8'}).trim();
async function digest(file) {
  const hash = createHash('sha256');
  for await (const chunk of createReadStream(file)) hash.update(chunk);
  return hash.digest('hex');
}
const symbols = {};
const directory = path.join('build', 'symbols', platform);
async function collect(parent) {
  for (const entry of await readdir(parent, {withFileTypes: true})) {
    const file = path.join(parent, entry.name);
    if (entry.isDirectory()) await collect(file);
    else if (entry.isFile() && entry.name.endsWith('.symbols')) {
      symbols[path.relative(directory, file)] = await digest(file);
    }
  }
}
await collect(directory);
const pubspec = await readFile('pubspec.yaml', 'utf8');
const version = pubspec.match(/^version:\s*(\S+)/m)[1].split('+')[0];
const manifest = {
  platform, buildNumber: number, version,
  appRevision: revision('.'), sdkRevision: revision('shared/cc_core_sdk'),
  artifact: {name: path.basename(artifact), sha256: await digest(artifact)},
  symbols,
};
await writeFile(output, JSON.stringify(manifest, null, 2) + '\n');
JS

tar -czf "$symbols_work_directory/symbols.tar.gz" \
  -C "$symbols_directory" . -C "$symbols_work_directory" manifest.json
printf '%s' "$SYMBOLS_ARCHIVE_PASSWORD" | gpg \
  --homedir "$symbols_work_directory/keyring" --batch --yes \
  --pinentry-mode loopback --passphrase-fd 0 --no-symkey-cache \
  --symmetric --cipher-algo AES256 --output "$symbols_work_directory/symbols.tar.gz.gpg" \
  "$symbols_work_directory/symbols.tar.gz"
mv "$symbols_work_directory/symbols.tar.gz.gpg" "$symbols_archive"
echo "Encrypted symbols archive created: $symbols_archive"
