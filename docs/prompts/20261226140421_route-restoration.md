# Route state and restart restoration

## User request

> Run the app and verify across restarts.
>
> How is state handled when routes go forward and back or across restarts... we need to handle that.
> Do we keep state in the route seems to be the best way to deal with it? wdyt?

## Delegated prompt for PR monitoring

> Monitor the open PR for codex/gabriel/route-restoration in /Users/gabe/projects.next/swiftui-routes. Verify its latest SHA and both GitHub Actions jobs, including the MusicApp restart tests. For transient runner issues such as a missing iOS simulator, retry the failed job on the same commit before considering any edits. Do not change the workflow, snapshots, system permissions or the running demo. Fix actual code or test failures, commit and push any necessary fixes, and monitor every new head until both jobs pass. Do not merge. Report the final head and checks to me. This prompt is already logged.

## Follow-up request

> What about scroll position? Can we restore that automatically when going back and forward and across restarts? Add enough albums to the demo to test it out.

## Delegated prompt for scroll restoration checks

> Monitor PR #13 in gabriel/swiftui-routes for the new scroll restoration commit on codex/gabriel/route-restoration, from /Users/gabe/projects.next/swiftui-routes. Verify the current head and both GitHub Actions jobs, including the scroll and restart UI tests. Retry transient runner failures such as a missing simulator on the same commit. If an actual code or test failure occurs, fix it, commit, push, and monitor the new head until both jobs pass. Do not change workflows, snapshots, permissions or the running demo. Do not merge. Report the final head, checks and any fixes to me. This prompt is already logged.

## Follow-up request

> Can you do this automation testing without taking over my computer

## Delegated prompt for the updated PR

> Please monitor the updated head of PR #13 in gabriel/swiftui-routes after the background testing documentation commit. Verify both GitHub Actions jobs for that head, retry transient runner failures and fix, commit and push any actual test or code failures. Keep all native Mac UI automation on GitHub Actions. Do not interact with the local desktop, start apps locally, or change workflows, snapshots or permissions. Do not merge. Report the final head and conclusions. This prompt is already logged.
