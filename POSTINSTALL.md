Open Homepage and sign in with your Cloudron account if you enabled Cloudron user management. For a password-only installation, read the generated password in the app's **Web Terminal**.

```sh
cat /app/data/.auth/password
```

Homepage uses a single password for the dashboard. See the [package documentation](https://github.com/WiseMetalhead/homepage-cloudron#sign-in) for the optional password alongside Cloudron sign-in.

Use **File Manager** to edit `services.yaml`, `bookmarks.yaml`, `settings.yaml` and `widgets.yaml` in the app data directory. To monitor an additional disk, attach a Cloudron volume under **Storage → Mounts** in read-only mode. See the [two-disk example](https://github.com/WiseMetalhead/homepage-cloudron#disk-usage).
