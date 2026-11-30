## Task

In namespace `exercise-03`:

1. ConfigMap `app-config` with `APP_MODE=production` and `LOG_LEVEL=debug`
2. Secret `db-creds` with `DB_USER=admin` and `DB_PASS=s3cretP@ss`

<details><summary>Solution</summary>

```plain
k create ns exercise-03
k -n exercise-03 create cm app-config --from-literal=APP_MODE=production --from-literal=LOG_LEVEL=debug
k -n exercise-03 create secret generic db-creds --from-literal=DB_USER=admin --from-literal=DB_PASS='s3cretP@ss'
```{{exec}}

</details>
