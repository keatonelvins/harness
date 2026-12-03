machines (tailnet gorgon-bonito.ts.net):
- milo: macbook
- chroma: phone
- flatland: ubuntu box (retiring once tock arrives; see ~/os/os.md)
- tock: mac mini (incoming, not live yet)

rex + portless:
- new rex tab for dev servers using portless: `https://<project>.localhost` (active routes at `https://portless.localhost` or `portless list --json`)
- prefer bare `portless` from the project dir (runs `dev` with worktree-aware `https://<branch>.<project>.localhost`), or `portless run <cmd>` for a custom command; explicit `portless <name> <cmd>` skips worktree naming
- add `--tailscale` to share on all devices at `https://<machine>.gorgon-bonito.ts.net` (or `--tailscale-port <port>` if 443 is taken; `--tailscale-service` on tagged hosts)
- sibling Node tools (playwright, vitest, scripts) hitting `.localhost` can load the local CA with `eval "$(portless env)"`
- stop a dev server by its own pid or ctrl-c its rex tab (`pkill -f` can take down the proxy); `portless prune` cleans up crashed routes/shares
- proxy runs on 443 without sudo (`portless proxy start --unprivileged --https`, remembered across restarts; on an always-on host, `sudo portless service install`)

web:
- search: `exa search` (`~/os/harness/exa`, run `exa --help`)
- read a page: `agent-browser read <url>`
- rendering or clicking: agent-browser's chrome
- how it looks:
  - in safari: playwright-cli (webkit)
  - as an installed pwa: `pwa <portless-name>[/path]` (`~/os/harness/pwa`, run `pwa --help`)
- `exa read` only if a site blocks the direct fetch

stack:
- js: `vp` (does everything). js clis are `vp install -g`, never brew or npm
- cloudflare: `cf`
- python: `uv`, `ruff`, `ty`
