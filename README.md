# Homepage for Cloudron

> This Homepage Community App was packaged with AI assistance. Its Cloudron-specific changes include three widgets exclusive to this package. The widget types are `omvdisks`, `beszeldisks`, and `cloudron`.

This repository packages [Homepage](https://gethomepage.dev/) as a Cloudron Community App. It builds a pinned Homepage release and runs the standalone Node.js server as Cloudron's unprivileged user. Cloudron handles TLS and can provide sign-in through OpenID Connect (OIDC). YAML configuration stays in `/app/data` and is included in app backups. Small compatibility patches allow the Homepage password alongside Cloudron sign-in and let the Resources widget read Cloudron bind mounts.

## Install

Add this Community App URL in the Cloudron dashboard.

```text
https://raw.githubusercontent.com/WiseMetalhead/homepage-cloudron/main/CloudronVersions.json
```

The first release may be marked as testing while it completes Cloudron acceptance.

![Homepage in light mode](screenshots/web-light.png)
![Homepage in dark mode](screenshots/web-dark.png)

## Configuration

Use **File Manager** to edit `services.yaml`, `bookmarks.yaml`, `settings.yaml` and `widgets.yaml`. See the [Homepage configuration reference](https://gethomepage.dev/configs/).

### Background image

1. Open the app's **File Manager** in Cloudron and upload `background.webp` to the **images** folder (`/app/data/images`).
2. Set `background` in `settings.yaml` to the URL path of the uploaded image.

   ```yaml
   background: /images/custom/background.webp
   ```

3. Restart the app in Cloudron so Homepage discovers the file, then reload the dashboard. Restart again when you upload a file with a new name.

The **images** folder is included in app backups. See the [Homepage settings reference](https://gethomepage.dev/configs/settings/#background-image) for background filters and opacity.

### Sign-in

The installer offers two user management modes.

- **Cloudron accounts (OIDC).** Choose the Cloudron users and groups that can sign in. The Homepage login page displays the Cloudron sign-in button.
- **Homepage password.** Choose **Leave user management to the app**. In the app's Web Terminal, read the generated password with `cat /app/data/.auth/password`. Homepage uses one dashboard password. Only give it to people who should have access to the entire dashboard.

To show both choices on the same sign-in page, install with Cloudron user management and then run the following command.

```sh
cloudron env set --app homepage.example.com HOMEPAGE_ENABLE_PASSWORD_FALLBACK=true
```

Read the generated password in Web Terminal after the app restarts. Anyone with this password can sign in independently of Cloudron's user and group restrictions. The setting is off by default. This package carries a small upstream patch to display both providers when both are enabled.

### Migrate from the earlier custom package

The previous package used Cloudron proxy authentication. For migration, install a fresh copy using the desired sign-in mode and copy the existing YAML and custom CSS or JS from the old installation's `/app/data` into the new one. Check the dashboard and reattach any external mounts before switching domains.

### Disk usage

1. In Cloudron, add a volume for each additional filesystem you want to monitor. A dedicated empty directory on the filesystem is sufficient.
2. In Homepage's **Storage → Mounts**, attach each volume in read-only mode. Cloudron exposes it at `/media/<volume-name>`.
3. Run `df -akPT` in Homepage's Web Terminal to find mount points inside the container. Use the exact paths from the **Mounted on** column in `widgets.yaml`.

This example uses `/app/data` for the first filesystem and `/media/storage` for the second.

```yaml
- resources:
    disk:
      - /app/data
      - /media/storage
```

The paths must refer to distinct filesystems for the numbers to describe separate disks. The `-a` flag includes bind mounts that GNU `df` normally hides. Use `/` when checking the filesystem that backs the container's root. If Cloudron data has been moved, check which filesystem `/app/data` belongs to before using it as the system disk. To get host metrics without mounting any host directories into Homepage, use the [Glances widget](https://gethomepage.dev/widgets/services/glances/) with Glances running on the host.

### Storage and Cloudron widgets

The package includes three extra service widgets. Add the entries you need to `services.yaml`. To combine an extra widget with existing metrics in one card, list both under `widgets:` in the order you want them to appear. The extra widget sections start collapsed. The Homepage container must be able to reach each configured URL. Use HTTPS with a certificate trusted by the container when sending credentials.

```yaml
- Infrastructure:
    - NAS disks:
        widget:
          type: omvdisks
          url: https://nas.example.com
          username: homepage
          password: "{{HOMEPAGE_VAR_OMV_PASSWORD}}"
          refreshIntervalMinutes: 60
          diskAliases:
            "wwn:0x5000000000000001": Archive
          hiddenDisks:
            - /dev/mmcblk0
          filesystemAliases:
            /: System
            /srv/data: Archive volume
          summaryFilesystems:
            - /srv/data
    - Mini PC disks:
        widget:
          type: beszeldisks
          url: https://beszel.example.com
          username: homepage@example.com
          password: "{{HOMEPAGE_VAR_BESZEL_PASSWORD}}"
          systemId: abcdefghijk1234
          refreshIntervalMinutes: 60
          diskAliases:
            "abcdefghijk5678": System SSD
    - Cloudron backups:
        widget:
          type: cloudron
          url: https://my.example.com
          key: "{{HOMEPAGE_VAR_CLOUDRON_TOKEN}}"
          refreshIntervalMinutes: 60
```

- **OMV 8.** Use an OMV account with the administrator role and password login to the web interface. The widget shows attached disks and reports used and available space per mounted filesystem. SMART uses standby mode to let sleeping disks stay asleep.
- **Beszel.** Use a `Read Only` user with password login and access to the selected system. Use the record ID from the system page URL for `systemId`. The widget displays the disks Beszel reports in its SMART table, with the time of each measurement. Measurements older than two hours are marked as old.
- **Cloudron 10.** Use a `Readonly` API token from a Cloudron administrator account. Each row represents a backup site. The last available platform backup and the last attempt use separate columns, so an unsuccessful attempt is visible even when an earlier backup is available. App-only backup sites can have a successful attempt without a platform backup.

Set the `HOMEPAGE_VAR_*` values in the app environment or replace the placeholders in your private `services.yaml`.

- To find a disk identifier, temporarily set `showAliasKeys: true` on the disk widget. Expand the disk section and copy the **Disk alias key** into `diskAliases` or `hiddenDisks`. The OMV `hiddenDisks` setting also accepts exact device paths such as `/dev/mmcblk0`.
- Set OMV `filesystemAliases` by mount point or filesystem UUID. Select independent filesystems with `summaryFilesystems` to show combined usage and available space. A single mounted filesystem gets a usage summary automatically. The used total is approximate because OMV reports rounded values.
- All three widget types accept `refreshIntervalMinutes`, a positive whole number that defaults to `60`. After that interval the next dashboard request refreshes the source. When a previous result is available, the card shows it immediately during the refresh. Opening or closing a section uses the displayed result.

#### Beszel authentication with OIDC

Beszel may disable password sign-in for regular users when OIDC is enabled. Package 2.2.1 supports two additional ways to authenticate `beszeldisks`.

- To use the same credentials as Homepage's built-in `beszel` widget with `version: 2`, keep `username` and `password` and add `authMode: superuser`. This uses the PocketBase superuser account.
- To use a token for a dedicated `Read Only` account that can view the selected system, set `key` to the account's token, for example `key: "{{HOMEPAGE_VAR_BESZEL_TOKEN}}"`. If your Beszel version does not offer API keys, a PocketBase administrator can generate a time-limited token from the **Impersonate** menu on that account's record in the `users` collection. Replace the token when it expires. [PocketBase token documentation](https://pocketbase.io/docs/authentication/#users-impersonation)

## Development

Build and install the source package with the Cloudron CLI.

```sh
cloudron install --location homepage-test
cloudron update --app homepage-test.example.com
```

Build and test the package in an isolated read-only container.

```sh
docker build --tag homepage-cloudron:test .
./scripts/check-metadata.sh
./test/smoke.sh homepage-cloudron:test
```

To also check the second-disk widget, set `HOMEPAGE_TEST_STORAGE` to an absolute directory on a separate local filesystem. The test attaches it read-only. To use Podman, set `CONTAINER_ENGINE=podman`.

## Updating Homepage

1. Update `HOMEPAGE_VERSION` in the Dockerfile and `upstreamVersion` in the manifest. Renovate normally opens this pull request.
2. Review upstream release notes and verify that the packaging patches still apply.
3. Bump the independent package `version` and add a matching section to `CHANGELOG`.
4. Merge after CI passes. Run the **Publish or promote package** workflow on `main` with `publish-testing`. Make the GHCR package public so Cloudron can pull the image from the catalog.
5. On a Cloudron instance, check installation from the catalog, allowed and denied Cloudron accounts, password sign-in, both methods together, two mounted filesystems, backup and restore, and update.
6. Run the workflow with `promote-published` after acceptance. The catalog retains the tested image by digest.

Package versions use semver independently of Homepage. Use a patch release for routine updates, a minor release for compatible changes, and a major release for changes that require migration.

## License

Homepage and the packaging are licensed under GPL-3.0. The sign-in banners come from [Homepage 2.10.0](https://github.com/gethomepage/homepage/tree/v2.10.0/images). See the [package license](LICENSE).
