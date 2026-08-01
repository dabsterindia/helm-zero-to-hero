# Lab 3 — Explore a Public Chart's Source

**Goal:** get comfortable reading a real, production-grade chart written by
someone else — this is 80% of what you'll actually do on the job before you
write charts from scratch.

**Time:** ~20 min

## Steps

1. Pull the `nginx` chart source locally instead of installing it straight
   from the repo — `pull --untar` downloads and unpacks it without
   installing anything:
   ```bash
   mkdir -p /tmp/chart-explore && cd /tmp/chart-explore
   helm pull bitnami/nginx --untar
   cd nginx
   ```

2. Get the lay of the land:
   ```bash
   find . -type f | sort
   cat Chart.yaml
   ```
   Answer: what's the chart `version`? What's the `appVersion`? Are they the same number? (They shouldn't be — see [04-chart-anatomy.md §4.2](../../04-chart-anatomy.md#42-chartyaml--the-metadata-file).)

3. Skim `values.yaml` top to bottom (it's long — that's normal for a
   "batteries-included" chart like Bitnami's). Identify:
   - How is `image` structured?
   - How does it gate the Ingress resource on/off?
   - Find 3 keys you don't recognize and guess what they control before
     checking `templates/` to confirm.

4. Open `templates/deployment.yaml` (or equivalent) and find:
   - Where `_helpers.tpl` named templates are `include`d
   - Any `{{- if }}` blocks — what values.yaml key gates each one?
   - Any `toYaml` passthrough blocks (see [05-templating-deep-dive.md §5.10](../../05-templating-deep-dive.md#510-toyaml--the-escape-hatch-for-pass-through-config))

5. Render it with your own overrides and see the *effect* of what you just
   read:
   ```bash
   helm template myrelease . --set replicaCount=3 --set service.type=NodePort > /tmp/rendered-default.yaml
   helm template myrelease . -f values.yaml --set ingress.enabled=true --set ingress.hostname=demo.local > /tmp/rendered-ingress.yaml
   diff /tmp/rendered-default.yaml /tmp/rendered-ingress.yaml
   ```
   Confirm the diff matches what you expected from reading the templates.

6. Find the `NOTES.txt` and read it against `helm template ... --show-only templates/NOTES.txt` (if supported) or just re-read the file directly — this is the file authors use to tell users "how do I actually reach this thing."

## Discussion questions (answer in your own words)

1. Why does this chart use `include "nginx.fullname" .` instead of hardcoding `{{ .Release.Name }}-nginx` everywhere?
2. Find one place the chart uses `required` or `fail`. What's it protecting against?
3. Pick one `if` block gated by a boolean in `values.yaml`. What breaks if that resource were always rendered unconditionally?

## Success criteria

- [ ] You can locate any given field in the rendered output back to its source template line
- [ ] You've rendered the chart with at least 2 different value overrides and diffed the output
- [ ] You can explain 3 conditional blocks in the templates and their gating value

**Next:** [Lab 4 — Build Your First Chart From Scratch](../lab04-build-custom-chart/README.md)
