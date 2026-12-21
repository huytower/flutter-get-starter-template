import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

const repository = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const output = path.join(repository, 'modules/message/lib/prj_locale_keys.dart');
const source = {};
const keys = new Map();

function collectKeys(value, prefix = []) {
  for (const [key, entry] of Object.entries(value)) {
    const parts = [...prefix, key];
    if (entry !== null && typeof entry === 'object') collectKeys(entry, parts);
    else keys.set(parts.join('_'), parts.join('.'));
  }
}

for (const language of ['en', 'vi', 'ko', 'ja', 'zh']) {
  source[language] = JSON.parse(fs.readFileSync(path.join(repository,
    `modules/message/assets/translations/${language}.json`), 'utf8'));
  collectKeys(source[language]);
}

// Retain existing public constants when a source key has been retired.
for (const match of fs.readFileSync(output, 'utf8')
  .matchAll(/static const (\w+)\s*=\s*['"]([^'"]+)['"]/g)) {
  if (!keys.has(match[1])) keys.set(match[1], match[2]);
}

function dart(value) {
  if (Array.isArray(value)) return '[' + value.map(dart).join(',') + ']';
  if (value !== null && typeof value === 'object') {
    return `{${Object.entries(value).map(([key, entry]) => `${dart(key)}:${dart(entry)}`).join(',')}}`;
  }
  return typeof value === 'string'
    ? JSON.stringify(value).replaceAll('$', '\\$') : JSON.stringify(value);
}

fs.writeFileSync(output, `// Generated from assets/translations. Keep keys and runtime maps in sync.
// ignore_for_file: avoid_escaping_inner_quotes
import 'dart:ui';
import 'package:easy_localization/easy_localization.dart' show AssetLoader;
class CodegenLoader extends AssetLoader {
  const CodegenLoader();
  @override
  Future<Map<String,dynamic>?> load(String path,Locale locale) async => mapLocales[locale.toString()];
${Object.entries(source).map(([locale, value]) => '  static const Map<String,dynamic> _'+locale+' = '+dart(value)+';').join('\n')}
  static final Map<String,Map<String,dynamic>> mapLocales = {${Object.keys(source).map(locale => dart(locale)+': _'+locale).join(',')}};
}
class PrjLocaleKeys {
${[...keys].map(([key, value]) => `static const ${key} = ${dart(value)};`).join('\n')}
}
`);
