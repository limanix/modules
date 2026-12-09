# kind

Installs the `kind` CLI to create disposable Kubernetes clusters in containers.
Use a cluster to test manifests or Helm charts inside your LimaNix VM. Keep the
cluster topology in a YAML file so you can reuse it locally and in CI.

## Select

Add `lmx:kind` to your VM's `nixos.modules` list. Select
[`lmx:docker`](../docker/README.md) for a Docker runtime inside the VM and add
`kubectl` to `nixos.packages` for the examples below.

```toml
[nixos]
modules = ["lmx:docker", "lmx:kind"]
packages = ["kubectl"]
```

[Apply the change](https://docs.limanix.dev/vms/update#apply-a-change).

## Versions

kind comes from the catalog's
[base Nixpkgs revision](../../README.md#package-pins-and-unfree-permissions).
This module has no version lines.

## Use

Inside the VM, run `docker info` to check the Docker connection. Save the
following configuration as `kind.yaml` in your project.

```yaml
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
  - role: control-plane
```

Run these commands inside the VM from the same folder. kind pulls its default
node image if needed and creates the `kind-sandbox` kubeconfig context.

```console
kind create cluster --name sandbox --config kind.yaml --wait 5m
kubectl --context kind-sandbox get nodes
```

Use `kubectl --context kind-sandbox apply -f ./k8s` if your manifests are in
`./k8s`. For Helm charts, add `kubernetes-helm` to `nixos.packages` and pass
`--kube-context kind-sandbox` to Helm. With [K9s](../k9s/README.md) enabled,
`k9s --context kind-sandbox` opens the cluster.

To test a Docker image built in the VM, load it with
`kind load docker-image my-app:dev --name sandbox` and reference that tag in
your workload.

Delete the test cluster inside the VM when you finish.

```console
kind delete cluster --name sandbox
```

The node containers and data stored inside them are removed. kind uses
`KUBECONFIG` or `~/.kube/config` for cluster access. For more options, see the
[kind configuration guide](https://kind.sigs.k8s.io/docs/user/configuration/).
