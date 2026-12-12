---
name: umbraco-scenarios
description: Write webship-js scenarios for an Umbraco site of the Webship Workspace from phrases that exist — the Umbraco step pack's steps by area (the login and its refusals, the sections of a user group, the content tree, creating a document under a parent, its properties and their errors, saving, publishing, unpublishing, the preview, scheduling, rollback, the recycle bin, the media library and uploads, the members and their groups, the lists an administrator reads, the main navigation, a page not found and the forms of the site), the handles of the users registry, the traps found on a real site, and three features that pass on a site built with the starter kit and the default accounts. Use when writing or fixing a scenario for an Umbraco site, choosing a step for the back office or the site, or turning a manual check of publishing, a role or a form into a feature.
---

# umbraco-scenarios

Scenarios for a site built with the Umbraco plugin (`bash cmd-umbraco-project.sh <site> --install --add-users`,
the official templates and starter kit) in a container-based workspace (DDEV by default), tested with webship-js and
`@webship-js/umbraco-steps` once `bash cmd-tools-testing.sh <site>` set the project up. Every phrase below exists
in the pack or in webship-js; a scenario names no platform.

## Accounts

- `Given I am a logged in user with the "editor" user`: `administrator` (Administrators: every section), `editor`
  (Editors: creates, updates and publishes content) and `writer` (Writers: creates and updates content, may not
  publish it; the sections Content and Library only). `Given I am not logged in` for a visitor.
- The accounts are made through the site's Management API (`cmd-tools-umbraco-cli.sh <site> --add-users`); a suite
  never creates or deletes one, and never writes a password: it logs in by the handle. A member is a record of the
  site, not an account of the registry: a scenario may create one, and the pack removes it at its end.

## Phrases by area

| Area | Steps |
| --- | --- |
| Session | `I log in with the "editor" user`, `I log in to the back office as "nobody@example.com" with the password "…"`, `the back office should refuse the login with "Oops! We couldn't log you in."`, `I should see the back office login form`, `I should be logged in to the back office as "editor"`, `I should not be logged in to the back office`, `I log out of the back office` |
| Sections | `the back office should offer the section "Settings"` (`should not offer`), `I open the "Media" section`, `I go to the back office page "/section/settings"`, `the back office should deny the page` |
| Content | `I create a "Blogpost" item under "Blog" named "Webship test post"`, `I open "Blog" in the content tree`, `the content tree should show "Blog"` (`should not show`), `I set the property "Page Title" to "…"`, `the property "Excerpt" should hold "…"`, `the property "Page Title" should show the error "Value cannot be empty"` |
| Publishing | `I save the item`, `I save and publish the item`, `the back office should notify "Document published"` (`notify an error "…"`), `I should not be able to "Save and publish" the item` (`should be able to`), `I unpublish the item`, `I save and preview the item`, `the preview should show "…"` |
| Info and history | `I open the info of the item`, `the status of the item should be "Published"` (`Unpublished`, `Published (pending changes)`), `the info of the item should show "Publish at"`, `the history of the item should show "Content saved and Published"`, `I schedule the item to be published in 30 days`, `I roll the item back to its published version` |
| Recycle bin | `I move the item to the recycle bin`, `the recycle bin should hold "Webship trashed post"` (`should not hold`) |
| Media | `I create a "Folder" media item under "Media" named "Webship test folder"`, `I upload "test-image.png" as an "Image" media item under "Webship test folder" named "Webship test image"`, `the media library should show "Design"` (`should not show`) |
| Members | `I create the member "Webship Test Member" with the email "webship-member@example.com" in the group "Subscribers"`, `the members list should show "member@example.com" in the group "Subscribers"` (`should not show`) |
| Lists | `the document types should include "Blogpost"`, and the same for media types, member types, data types, templates, member groups, users, user groups |
| The site | `the main navigation should offer "Blog"`, `I open "Blog" from the main navigation`, `the path "/no-such-page/" should show the page not found page`, `the path "/blog/webship-test-post/" should show "…"`, `I send the form with:` with a table of fields, `I send the form of the field "Email" empty`, `the field "Email" should show the error "The Email field is required."` (`should show no error`) |

Text, links and fields of a page are webship-js's own: `I should see "…"`, `I go to "…"`, `I should be on "…"`.

## A scenario, start to end

A change is taken back to what is published, and the history says so:

```gherkin
Feature: Rollback
  Scenario: A change is rolled back to the published version
    Given I am a logged in user with the "editor" user
    When I create a "Blogpost" item under "Blog" named "Webship rollback post"
    And I set the property "Page Title" to "A post to roll back"
    And I set the property "Excerpt" to "The published lines."
    And I save and publish the item
    When I set the property "Excerpt" to "A change to take back."
    And I save the item
    Then the status of the item should be "Published (pending changes)"
    When I roll the item back to its published version
    Then the property "Excerpt" should hold "The published lines."
```

## Traps found on a real site

- The back office is a single-page application of web components: its parts live in shadow roots, its tree's own
  buttons ("Create item for …", "View actions for …") show only while an item is hovered, and its notifications show
  for a few seconds. The pack's steps handle all three; a webship-js step on a CSS selector may not see into them.
- Save leaves no notification (the step waits for the action's own state); Save and publish notifies "Document
  published", or "Document could not be published, but we saved it for you" with an error under each mandatory
  property left empty.
- A document saved and never published is "Unpublished", not "Draft".
- The Blog of the starter kit lists its posts as a collection: they show in its "Child items" view, not in the tree.
- An action an account may not take is shown, turned off: test it with "I should not be able to … the item".
- The preview sets a cookie: in the same browser the site shows the draft at its address until the preview ends.
- A refused login answers 401 and the back office asks who is logged in before it shows the form: the browser logs
  them, so tag those scenarios `@js-off`. Five refusals in a row lock a real account: refuse an unknown address.
- A form left with changes asks the browser before it leaves the page; the pack answers "leave".

## Examples

- [`examples/session.feature`](examples/session.feature): the login, a refusal, the sections of each user group, a denied page.
- [`examples/content.feature`](examples/content.feature): creating, publishing, the errors, a writer's draft, unpublishing, rollback, scheduling, the preview, the recycle bin.
- [`examples/library-and-site.feature`](examples/library-and-site.feature): a folder and an upload, the members, the main navigation, the contact form.

Copy them into `tests/features/` of a project of a site built with `--install --add-users` and run them:

```bash
bash cmd-tools-testing.sh <site> --run --path tests/features/session.feature
```

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For Umbraco.** Start with `ch10-authentication-authorization.md` (logins, refusals and what each user group
  may do), `ch07-waiting-dynamic-content.md` (waiting on the back office's own signals, never on the clock) and
  `ch06-form-testing-recipes.md` (properties, their validation and the forms of the site).
