machines (tailnet gorgon-bonito.ts.net):
- tock: the mini, source of truth
- milo: macbook
- chroma: phone

how things run:
- work lives in rex, one session per project, claude started inside the project dir
- a dev server lives in a rex tab, started through portless: https://<project>.localhost
- to see it on the phone: `portless <name> --tailscale <command>`, then https://<machine>.gorgon-bonito.ts.net
- stop a dev server by its own pid, never `pkill -f` a pattern: that takes down every project's route and the portless proxy (back with `portless proxy stop && portless proxy start --port 1355 --https`)
- `~/os/mac/setup.md` is how a mac here gets set up, so also a map of what's installed, please read

web:
- search: `exa search` (`~/os/harness/exa`, run `exa --help`)
- read a page: `agent-browser read <url>`
- rendering or clicking: agent-browser's chrome
- how it looks in safari: playwright-cli (webkit)
- how it looks as an installed iphone pwa: `pwa <portless-name>[/path]` (`~/os/harness/pwa`, run `pwa --help`)
- `exa read` only if a site blocks the direct fetch

stack:
- js: `vp` (dev, build, test, lint, brings/manages node, use w/ `@cloudflare/oxlint-config`). js clis are `vp install -g`, never brew or npm
- cloudflare: `cf`
- python: `uv`
