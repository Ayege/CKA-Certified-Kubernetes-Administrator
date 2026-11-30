## Task

An application needs two settings and a database login. Store the settings in a ConfigMap and the
login in a Secret, so neither is baked into the image.

Namespace `exercise-03` already exists. In it, create:

1. ConfigMap `app-config` with keys `APP_MODE=production` and `LOG_LEVEL=debug`
2. Secret `db-creds` (type generic/Opaque) with keys `DB_USER=admin` and `DB_PASS=s3cretP@ss`

<details><summary>What the checker verifies</summary>

- Namespace `exercise-03` exists
- ConfigMap `app-config` exists with `APP_MODE=production` and `LOG_LEVEL=debug`
- Secret `db-creds` exists, and its `DB_USER` decodes to `admin` and its `DB_PASS` decodes to
  `s3cretP@ss`

</details>

<details><summary>Hint</summary>

Both have imperative `create` commands that take `--from-literal=KEY=VALUE`, repeatable. Quote the
password: `@` is harmless, but quoting any value with special characters is a good habit.
Docs: [ConfigMaps](https://kubernetes.io/docs/concepts/configuration/configmap/) and
[Managing Secrets using kubectl](https://kubernetes.io/docs/tasks/configmap-secret/managing-secret-using-kubectl/).

</details>

<details><summary>Solution</summary>

```plain
k -n exercise-03 create configmap app-config --from-literal=APP_MODE=production --from-literal=LOG_LEVEL=debug
k -n exercise-03 create secret generic db-creds --from-literal=DB_USER=admin --from-literal=DB_PASS='s3cretP@ss'
```{{exec}}

**Why this works**

- `--from-literal` creates one key per flag. `cm` is the short name for `configmap`.
- `create secret generic` base64-encodes each value into `data:`. Base64 is encoding, not
  encryption: anyone who can read the Secret can decode it.
- Single quotes stop the shell from interpreting anything inside the password.

**Common mistakes**

- Writing a Secret YAML by hand with plain text under `data:`: the API rejects it (invalid base64)
  or stores the wrong value. Use `stringData:` for plain text, or the imperative command.
- Encoding with `echo "admin" | base64`: this includes a trailing newline, so the value becomes
  `admin\n` and the check fails. Use `echo -n`.
- Creating the objects without `-n exercise-03`: they land in `default` and the checker reports
  "not found".

**Check it yourself**

```plain
k -n exercise-03 get cm app-config -o yaml
k -n exercise-03 get secret db-creds -o jsonpath='{.data.DB_PASS}' | base64 -d; echo
```{{exec}}

</details>
