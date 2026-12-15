# Releasing the MCP Server for Strimzi

This document describes how to release a new version of the MCP Server for Strimzi.

A release consists of:

* the container image `quay.io/strimzi/mcp:<version>` for amd64, arm64, ppc64le and s390x, signed and attested, with its SBOMs
* the release archive `mcp-<version>.tar.gz`, attached to the GitHub release. It unpacks into `mcp-<version>/` and contains:
  * `install/` - the Kustomize installation files, with the image pinned to `quay.io/strimzi/mcp:<version>`
  * `quarkus-app/` - the server binaries (`java -jar quarkus-app/quarkus-run.jar`), the same ones as in the image
  * `LICENSE`, `README.md` and `CHANGELOG.md`
* the attestation bundle `release-<version>.intoto.jsonl` and the SBOM archive `sbom.tar.gz`, attached to the GitHub release

The Java binaries are also kept in GHCR as `ghcr.io/strimzi/binaries-mcp:<version>-<source build Run ID>` for the [CVE rebuilds](#rebuilding-container-images-for-base-image-cves).
They are not meant for users.
The Java artifacts are not deployed to Maven Central.

Nothing is built during the release.
The binaries and the container images come from a run of the [Build workflow](https://github.com/strimzi/mcp/actions/workflows/build.yml) on the release branch (the _source build_), and the release workflow only promotes them.

## Prerequisites

The release and CVE rebuild workflows need the following, set up by a repository admin:

* the `QUAY_USER` and `QUAY_PASS` secrets, to push to `quay.io/strimzi/mcp`
* the `SNYK_TOKEN` and `FOSSA_API_KEY` secrets, for the Snyk and FOSSA scans of the release
* the `cve-validation` environment with required reviewers.
  Without required reviewers, the CVE rebuild workflow does not wait for the manual validation and overwrites the release image right away.

## Regular releases

### Create the release branch

Before releasing a new major or minor version, create the release branch.
The release branch is named `release-<Major>.<Minor>.x`.
For example, for release 0.4.0, the branch is named `release-0.4.x`.
The release branch is normally created locally from the `main` branch and pushed to the GitHub repository.

After creating the release branch, bump the project version in the `main` branch to the next minor / major version with the `-SNAPSHOT` suffix:

```bash
RELEASE_VERSION=0.5.0-SNAPSHOT make release_maven
```

Do not run `make release_version` on `main`: the installation files in `main` keep the `latest` image tag.

When releasing a new patch version, the release branch already exists and you do not need to bump the version in the `main` branch.
Cherry-pick the bug fixes into the release branch or add them through PRs.

### Prepare the release

For any release - major, minor or patch - prepare the release branch:

1. Update `CHANGELOG.md` in the release branch as described in [Changelog](#changelog).
2. Set the release version in the Maven project and in the installation files:
   ```bash
   RELEASE_VERSION=0.4.0 make release_maven release_version
   ```
   Always use the GA version here (e.g. `0.4.0`), not the RC version (e.g. `0.4.0-rc1`).
   `release_maven` sets the version of all `pom.xml` files and `release_version` sets `newTag` in `install/strimzi-mcp/base/kustomization.yaml`.
   Do not run the whole `make release` here: it also packages the release archive, which needs the binaries and is the job of the release workflow.
3. Review and commit the changes (the `pom.xml` files, `install/strimzi-mcp/base/kustomization.yaml` and `CHANGELOG.md`), and push them to the release branch.

Every push to the release branch starts the Build workflow and the E2E Tests workflow.
The Build workflow builds the binaries and the container images from the committed version.
It does not push the images: the release workflow pushes them.
That is why the GA version has to be set in the release branch before the build the release is made from, also when releasing an RC.

### Run the release pipeline

Wait until the [Build workflow](https://github.com/strimzi/mcp/actions/workflows/build.yml) and the [E2E Tests workflow](https://github.com/strimzi/mcp/actions/workflows/e2e.yml) have finished successfully for the last commit in the release branch.
Note the Run ID of the Build workflow from the URL (e.g. `https://github.com/strimzi/mcp/actions/runs/1234567890` - the Run ID is `1234567890`).
Then run the [Release workflow](https://github.com/strimzi/mcp/actions/workflows/release.yml) manually from the GitHub Actions UI:

* Select the release branch (e.g. `release-0.4.x`) in the `Use workflow from` field.
  The workflow does nothing on a branch that does not start with `release-`: all its jobs are skipped.
* **Release version** (`releaseVersion`): e.g. `0.4.0` for GA or `0.4.0-rc1` for an RC.
* **GitHub Actions Run ID of the source build** (`sourceBuildRunId`): the Run ID noted above.
  For a GA release, use the Run ID used for the last RC, since there should be no changes after it.
* **Push suffixed images first** (`useSuffix`, default `true`) and **Release suffix** (`releaseSuffix`, default `0`): push the images as `<version>-<suffix>` (e.g. `0.4.0-0`) before `<version>`.
  The suffix identifies the build of the image: a [CVE rebuild](#rebuilding-container-images-for-base-image-cves) of the same release uses the next suffix.

The workflow fails before pushing anything if the source build is not the GA part of the release version, for example when it was built from `main` (a `-SNAPSHOT` version) or from another release.

The workflow runs the following jobs:

* `prepare-release-artifacts` - checks the version of the source build, downloads its `binaries-mcp.tar` and runs `make release` with the release version.
  `make release` sets `newTag` to the release version and packs the installation files of the release branch with the binaries of the source build into `mcp-<version>.tar.gz`.
  The archive is uploaded in the `release-mcp-<version>.tar` workflow artifact.
* `push-java-artifacts-to-ghcr` - keeps the binaries of the source build as `ghcr.io/strimzi/binaries-mcp:<version>-<Run ID>` for the CVE rebuilds
* `push-containers-with-suffix` and `attest-with-suffix` - push the container images of the source build as `quay.io/strimzi/mcp:<version>-<suffix>` and attest them (only if `useSuffix` is `true`)
* `push-containers` and `attest` - push the same images as `quay.io/strimzi/mcp:<version>`, attest them and the release archive, and add `release-<version>.intoto.jsonl` and `sbom.tar.gz` to the `release-mcp-<version>.tar` artifact
* `snyk-scan` and `fossa-scan` - dependency vulnerability and license scans of the release

The installation files in the archive come from the release branch as it is when the release workflow runs, not from the source build.
Do not push to the release branch between the source build and the release.

For example, for `0.4.0-rc1` the workflow produces the image `quay.io/strimzi/mcp:0.4.0-rc1` and the archive `mcp-0.4.0-rc1.tar.gz`, whose installation files deploy that image.
The binaries and the images are the GA build: a running RC reports version `0.4.0`.
The RC version is only in the image tags, the archive name and the `newTag` in the archive.

> [!NOTE]
> The Build workflow keeps `binaries-mcp.tar` for only 7 days.
> If the GA release does not happen within 7 days of the source build, re-run the Build workflow for the same commit and release a new RC from it before the GA.

### Verify the release artifacts

After the release pipeline has finished:

1. Download the `release-mcp-<version>.tar` artifact from the workflow run and unpack it.
2. Verify the attestation of the release archive:
   ```bash
   gh attestation verify mcp-0.4.0.tar.gz --repo strimzi/mcp --signer-repo strimzi/github-actions
   gh attestation verify mcp-0.4.0.tar.gz --bundle release-0.4.0.intoto.jsonl --repo strimzi/mcp --signer-repo strimzi/github-actions
   ```
3. Verify the attestation of the container image:
   ```bash
   gh attestation verify oci://quay.io/strimzi/mcp:0.4.0 --repo strimzi/mcp --signer-repo strimzi/github-actions
   ```
4. Smoke test the release: deploy it from the unpacked archive (`kubectl apply -k mcp-0.4.0/install/strimzi-mcp/overlays/dev/`) to a cluster with a Strimzi-managed Kafka cluster, check that the pod runs the `quay.io/strimzi/mcp:0.4.0` image, and call a few tools.
5. Check the results of the Snyk and FOSSA scans.

### Create the GitHub release

1. Tag the commit in the release branch that the source build was built from, using the release version (e.g. `git tag 0.4.0`, or `git tag 0.4.0-rc1` for an RC), and push the tag to GitHub.
   Tags have no `v` prefix (releases up to 0.3.0 used `v0.3.0`).
2. On GitHub, create the release from that tag:
   * Use the `CHANGELOG.md` section of the release as the release notes.
   * Mark release candidates as pre-releases.
   * Attach the following files from the `release-mcp-<version>.tar` artifact **without changing their file names**:
     * `mcp-<version>.tar.gz` - the release archive
     * `release-<version>.intoto.jsonl` - the attestation bundle. The `.intoto.jsonl` name is what the OpenSSF Scorecard `Signed-Releases` check looks for.
     * `sbom.tar.gz` - the SBOMs of the container images

### Post-release tasks

* Update `CHANGELOG.md` in the `main` branch as described in [Changelog](#changelog).

### Announcements

Announce the release, both GA and RCs, on the following channels:

* `cncf-strimzi-users` and `cncf-strimzi-dev` mailing lists
* Slack

Announce only GA releases on the social accounts, if the release is significant enough.

## Release candidates

Release candidates are released with the same release workflow as the final releases.
When starting the workflow, use the RC name as the release version, for example `0.4.0-rc1` or `0.4.0-rc2`.

When releasing release candidates, the release branch should already be prepared for the final release.
E.g. when releasing `0.4.0-rc1`, the release branch should already have the version `0.4.0` set before the source build.

When the last RC is accepted, release the GA with the same source build Run ID as that RC.
The GA images are then the RC images under the GA tag, and the GA archive differs from the RC archive only in the name and the `newTag`.

## Changelog

`CHANGELOG.md` follows Keep a Changelog.
Every user-visible change is added under `## [Unreleased]` in the pull request that makes it (see `AGENTS.md`), so there is nothing to collect at release time.

The changelog is part of the release branch, so it has to be updated when [preparing the release](#prepare-the-release), before the source build of the first RC.
The GA is released from the source build of the last RC, so it gets the same changelog.

1. Read the `## [Unreleased]` section in the release branch and check that each entry has the right category (Added, Changed, Deprecated, Removed, Fixed, Security) and that breaking changes are marked **BREAKING**.
2. Rename `## [Unreleased]` to `## [X.Y.Z] - <date>`, with the planned date of the GA release, and point its link reference at the release tag: `[X.Y.Z]: https://github.com/strimzi/mcp/compare/<previous tag>...X.Y.Z`.
   The previous tag of 0.4.0 is `v0.3.0`.
3. Commit this together with the version change when [preparing the release](#prepare-the-release).

The release branch is renamed, but `main` still has `## [Unreleased]` with the released entries.
After the release, apply the same rename on `main`, move the entries merged after the branch cut back up into a new empty `## [Unreleased]` section above it, and point the `[Unreleased]` link reference at `compare/X.Y.Z...main`.
Otherwise `main` ends up with the released entries under `[Unreleased]`.

For a patch release, the release branch no longer has an `## [Unreleased]` section, because new entries land on `main`.
Add the `## [X.Y.Z] - <date>` section by hand, in the cherry-picked fix commits or in the release commit, and add it to `main` after the release.

## Rebuilding container images for base image CVEs

In case of a CVE in the base container image, we might need to rebuild the container image of a release.
This can be done using the [CVE Container Rebuild workflow](https://github.com/strimzi/mcp/actions/workflows/cve-rebuild.yml).
The workflow takes the binaries of the release from `ghcr.io/strimzi/binaries-mcp:<version>-<Run ID>` and builds new container images from them on the current base image.
It pushes the images with the suffixed tag (e.g. `0.4.0-1`) and then waits for manual approval in the `cve-validation` environment.
This gives time to test the new images.
After the approval, the images are also pushed under the tag without suffix (e.g. `0.4.0`).

Always check the previous suffix of the release and increment it.
The release itself used `0`, so the first rebuild uses `1`.
That way, the older images stay available in the container registry under their own suffixes, and only the latest rebuild is available under the tag without suffix.

To run the CVE rebuild workflow:

1. Go to the **Actions** tab in the GitHub repository.
2. Select the **CVE Container Rebuild** workflow from the left sidebar.
3. Click **Run workflow**, select the release branch (e.g. `release-0.4.x`) and fill in the parameters:
   * **Release Version** (`releaseVersion`): for example `0.4.0`
   * **Release Suffix** (`releaseSuffix`): for example `1`, which creates `quay.io/strimzi/mcp:0.4.0-1`
   * **GitHub Actions Run ID of the source build** (`sourceBuildRunId`): the Run ID used by the release workflow of that release

This process should be used only for CVEs in the base images.
Any CVE in our code or in the Java dependencies requires a new patch (or minor) release.
