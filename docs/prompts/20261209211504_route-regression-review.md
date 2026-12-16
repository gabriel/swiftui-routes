# Route regression review

## User requests

> Create a branch and PR. Commit and push changes when completing a task. If there are no code changes, don't create a PR. In a sub-agent in GPT-6 Luna, monitor the PR and fix failures. If a PR changes after a successful run, monitor the PR again in a sub-agent in GPT-6 Luna to make sure it passes.

> Log each change's user requests and delegated prompts in a separate file under `docs/prompts/`, named `YYYYMMDDHHMMSS_{short-prompt-name}.md`. Use the current local time in 24-hour format for the sortable prefix and a descriptive lowercase hyphenated name. Append follow-up prompts for the same change to that file.

> write tests and review the code and try to find bugs or bad architecture decisions or anything that is wrong... do a deep review

> update the snapshot testing library

## Delegated prompt

> Monitor the open PR for the current branch in /Users/gabe/projects.next/swiftui-routes. Check the head SHA and all GitHub checks. Fix and push any PR check failures, and monitor the resulting head again. If no checks are configured, report that explicitly and verify the head with swift test. Do not merge.

## Follow-up request

> fix all the issues you found in PR #6, turn the known issues into passing regression tests, and verify the build on every platform we support

## Delegated prompt for the updated PR

> Monitor the updated head of PR #6 in /Users/gabe/projects.next/swiftui-routes. Verify its SHA and GitHub checks. Fix and push any check failures, then monitor again. If there are no configured checks, verify this head with swift test. Do not merge.

## Follow-up evaluation

> Are there test apps... can you run them and make sure they work... evaluate the architecture and come up with enhancements that we can make. Also verify no large performance problems using this routes architecture.

## Delegated prompt for the evaluation log

> Check the updated head of PR #6 in /Users/gabe/projects.next/swiftui-routes. Monitor the GitHub checks and fix any failures, then recheck after any push. If no checks are configured, run swift test at the pushed commit and confirm the SHA. Do not merge.

## Follow-up implementation

> implement all 5 of those improvements in PR #6, keep the public API compatible, and rerun the tests and benchmarks to verify the improvements

## Delegated prompt for the implementation

> Monitor PR #6 at its latest pushed commit in /Users/gabe/projects.next/swiftui-routes. Verify the SHA and GitHub checks, fix and push any check failures, and recheck the resulting head. If there are no checks, rerun swift test and confirm the SHA. Do not merge.
