import {readFile} from 'node:fs/promises';
import {reviewMigration} from './functions/migration_review.mjs';

if(process.argv.length!==3)throw new Error('Usage: node review_migration.mjs <local-synthetic-fixture.json>');
const result=reviewMigration(JSON.parse(await readFile(process.argv[2],'utf8')));
console.log(JSON.stringify(result,null,2));
if(result.status==='blocked')process.exitCode=1;
