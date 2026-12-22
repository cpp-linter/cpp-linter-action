---
title: C/C++ linter for GitHub/Gitea Actions
description: A GitHub Action that runs clang-format and clang-tidy on the C/C++ files a pull request changes, with annotations, review suggestions and a thread comment.
---

[file-annotations]: inputs-outputs.md#file-annotations
[thread-comments]: inputs-outputs.md#thread-comments
[step-summary]: inputs-outputs.md#step-summary
[pr-review]: inputs-outputs.md#pr-review

[io-doc]: inputs-outputs.md
[recipes-doc]: examples/index.md
[permissions-doc]: permissions.md
[app-token-doc]: permissions.md#github-app-token
[tools-doc]: required-tools.md
[migration-doc]: migration.md

[annotations-diff-light]: images/annotations-diff-light.png#gh-light-mode-only
[annotations-diff-dark]: images/annotations-diff-dark.png#gh-dark-mode-only
[annotations-summary-light]: images/annotations-summary-light.png#gh-light-mode-only
[annotations-summary-dark]: images/annotations-summary-dark.png#gh-dark-mode-only
[thread-comment-light]: images/thread-comment-light.png#gh-light-mode-only
[thread-comment-dark]: images/thread-comment-dark.png#gh-dark-mode-only
[step-summary-light]: images/step-summary-light.png#gh-light-mode-only
[step-summary-dark]: images/step-summary-dark.png#gh-dark-mode-only
[pr-review-light]: images/pr-review-light.png#gh-light-mode-only
[pr-review-dark]: images/pr-review-dark.png#gh-dark-mode-only

{%
   include-markdown "../README.md"
   start="<!--README-start-->"
   end="<!--README-end-->"
%}
