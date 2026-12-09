# gRPC UI

Installs `grpcui`, a browser interface for inspecting gRPC services.

## Select

```toml
[nixos]
modules = ["lmx:grpcui"]
```

Add the selector to your VM's `nixos.modules` list and
[apply the change](https://docs.limanix.dev/vms/update#apply-a-change). For the
in-VM browser workflow, add
[`lmx:terminal-browser`](../terminal-browser/README.md) to the same list.

## Versions

gRPC UI comes from the catalog's
[base Nixpkgs revision](../../README.md#package-pins-and-unfree-permissions).
This module has no version lines.

## Use

Run this inside the VM with a local gRPC server listening on port `50051`
without TLS.

```console
grpcui -open-browser=false -plaintext -port 8080 127.0.0.1:50051
```

The web interface listens on the VM's `127.0.0.1` by default. Keep `grpcui`
running and open its URL from a second VM shell with Terminal Browser.

```console
terminal-browser open http://127.0.0.1:8080/
```

Select a service and method, fill in the request fields and click **Invoke**.
Press Ctrl-C in the first shell to stop `grpcui`.

For a browser on the Mac, run `limanix forward dev-box 8080` on the Mac with
your VM's name and open `http://127.0.0.1:8080/` there. See
[Forward a port to localhost](https://docs.limanix.dev/vms/network#forward-a-port-to-localhost).

## Schema and TLS

gRPC UI discovers methods through server reflection by default. If the server
has reflection disabled, pass `-import-path ./proto -proto service.proto` or
`-protoset FILE` before the server address.

Use `-plaintext` for a gRPC server without TLS. For a TLS endpoint, omit that
flag and use `-cacert FILE` if you need to supply the server's CA certificate.
See the
[upstream guide](https://github.com/fullstorydev/grpcui#descriptor-sources) for
more options.
