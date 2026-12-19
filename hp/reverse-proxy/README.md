# Reverse proxy Jailfile

This directory is the harry-potter build context that replaces the
Potluck-based `reverse-proxy` pot (Nginx). The configuration files are copies
of `nomad/pot/flavours/reverse-proxy/nginx.conf` and `zatara.in.conf`.

## TLS certificates

The Jailfile copies the certificates referenced by `zatara.in.conf`. They are
not tracked in Git. On the FreeBSD host, populate them from the existing
certbot output before building:

```sh
cd hp/reverse-proxy
cp /usr/local/etc/letsencrypt/live/zatara.in/fullchain.pem certs/zatara.in.fullchain.pem
cp /usr/local/etc/letsencrypt/live/zatara.in/privkey.pem  certs/zatara.in.key
chmod 600 certs/zatara.in.key
```

Because harry-potter v0.1.0 has no runtime volumes, certificates are part of the
image layer. The certbot deploy hook (`nomad/jobs/scripts/certbot-deploy.sh`)
copies renewed certificates into `hp/reverse-proxy/certs`, rebuilds
`reverse-proxy:latest`, stops and removes the `reverse-proxy` jail, then
restarts the Nomad `nginx` job. The hook defaults to
`/home/ulises/zatarain/portfolio/hp/reverse-proxy`; set `HP_BUILD_CONTEXT` in
the Nomad environment if the repository lives elsewhere.

The hook is installed on the host at `/usr/local/bin/certbot-deploy` by the
setup task in `nomad/jobs/cerbot.hcl`. After changing
`nomad/jobs/scripts/certbot-deploy.sh`, redeploy that job so the host copy is
updated:

```sh
nomad job run nomad/jobs/cerbot.hcl
```

## Host prerequisites

On FreeBSD 14.5 as root, with `hp` installed and `hp host-setup` completed:

- Configure `network.external_interface` in `/root/.harry-potter/config.yaml`
  to the interface with the default route (for example `wlan0`) so manual
  `hp run -p` commands install their `pf` redirects on the right interface.
  The Nomad job passes the same setting through
  `HARRY_POTTER_NETWORK_EXTERNAL_INTERFACE`; update that value in
  `nomad/jobs/nginx.hcl` too if your external interface is not `wlan0`.
- Add outbound NAT for the jail subnet to `/etc/pf.conf` (harry-potter v0.1.0
  does not manage outbound NAT). Without it build jails cannot resolve or
  download packages:

  ```pf
  nat on wlan0 inet from 10.0.0.0/24 to any -> (wlan0)
  ```

  Reload with `pfctl -nf /etc/pf.conf && pfctl -f /etc/pf.conf`. Replace
  `wlan0` with your external interface.

## Build and run

```sh
hp pull freebsd:14.5-RELEASE
hp build -t reverse-proxy:latest .

# Stop the existing reverse-proxy pot first if publishing the standard ports.
hp run -d --name reverse-proxy -p 80:80 -p 443:443 reverse-proxy:latest

hp ps
hp exec reverse-proxy /usr/local/sbin/nginx -t
fetch -I http://127.0.0.1/
```

To smoke-test alongside the existing pot without stopping it, publish
different host ports instead:

```sh
hp run -d --name reverse-proxy-test -p 8080:80 -p 8443:443 reverse-proxy:latest
```

The HTTP redirect points at standard HTTPS (port 443), so test the alternate
HTTPS port directly:

```sh
fetch -v -o /dev/null http://127.0.0.1:8080/
fetch --no-verify-peer --no-verify-hostname -o /dev/null https://127.0.0.1:8443/
```

Clean up a manual jail with (use `reverse-proxy` instead of
`reverse-proxy-test` after starting it on ports 80/443):

```sh
hp stop reverse-proxy-test
hp rm reverse-proxy-test
```

## Nomad deployment

`nomad/jobs/nginx.hcl` runs `/usr/local/bin/hp run` directly as a `raw_exec`
task. Because `hp` reads its configuration from `$HOME`, which Nomad's
`raw_exec` task may not set to `/root`, the job sets
`HARRY_POTTER_NETWORK_EXTERNAL_INTERFACE=wlan0` so `pf` redirects are installed
on the external interface.

Build the image before starting or updating the job:

```sh
cd hp/reverse-proxy
hp build -t reverse-proxy:latest .
cd ../..
nomad job run nomad/jobs/nginx.hcl
```

Because `hp run` is invoked directly, stopping the Nomad job may leave the
`reverse-proxy` jail and its state behind. Clean it up before restarting, and
also stop any manually started `reverse-proxy` jail first so the job can claim
the name and ports:

```sh
nomad job stop nginx
hp stop reverse-proxy
hp rm reverse-proxy
nomad job run nomad/jobs/nginx.hcl
```

The upstream `proxy_pass` targets (`127.0.0.1:3000` and `127.0.0.1:5000`) match
the current host-network layout. Update `zatara.in.conf` when the API and web
services move to harry-potter jail addresses.
