# Homepage for Cloudron

This repository contains files needed to build and install Homepage on [Cloudron](https://cloudron.io).
It’s based on [timconsidine/homepage-cloudron](https://git.cloudron.io/timconsidine/homepage-cloudron)

## Disclaimer

I’m not a developer and don’t have deep knowledge of Docker or app development. This project is mainly a learning exercise for me. Some parts were modified manually, others debugged with the **help of AI (!)** (mostly for analyzing error logs).

## Changes compared to the [timconsidine/homepage-cloudron](https://git.cloudron.io/timconsidine/homepage-cloudron)

- Updated the Cloudron base image to 5.0.0
- Switched to pnpm for building Homepage from source
- Source taken from the official Homepage repo, version [1.5.0](https://github.com/gethomepage/homepage/releases/tag/v1.5.0)
- All customizable files moved to `/app/data` (for example, services are now defined in `services.yaml` instead of `settings.yaml`)
- Added support for the `HOMEPAGE_ALLOWED_HOSTS` environment variable — now required to access Homepage via its Cloudron domain

## Build & Install

1. Clone this repo
2. Run `cloudron build` (install Cloudron CLI first if you haven’t already)
3. Run `cloudron install`
4. You're good to go!

- - -
No extra steps are needed after building and installing — everything works out of the box.
You might notice some harmless log messages; they don’t affect functionality.
I may revisit those later.

## Known limitation

The disk space widget won’t work correctly if your server or VPS has multiple disks.
Homepage requires each disk to be mounted as a separate volume, which isn’t ideal for security reasons.
Because of that, the remaining space will only be shown for the main disk.

