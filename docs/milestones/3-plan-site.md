---
id: plan-site
title: "3: The plan as a site"
summary: The plan is in Markdown files in this repository. idk-plans checks the files and builds a site from them.
parent: milestones
kind: guide
order: 3
aliases: ["3: The plan as a site"]
tags: [system/milestones/plan-site]
---
# Milestone 3: The plan as a site

<!-- idk-plans:progress:start (generated) -->
● 100% (6/6)
<!-- idk-plans:progress:end -->

The plan is in Markdown files in this repository. [idk-plans](https://www.npmjs.com/package/@method-run/idk-plans) checks the files, calculates the progress, and builds a site from them.

idk-plans is an npm package, and the game is a Godot project. They do not touch each other. The npm files are in the repository root, and [the game](../../game/README.md "game") is in its own folder.

## Use

```sh
npm install
npm run plans        # read the plan at http://127.0.0.1:4747/
npm run plans:fix    # update the progress after you change a task
npm run plans:check  # report problems
```

The site is at [method-run.github.io/idk-finite-space](https://method-run.github.io/idk-finite-space/). The workflow in `.github/workflows/pages.yml` builds and publishes it after each change to `main`.

<details>
<summary>How changes reach main</summary>

The ruleset in `.github/rulesets/main.json` protects `main`. It is a copy of the ruleset of idk-plans, with this project's checks:

- Changes reach `main` only through pull requests, merged by rebase, through the merge queue.
- The two CI checks must pass: **Game tests** runs the tests in Godot 4.8 on Linux, and **Plans** checks the docs and builds the site.
- Repository admins can bypass the rules.

To change the ruleset, change the file, then import it on GitHub: in the repository settings, open Rules, then Rulesets.

</details>

## Tasks

- [x] Install idk-plans in the repository root
- [x] Write the first pages: the milestones and the engine choice
- [x] Choose the licences, and add them to the repository
- [x] Check each pull request in CI: the game's tests in Godot, and the plan docs
- [x] Publish the site with GitHub Pages after each change to `main`
- [x] Protect `main` with a ruleset: changes only by pull request, with the checks passing
