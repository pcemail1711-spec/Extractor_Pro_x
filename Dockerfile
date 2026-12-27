Fix the failed Fly.io deployment 2554366 of the app extractor-pro-x. It deployed commit 115a95555f83ebf060fea02af694e213577156c3 of the GitHub repository pcemail1711-spec/Extractor_Pro_x (branch main). It was the app's first launch from that repository. Work in a checkout of that repository.

Every API call below needs a Fly.io token with access to extractor-pro-x in $FLY_API_TOKEN. Never print it, write it to a file or commit it.
- If flyctl is installed and logged in (`fly auth whoami` succeeds), use its token: export FLY_API_TOKEN="$(fly auth token)"
- Otherwise, stop and ask me for a token before going further: a deploy token for the app, created at https://fly.io/apps/extractor-pro-x/tokens or with `fly tokens create deploy -a extractor-pro-x`, or a token for its organization, pc-email, created at https://fly.io/dashboard/pc-email/tokens or with `fly tokens create org pc-email`. A read-only token is enough to find out what failed, but not to deploy or retry. Launching again (step 3) needs a token of a user in the pc-email organization, like flyctl's: org and deploy tokens can't link repositories.

The API is described at https://fly.io/openapi/deployments.json.

Steps:
1. Find out what failed. This Markdown brief has the failed step, the errors, the end of that step's log, the files Fly.io generated for the build, the repository settings and the last deployment that worked:

   curl -s https://api.fly.io/api/v1/apps/extractor-pro-x/deployments/2554366/diagnosis \
     -H "Authorization: Bearer $FLY_API_TOKEN"

   For a step's whole log (build, deploy, ...), and the deployment's steps, errors and generated files as JSON:

   curl -s "https://api.fly.io/api/v1/apps/extractor-pro-x/deployments/2554366/logs?step=build" \
     -H "Authorization: Bearer $FLY_API_TOKEN" | jq -r '.data.lines[].message'
   curl -s https://api.fly.io/api/v1/apps/extractor-pro-x/deployments/2554366 \
     -H "Authorization: Bearer $FLY_API_TOKEN"

   /logs and /diagnosis allow 30 requests a minute per app.
2. Decide where the fix goes.
   - Build failures (Dockerfile, npm build, the detected plan, the fly.toml path or working directory): the fix is almost always in the repository. Reproduce it locally in the working directory from the brief (`docker build .`, `npm ci && npm run build`, or `fly deploy --build-only -a extractor-pro-x`); the brief's `git diff <last good commit> <failed commit>` narrows down what changed.
   - If the brief lists files Fly.io generated, the build used those and not only what's in the repository. Commit your own corrected copy at the same path: Fly.io uses the repository's file instead of generating one.
   - Failures pulling the repository or setting up the deployer usually aren't caused by the code: don't change it, launch again (step 3).
3. Launch again. The first launch hasn't finished, so the API's deploy and retry aren't available yet. Push the fix to main. If the repository has a fly.toml with app = "extractor-pro-x" (`fly launch --no-deploy` writes one), Fly.io deploys it as is; otherwise it detects a plan and generates the files again. Then:

   curl -s -X POST https://api.fly.io/api/v1/apps/extractor-pro-x/deployments/launch \
     -H "Authorization: Bearer $FLY_API_TOKEN" -H "Content-Type: application/json" \
     -d '{"repository": "pcemail1711-spec/Extractor_Pro_x", "branch": "main"}'

   On a 409 with action_required, show me its error and url, and launch again once I've done it. I can also retry from the deployment's page on fly.io.

4. Follow the new deployment until it finishes. ?wait=30 answers as soon as something changes, so repeat it while data.status is running:

   curl -s "https://api.fly.io/api/v1/apps/extractor-pro-x/deployments/latest?wait=30" \
     -H "Authorization: Bearer $FLY_API_TOKEN" | jq '.data | {id, status, current_step, commit: .git.commit, failure}'

   After a push, check that commit is the one you pushed before trusting status: the deployment may not have started yet. If it fails again, go back to step 1 with its id. Once status is complete, tell me what you changed and why it failed.
