# Lab 2 — Your First Release: Install, Upgrade, Rollback, Uninstall

**Goal:** run the full release lifecycle against a real chart and internalize
what each command actually does to cluster state.

**Time:** ~30 min

## Part A — Install

1. Install the Bitnami `nginx` chart into its own namespace:
   ```bash
   helm install web bitnami/nginx --namespace web --create-namespace
   ```

2. Inspect what happened:
   ```bash
   helm list -n web
   helm status web -n web
   kubectl get all -n web
   ```

3. Look at exactly what got applied:
   ```bash
   helm get manifest web -n web | less
   helm get values web -n web
   ```
   Question to answer: is `helm get values` empty? Why? (Hint: you didn't
   pass `-f` or `--set` — think about what "values used for this install"
   means when you used 100% defaults.)

## Part B — Upgrade

4. Change the replica count and pull policy:
   ```bash
   helm upgrade web bitnami/nginx -n web \
     --set replicaCount=2 \
     --set image.pullPolicy=Always \
     --dry-run=client --debug   # ALWAYS dry-run first — read the diff before applying
   ```

5. If the dry-run output looks right, run it for real:
   ```bash
   helm upgrade web bitnami/nginx -n web \
     --set replicaCount=2 \
     --set image.pullPolicy=Always \
     --wait --timeout 2m
   ```

6. Confirm:
   ```bash
   kubectl get pods -n web
   helm history web -n web
   ```
   You should now see 2 revisions.

## Part C — Break it on purpose, then roll back

7. Upgrade to a chart version/tag that doesn't exist, to simulate a bad
   deploy:
   ```bash
   helm upgrade web bitnami/nginx -n web --set image.tag=this-tag-does-not-exist --wait --timeout 60s
   ```
   This should time out or the pod should go into `ImagePullBackOff`.

8. Confirm the release is broken:
   ```bash
   kubectl get pods -n web
   helm history web -n web
   ```

9. Roll back to the last good revision:
   ```bash
   helm rollback web -n web
   kubectl get pods -n web   # should recover
   helm history web -n web   # note: history keeps growing, rollback adds a NEW revision
   ```

## Part D — Redo Part C the production-safe way

10. Reproduce the same bad deploy, but this time with `--atomic`:
    ```bash
    helm upgrade web bitnami/nginx -n web \
      --set image.tag=this-tag-does-not-exist \
      --atomic --wait --timeout 60s
    ```
    Watch what happens — Helm should roll back **automatically** and the
    command should exit non-zero, without you having to run `helm rollback`
    by hand.

## Part E — Uninstall

11. Clean up, but keep history for inspection:
    ```bash
    helm uninstall web -n web --keep-history
    helm status web -n web        # still queryable
    helm list -n web              # NOT listed (uninstalled releases are hidden by default)
    helm list -n web --uninstalled  # now it shows up
    ```

12. Full cleanup:
    ```bash
    helm uninstall web -n web
    kubectl delete namespace web
    ```

## Success criteria

- [ ] You can explain, in your own words, the difference between `install` and `upgrade`
- [ ] You've seen `--dry-run=client --debug` output and know what to look for
- [ ] You've triggered and fixed a broken release, once manually (`rollback`) and once automatically (`--atomic`)
- [ ] You can read `helm history` output and identify which revision is currently deployed

**Next:** [04-chart-anatomy.md](../../04-chart-anatomy.md), then [Lab 3](../lab03-explore-public-chart/README.md)
