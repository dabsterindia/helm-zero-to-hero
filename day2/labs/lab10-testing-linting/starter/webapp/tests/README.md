TASK 2: write your `helm-unittest` suites here:

- `deployment_test.yaml` — 4 test cases on `templates/deployment.yaml`
  (replica count default + override, image tag default + override)
- `ingress_test.yaml` — 2 test cases on `templates/ingress.yaml`
  (disabled by default renders 0 documents, enabled renders 1)

See the lab README (`../../README.md`) for exact assertions, and
[10-testing-linting.md §10.4](../../../../10-testing-linting.md#104-layer-4--helm-unittest-the-helm-unittest-plugin) for the YAML shape.

Delete this file once you've added your real `*_test.yaml` files.
