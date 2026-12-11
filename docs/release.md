# Release and Typst Universe submission

The release workflow publishes a GitHub Release. Then it pushes the submission branch
`spicky-<version>` to the fork of `typst/packages`. The workflow does not open the pull request
to `typst/packages`, because the `typst` org refuses pull requests from a token. An agent or the
owner opens it by hand.

## Configure once in GitHub repository settings

In **Settings → Secrets and variables → Actions** for `bfeitknecht/spicky`, add:

- **Repository secret** `UNIVERSE_TOKEN`: a fine-grained token with `Contents: read and write` on
  the fork. It needs no access to `typst/packages`.
- **Repository variable** `UNIVERSE_SUBMIT` with value `true`: enables the branch job.
- **Repository variable** `UNIVERSE_REPO` (optional): the fork that receives the branches. The
  default is `github.com/bfeitknecht/packages`. It accepts `owner/repo`, `host/owner/repo`, or a
  full URL.

The workflow does not sync the fork, because a sync needs the `workflow` token scope. The branch
starts at the last `typst/packages` commit that the fork has, so the pull request holds only this
package.

## Cut a release

1. Update the version in `typst.toml`, the imports and `CHANGELOG.md`. Commit and push to `master`.
2. Run `just release --check`, then `just release`. The recipe pushes the tag `v<version>`.
3. The workflow validates the package, publishes the GitHub Release and pushes the branch.
4. Open the pull request. The job summary gives the command and the body:

   ```sh
   gh pr create --repo typst/packages --base main --head bfeitknecht:spicky-<version> \
     --title 'spicky:<version>' --body-file body.md
   ```

To push the branch again for an existing tag, run **Release & submit to Typst Universe** with
`workflow_dispatch` and give the tag. The version in `typst.toml` must agree with it.
