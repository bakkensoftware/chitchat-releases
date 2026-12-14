# Chocolatey publisher workflow

The package ID is `chitchat`. It wraps the existing official x64 NSIS installer;
the app remains per-user with `chitchat-sonnet` identity and an installed version
ending in `.0`. No application source or installer binaries are embedded here.

Run package operations as the same installing user. Normal same-account UAC
elevation uses that user's profile. Alternate administrator credentials select
that administrator's profile. SYSTEM and a different recorded installing SID are
rejected. A package-owned SID marker under Chocolatey's root persists across
upgrades and is removed after uninstall. Other-channel installs must be removed
first; retained settings/history/model data are preserved. Custom installer
arguments and folders are unsupported. This is not an all-users deployment.

The workflow builds from a version-specific public release and pins its official
asset SHA-256. Only disposable GitHub-hosted Windows runners may run lifecycle
tests. The test installs the real package and uv dependency, verifies HKCU/startup
and x64 payload, exercises speech setup and synthetic transcription, then checks
reinstall/removal and data retention. Never run it on a personal PC.

Before publishing, configure `CHOCOLATEY_API_KEY` in this repository from the
intended Chocolatey publisher account and enable `CHOCOLATEY_PUBLISH_ENABLED`.
The key must be authorized to maintain this package ID. Do not put credentials
in source, package files, logs, or issues. Manual dispatch on `main` tests and
submits a selected release; later public release events do the same. PR builds
cannot publish. Check existing submissions before manually repeating a version.

Submission is followed by community moderation. Advertise community availability
only after approval and a successful real catalog installation. Keep the root
consumer guide's offline/privacy, setup and existing channel instructions intact.
After approval, dispatch with `verify_catalog=true` and the approved version to
exercise installation/reinstall/removal from the community feed. This mode checks
approval first and cannot push another package.

Official references: [package creation](https://docs.chocolatey.org/en-us/create/create-packages/),
[publisher authentication](https://docs.chocolatey.org/docs/commands-apikey/),
and [community moderation](https://docs.chocolatey.org/en-us/community-repository/moderation/).
