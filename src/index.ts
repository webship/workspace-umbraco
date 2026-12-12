/**
 * Umbraco for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the dotnet CLI tool in the
 * sites folders, their functions and argparse under core/scripts/plugins/umbraco/ (with the site script that talks to
 * a site's Management API and the first feature of a site), and its AI items (ai/ in this package) in the folder of
 * their kind: the agents in AI Agents, the skill in AI Skills, the command in AI Commands, the prompts in AI Prompts.
 * The dashboard needs nothing drawn for it: the builder is in the Build list because it is a cmd-*-project.sh, the row
 * menus are the core's, the AI items are listed like any other. What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. An Umbraco site is a generic DDEV project: the plugin claims it with .ddev/config.umbraco.yaml,
 * and the core's tools call its functions under umbraco.
 */
export const PLATFORM = 'umbraco';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-umbraco-project.sh', 'cmd-tools-umbraco-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['umbraco-site-builder', 'umbraco-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['umbraco-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['umbraco-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['umbraco-build-and-test', 'umbraco-scenarios-for-an-area'];

/** What the assistant is told about Umbraco in this workspace. */
export function assistantContext(): string {
  return [
    'Umbraco (a plugin, @webship.co/workspace-umbraco): a site is built with',
    '`bash cmd-umbraco-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'a site made with `dotnet new umbraco` from the official templates (19.0.0 by default; `--umbraco-version 17.9.0` for the long-term-support line, on .NET 10),',
    'with the .NET SDK of the official image in the web image, on SQLite, published and run in the Production environment by the web container of a generic DDEV project',
    'at https://<name>.ddev.site, its back office at https://<name>.ddev.site/umbraco;',
    '`--install` adds the official starter kit (pages, a blog, media, a contact form) and the unattended install with the administrator account;',
    '`--add-users` adds the accounts editor (Editors) and writer (Writers), each @example.com, and the member member@example.com (Subscribers), through the site\'s Management API.',
    'A build takes a few minutes the first time (the SDK image, NuGet downloads into the project\'s .nuget/); the web container is capped at 1.5 GB.',
    '`bash cmd-tools-umbraco-cli.sh <name>` says what the site is; `--dotnet "<command>"` runs dotnet in the container, `--rebuild` publishes again and restarts,',
    '`--restart` restarts it, `--logs` shows its log, `--counts` says what it holds, `--add-users` and `--cancel-users` manage the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the Umbraco step pack; `--run` runs the suite.',
    `For Umbraco work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Never run dotnet on the host for a project; removing the project removes its NuGet downloads too.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
