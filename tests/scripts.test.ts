import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-umbraco.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['tsx/cjs'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. A site
 * of this plugin has the builder's .ddev/config.umbraco.yaml; `installed` says whether it was built with --install.
 */
function project(kind: 'umbraco' | 'drupal', installed = true) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'umbraco-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'drupal' ? 'drupal11' : 'generic'}\n`);
  if (kind === 'umbraco') {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.umbraco.yaml'), `web_environment:\n  - Umbraco__CMS__Unattended__InstallUnattended=${installed}\n  - Umbraco__CMS__WebRouting__UmbracoApplicationUrl=https://site1.ddev.site\n`);
    fs.mkdirSync(path.join(dir, 'app'), { recursive: true });
    fs.writeFileSync(path.join(dir, 'app', 'Site1.csproj'), '<Project Sdk="Microsoft.NET.Sdk.Web"></Project>\n');
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.20' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  const plugin = path.join(scripts, 'plugins', 'umbraco');
  fs.mkdirSync(plugin, { recursive: true });
  for (const f of ['testing/site.feature', 'scripts/app/umbraco-site.py']) {
    fs.copyFileSync(path.join(PKG, f), path.join(plugin, path.basename(f)));
  }
  return { root, dir, scripts };
}

/**
 * Run bash with the plugin's functions sourced and `ddev` replaced by a recorder of its command lines; what a command
 * gets on its standard input is recorded apart (DDEV_STDIN), the home page answers 200.
 */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = [
    'ddev() {',
    '  echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ;',
    '  case "$*" in',
    '    *umbraco-site.py*) cat >> "${DDEV_STDIN:-/dev/null}" ; echo "  editor@example.com Editors made" ;;',
    '    *http_code*) echo 200 ;;',
    '    *) if [ ! -t 0 ] ; then cat > /dev/null ; fi ;;',
    '  esac',
    '  return 0 ;',
    '}',
  ].join('\n');
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('the default accounts: an administrator, an editor and a writer, each in its user group, at example addresses', () => {
  const r = bash('set_umbraco_users ; for u in "${users[@]}" ; do n="user_${u}_name" ; m="user_${u}_mail" ; p="user_${u}_password" ; g="user_${u}_role" ; echo "${!n}|${!m}|${!p}|${!g}" ; done');
  assert.strictEqual(r.status, 0, r.stderr);
  const rows = r.stdout.trim().split('\n').map((l) => l.split('|'));
  assert.deepStrictEqual(rows.map((x) => x[0]), ['administrator', 'editor', 'writer']);
  assert.deepStrictEqual(rows.map((x) => x[3]), ['Administrators', 'Editors', 'Writers']);
  for (const [name, mail, password] of rows) {
    assert.strictEqual(mail, `${name}@example.com`);
    assert.ok(password.length >= 10 && /\d/.test(password) && /[A-Za-z]/.test(password) && /[^A-Za-z0-9]/.test(password), 'a password the default password rules accept');
  }
});

test('the accounts are made by the site script in the web container, the password on its standard input and never on a command line', () => {
  const p = project('umbraco');
  const log = path.join(p.root, 'ddev.log');
  const stdin = path.join(p.root, 'stdin.log');
  const r = bash('set_umbraco_users ; add_umbraco_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log, DDEV_STDIN: stdin });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.ok(fs.existsSync(path.join(p.dir, '.ddev', 'umbraco-site.py')), 'the site script is in the project, where the web container reads it');
  const recorded = fs.readFileSync(log, 'utf8');
  assert.match(recorded, /ddev exec python3 \/var\/www\/html\/\.ddev\/umbraco-site\.py accounts http:\/\/127\.0\.0\.1:5000 https:\/\/site1\.ddev\.site/, 'the site script talks to the site on its own port, as its public address');
  assert.doesNotMatch(recorded, /dD\.123123ddd/, 'no password on a command line');
  assert.strictEqual(fs.readFileSync(stdin, 'utf8'), 'dD.123123ddd\n', 'the password on the standard input of the site script');
});

test('cancelling the default accounts runs the site script with cancel', () => {
  const p = project('umbraco');
  const log = path.join(p.root, 'ddev.log');
  const r = bash('set_umbraco_users ; cancel_umbraco_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.match(fs.readFileSync(log, 'utf8'), /umbraco-site\.py cancel http:\/\/127\.0\.0\.1:5000/);
  assert.doesNotMatch(r.stdout, /User name: administrator/, 'the account of the install stays');
});

test('a site built without --install has no default accounts: the tools say so and change nothing', () => {
  const p = project('umbraco', false);
  const log = path.join(p.root, 'ddev.log');
  const r = bash('set_umbraco_users ; add_umbraco_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log });
  assert.notStrictEqual(r.status, 0);
  assert.match(r.stdout, /built without --install/);
  assert.ok(!fs.existsSync(log) || !/umbraco-site\.py/.test(fs.readFileSync(log, 'utf8')));
});

test('the claim file and the web image: the daemon, the port, the settings, the memory cap, the SDK of the official image', () => {
  const p = project('umbraco');
  const r = bash(`umbraco_write_ddev_config "${p.dir}" 10.0 MySite https://mysite.ddev.site true`);
  assert.strictEqual(r.status, 0, r.stderr);
  const claim = fs.readFileSync(path.join(p.dir, '.ddev', 'config.umbraco.yaml'), 'utf8');
  assert.match(claim, /container_port: 5000\n    http_port: 80\n    https_port: 443/);
  assert.match(claim, /cd \/var\/www\/html\/publish && exec dotnet MySite\.dll/);
  assert.match(claim, /data\/install\.env/, 'the first account of the unattended install, from a file the build removes');
  assert.match(claim, /^  - ASPNETCORE_ENVIRONMENT=Production$/m, 'a live site');
  assert.match(claim, /^  - Umbraco__CMS__Unattended__InstallUnattended=true$/m);
  assert.match(claim, /^  - Umbraco__CMS__WebRouting__UmbracoApplicationUrl=https:\/\/mysite\.ddev\.site$/m);
  assert.match(claim, /ConnectionStrings__umbracoDbDSN=Data Source=\/var\/www\/html\/data\/Umbraco\.sqlite\.db/);
  const memory = fs.readFileSync(path.join(p.dir, '.ddev', 'docker-compose.umbraco-memory.yaml'), 'utf8');
  assert.match(memory, /mem_limit: 1536m/);
  const docker = fs.readFileSync(path.join(p.dir, '.ddev', 'web-build', 'Dockerfile.umbraco'), 'utf8');
  assert.match(docker, /^COPY --from=mcr\.microsoft\.com\/dotnet\/sdk:10\.0 \/usr\/share\/dotnet \/usr\/share\/dotnet$/m);
  assert.match(docker, /ln -sf \/usr\/share\/dotnet\/dotnet \/usr\/local\/bin\/dotnet/);
});

test('the .NET release of a release of the templates, and the namespace of a site', () => {
  const r = bash('for v in 19.0.0 18.1.0 17.9.0 ; do umbraco_dotnet_version "$v" ; done ; for n in umbracosite my-site 2go ; do umbraco_namespace "$n" ; echo ; done');
  assert.strictEqual(r.status, 0, r.stderr);
  assert.deepStrictEqual(r.stdout.trim().split('\n'), ['11.0', '11.0', '10.0', 'Umbracosite', 'MySite', 'Site2go']);
});

test('the testing hook adds the pack, the manager, the browser messages and the users registry, once', () => {
  const p = project('umbraco');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const first = bash(`testing_configure_umbraco "${p.dir}"`, env);
  assert.strictEqual(first.status, 0, first.stderr + first.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/umbraco-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /'node_modules\/webship-js\/tests\/step-definitions\/\*\*\/\*\.js',.*\n\s+'node_modules\/@webship-js\/umbraco-steps\/tests\/step-definitions\/\*\*\/\*\.js',/, 'the pack after webship-js');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/);
  assert.match(cucumber, /manager: process\.env\.MANAGER \|\| 'administrator',/);
  assert.match(cucumber, /javascript: \{ mode: process\.env\.WEBSHIP_JS_ERROR_MODE \|\| 'warn'/);
  assert.match(cucumber, /administrator: \{ email: process\.env\.CMS_ADMINISTRATOR_EMAIL \|\| 'administrator@example\.com', password: process\.env\.CMS_ADMINISTRATOR_PASSWORD \|\| 'dD\.123123ddd' \},/);
  assert.match(cucumber, /writer: \{ email: process\.env\.CMS_WRITER_EMAIL \|\| 'writer@example\.com'/);
  assert.match(cucumber, /process\.env\.LAUNCH_URL \|\| 'https:\/\/site1\.ddev\.site'/, 'the address of the site');
  const feature = fs.readFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'utf8');
  assert.match(feature, /When I log in with the "editor" user/, 'a first feature');
  assert.match(first.stdout, /the default accounts are in the site \(administrator editor writer, and the member\)/);
  // A second run adds nothing and resets nothing.
  const again = bash(`testing_configure_umbraco "${p.dir}"`, env);
  assert.strictEqual(again.status, 0, again.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber, 'the second run changes nothing in cucumber.js');
});

test('the testing hook leaves a project of another platform alone', () => {
  const p = project('drupal');
  const r = bash(`testing_configure_umbraco "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  assert.strictEqual(r.stdout, '');
});
