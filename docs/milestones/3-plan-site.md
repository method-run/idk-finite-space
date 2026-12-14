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
◐ 66% (2/3)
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

## Tasks

- [x] Install idk-plans in the repository root
- [x] Write the first pages: the milestones and the engine choice
- [ ] Publish the site with GitHub Pages
