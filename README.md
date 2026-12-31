# docker-zig

<p align="center">
    <em>A Docker Engine API client for Zig.</em>
</p>

<p align="center">
    <a href="build.zig.zon"><img alt="zig" src="https://img.shields.io/badge/zig-0.17.1%2B-blue.svg?style=flat-square"></a>
    <a href="LICENSE"><img alt="license" src="https://img.shields.io/badge/license-MIT-blue.svg?style=flat-square"></a>
</p>

<p align="center">
    <a href="examples"><strong>Examples</strong></a>
</p>

<br>

docker-zig is generated from Docker's OpenAPI specification. The client connects to the daemon over TCP, a Unix socket or a named pipe, and negotiates the API version. It supports streaming responses, such as container logs, and hijacked connections for attach and exec. The library is tested against a running Docker daemon.
