# alien CLI releases

Publishes the `alien` command line tool to npm:

- `@alien/cli`, which runs `alien`
- `@alien/cli-linux-x64`, `@alien/cli-linux-arm64`, `@alien/cli-darwin-x64`, `@alien/cli-darwin-arm64`, one per platform

```sh
npx @alien/cli init
```

This repository holds no product source. Its only job is to publish the packages the Alien build produced, from a public place, so each npm package carries provenance that names this workflow. A release `v<version>` here holds the five tarballs, `tarballs.txt` and `SHA256SUMS` of one build. The `npm publish` workflow refuses assets that do not match the digest the build printed.

Install without npm: `curl -fsSL https://app.alien.dev/cli | sh`.
