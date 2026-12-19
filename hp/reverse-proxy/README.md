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
image layer. Rebuild and recreate the jail after renewing them.

## Build and run

On FreeBSD 14.5 as root, with `hp` installed and `hp host-setup` completed:

```sh
hp pull freebsd:14.5-RELEASE
hp build -t reverse-proxy:latest .

# Stop the existing reverse-proxy pot first if publishing the standard ports.
hp run -d --name hp-reverse-proxy -p 80:80 -p 443:443 reverse-proxy:latest

hp ps
hp exec hp-reverse-proxy /usr/local/sbin/nginx -t
fetch -I http://127.0.0.1/
hp stop hp-reverse-proxy
hp rm hp-reverse-proxy
```

To smoke-test alongside the existing pot without stopping it, publish
different host ports instead:

```sh
hp run -d --name hp-reverse-proxy -p 8080:80 -p 8443:443 reverse-proxy:latest
```

The upstream `proxy_pass` targets (`127.0.0.1:3000` and `127.0.0.1:5000`) match
the current host-network layout. Update `zatara.in.conf` when the API and web
services move to harry-potter jail addresses.
