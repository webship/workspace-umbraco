Write and run the webship-js scenarios of one area of an Umbraco site (the login, content and publishing, rollback and scheduling, the media library, the members, what a user group may do, the site's pages and forms), from the step pack's own phrases.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Write and run the scenarios of <area> for the Umbraco site <site> of this sites folder
# ~/workspace/<dev|test|sandboxes|demos> · https://<site>.ddev.site · container-based (DDEV by default)
# the area: <login|content and publishing|rollback and scheduling|media library|members|user groups|pages and forms>
# every phrase from the step pack or webship-js (the umbraco-scenarios skill lists them by area): never invent a step, never name the platform in a step phrase
# accounts are configuration: never create or delete one in a suite, never write a password into a feature; name what a scenario makes "Webship …", the pack removes it
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

1. bash cmd-tools-testing.sh <site>
   (once: webship-js, the step pack, the users registry)
2. Open the pages of the area in the Playwright MCP browser, in a tab of your own, as the account each scenario uses; note what a person reads, the notifications and the status of each page.
3. Write tests/features/<area>.feature from those notes: one scenario per behaviour; @js-off on the scenarios of a refused login.
4. bash cmd-tools-umbraco-cli.sh <site> --counts
5. bash cmd-tools-testing.sh <site> --dry-run --path tests/features/<area>.feature
6. bash cmd-tools-testing.sh <site> --run --path tests/features/<area>.feature
7. Run it a second time, then bash cmd-tools-umbraco-cli.sh <site> --counts again: it must pass again, and the counts must match step 4.

If a scenario fails, read its message and its screenshot, look at the page again in the browser, then fix the scenario, not the step pack.
When the feature is green twice: the scenarios, the steps, and anything the pages did that surprised you.
"""
```
