# GitHub Actions CI

## User request

> Set up GitHub Actions CI to run the tests for every PR and push to main. Make sure the snapshot tests work in CI too.

## Delegated prompt for PR monitoring

> Monitor the open PR for codex/gabriel/routes-ci in /Users/gabe/projects.next/swiftui-routes. Verify the pushed SHA and both GitHub Actions test jobs. Report failures to me promptly, diagnose and fix CI failures, push fixes, and monitor each new head until both jobs pass. Preserve strict snapshot comparisons and do not replace reference images without coordinating with me. Do not merge.

## Follow-up prompt for the iOS runner

> Use the hosted iPhone 17 OS=26.0.1 destination from the failure log. If its snapshot name includes the patch, create temporary symlinks in CI from the 26_0_1 names to the existing 26_0 PNGs so strict comparisons still run. Update the README accordingly. I will append this delegated prompt to the prompt log, please include that file with your fix and monitor the pushed head.

## Monitor after the simulator fix

> Recheck PR #8 at the latest pushed head in /Users/gabe/projects.next/swiftui-routes. I fixed the iOS destination and added patch-version aliases. Monitor both jobs until complete. If either fails, report to me promptly, diagnose, fix, push, and monitor again. Use gh run view with --log-failed once the run is complete. Keep strict image comparisons. Do not merge.

## Follow-up after the initial PR merged

> PR #8 was merged during the first run. Monitor the new follow-up PR for codex/gabriel/ios-snapshot-ci in /Users/gabe/projects.next/swiftui-routes. Verify its pushed SHA, watch both test jobs, diagnose and fix any failures and monitor after each push. Keep strict comparisons. Do not merge.
